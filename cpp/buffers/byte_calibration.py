"""Check retired-instruction evidence shared by the byte-buffer comparison runners."""

import ctypes
import hashlib
import json
from pathlib import Path
import re
import subprocess


def loaded_libc_digest(binary):
    result = subprocess.run(["ldd", str(binary)], check=True, capture_output=True, text=True)
    match = re.search(r"^\s*libc\.so\.6\s*=>\s*(/[^\n]+?)\s*\(0x[0-9a-f]+\)", result.stdout, re.MULTILINE)
    if not match:
        raise ValueError(f"could not resolve the benchmark's libc with ldd: {binary}")
    return hashlib.sha256(Path(match[1]).read_bytes()).hexdigest()


def runtime_memcpy(libc_digest):
    # An IFUNC can select different code on hosts using the same libc file.
    class DlInfo(ctypes.Structure):
        _fields_ = [("filename", ctypes.c_char_p), ("base", ctypes.c_void_p),
                    ("symbol", ctypes.c_char_p), ("symbol_address", ctypes.c_void_p)]

    process = ctypes.CDLL(None)
    memcpy = ctypes.cast(process.memcpy, ctypes.c_void_p).value
    dladdr = process.dladdr
    dladdr.argtypes = [ctypes.c_void_p, ctypes.POINTER(DlInfo)]
    dladdr.restype = ctypes.c_int
    info = DlInfo()
    if not dladdr(memcpy, ctypes.byref(info)) or not info.filename or not info.base:
        raise ValueError("could not locate the runtime memcpy implementation")
    actual_digest = hashlib.sha256(Path(info.filename.decode()).read_bytes()).hexdigest()
    if actual_digest != libc_digest:
        raise ValueError("the runtime memcpy provider differs from the benchmark's libc")
    return memcpy - info.base


def validate_phase_evidence(entry, path):
    case = f"{entry['policy']}/{entry['trace']} in {path}"
    reference = entry["reference_path"]
    if entry["basis"] != "closed-success-trace" or not isinstance(reference, str) or not reference.strip():
        raise ValueError(f"missing calibrated path for {case}")
    fields = ("reader_padding_by_phase", "writer_instructions_by_phase", "reader_unpadded_schedule_instructions_by_phase",
              "reader_matched_instructions_by_phase", "matches_by_phase")
    for field in fields:
        values = entry[field]
        if not isinstance(values, list) or len(values) != 16 or any(type(n) is not int or n < 0 for n in values):
            raise ValueError(f"invalid {field} for {case}")
    windows = entry["verification_windows_per_phase"]
    if (type(windows) is not int or windows < 3 or len(entry["verification_samples_by_phase"]) != 16
            or len(entry["zero_samples_by_phase"]) != 16):
        raise ValueError(f"invalid calibration windows for {case}")
    correct_copy = entry["copy_class_correction"]
    if type(correct_copy) is not bool or max(entry["reader_padding_by_phase"]) > 1024 - 2 * correct_copy:
        raise ValueError(f"invalid copy path correction or NOP count for {case}")
    padding_basis = entry.get("reader_padding_basis", "explicit-phase-schedule")
    if padding_basis not in ("explicit-phase-schedule", "explicit-uniform-schedule"):
        raise ValueError(f"unknown padding kernel for {case}")
    if padding_basis == "explicit-uniform-schedule":
        counts = entry["reader_padding_by_phase"]
        if (len(set(counts)) != 1 or counts[0] > 12 or correct_copy
                or type(entry.get("matched_reader_function_ip")) is not int
                or type(entry.get("zero_reader_function_ip")) is not int):
            raise ValueError(f"invalid uniform padding for {case}")
    for i, samples in enumerate(entry["verification_samples_by_phase"]):
        baseline = entry["zero_samples_by_phase"][i]
        if (len(samples) != windows or len(baseline) != windows or
                any(len(pair) != 2 or any(type(n) is not int or n < 1 for n in pair) for pair in [*samples, *baseline])):
            raise ValueError(f"invalid sample counts at phase {i} for {case}")
        writer = entry["writer_instructions_by_phase"][i]
        unpadded = entry["reader_unpadded_schedule_instructions_by_phase"][i]
        matched = entry["reader_matched_instructions_by_phase"][i]
        matches = sum(reader_count == writer_count + 1 for writer_count, reader_count in samples)
        # Preserve the observed pair and how often other paths occurred in held-out windows.
        if (2 * matches <= windows or matches != entry["matches_by_phase"][i]
                or writer < 1 or matched != writer + 1 or matched != unpadded + entry["reader_padding_by_phase"][i]
                or [writer, matched] not in samples or [writer, unpadded] not in baseline):
            raise ValueError(f"inconsistent instruction evidence at phase {i} for {case}")


def read_calibration(binary, path, family):
    content = path.read_bytes()
    manifest = json.loads(content)
    if manifest.get("family", "spmc") != family:
        raise ValueError(f"{path} belongs to a different byte-buffer benchmark")
    if manifest["binary_sha256"] != binary.identity["binary_sha256"]:
        raise ValueError(f"binary SHA-256 differs from {path}")

    libc_digest = loaded_libc_digest(binary.path)
    if manifest["libc_sha256"] != libc_digest:
        raise ValueError(f"libc SHA-256 differs from {path}")
    provenance = {"calibration_sha256": hashlib.sha256(content).hexdigest(), "libc_sha256": libc_digest}
    if family == "spsc" and "memcpy_offset" not in manifest:
        raise ValueError(f"missing memcpy implementation in {path}")
    if "memcpy_offset" in manifest:
        offset = manifest["memcpy_offset"]
        expected_offset = int(offset, 0) if isinstance(offset, str) else offset
        if type(expected_offset) is not int or runtime_memcpy(libc_digest) != expected_offset:
            raise ValueError(f"runtime memcpy differs from {path}")
        provenance["calibration_memcpy_offset"] = expected_offset
    if "family" in manifest:
        # Each start contributes 16 interior records and one count per phase.
        training, heldout = manifest["training_starts"], manifest["verification_starts"]
        starts = training + heldout
        if (len(training) != len(heldout) or len(training) < 3 or len(set(starts)) != len(starts)
                or any(type(start) is not int or start < 16 or start % 16 for start in starts)
                or any(e["verification_windows_per_phase"] != len(heldout) for e in manifest["calibrations"])):
            raise ValueError(f"expected separate training and held-out windows in {path}")
    if "probe_cpu" in manifest:
        provenance["calibration_probe_cpu"] = manifest["probe_cpu"]
    return manifest, provenance


def record_calibration(row, entry, validation):
    # Validation checks the entire payload; only the timing kernel was counted.
    row["requested_reader_padding"] = "writer+1"
    row["reader_padding_mode"] = "schedule" if validation else "writer+1"
    row["calibration_basis"] = entry["basis"]
    for key in ("reference_path", "writer_instructions_by_phase", "reader_matched_instructions_by_phase",
                "reader_unpadded_schedule_instructions_by_phase", "matches_by_phase", "verification_windows_per_phase"):
        row[key] = entry[key]
