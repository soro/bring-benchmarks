#!/usr/bin/env python3
"""Measure and verify writer-plus-one schedules in the actual benchmark executable."""

import argparse
from collections import Counter
import csv
import hashlib
import itertools
import json
from pathlib import Path
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from provenance import run_identity


PERIOD = 16
MEASURED_LIBC = "a5c5ad9d59d3c69eda93aa8f82930ba06cc4e893a113e66c85ad6e96243d53c8"
MEASURED_MEMCPY = 0x14a280


def output(command):
    result = subprocess.run(command, text=True, capture_output=True)
    if result.returncode:
        raise RuntimeError(f"{command[0]} failed ({result.returncode}): {result.stderr.strip()}")
    return result.stdout


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def symbol_table(binary):
    sizes = {}
    labels = {"writer": [], "reader": []}
    for line in output(["nm", "-S", "-n", "--defined-only", binary]).splitlines():
        fields = line.split()
        if len(fields) == 4 and fields[2] in ("T", "t", "W", "w"):
            sizes[int(fields[0], 16)] = int(fields[1], 16)
        for role in labels:
            if fields and fields[-1].startswith(f"bring_cal_{role}_iter_"):
                labels[role].append(int(fields[0], 16))
    return sizes, labels


def loop_pc(table, function, role):
    sizes, labels = table
    end = function + sizes[function]
    matches = [pc for pc in labels[role] if function <= pc < end]
    if len(matches) != 1:
        raise ValueError(f"expected one {role} iteration label in {function:#x}..{end:#x}: {matches}")
    return matches[0]


def collect(tracer, addresses, command, schedule, starts):
    samples = [[] for _ in range(PERIOD)]
    for start in starts:
        probe = [*command, "--probe-first", str(start),
                 "--padding-schedule", ",".join(map(str, schedule))]
        rows = list(csv.reader(output([tracer, "--pair", *addresses, "32", "--", *probe]).splitlines()))
        if len(rows) != 32:
            raise ValueError(f"expected 32 complete writer/reader intervals, got {len(rows)}")
        # Ignore function entry, initial lookups and first-use costs. These
        # intervals belong to the interior of the measured 48-record loops.
        for expected, row in enumerate(rows):
            index, writer, reader = map(int, row)
            if index != expected:
                raise ValueError(f"unexpected counter interval {index}")
            if index >= PERIOD:
                samples[(start + index) % PERIOD].append((writer, reader))
    return samples


def frequent(values):
    counts = Counter(values)
    return min(counts, key=lambda value: (-counts[value], value))


def calibrate(args, tracer, symbols, policy, trace, training_starts, verification_starts):
    command = [args.binary, "--policy", policy, "--trace", trace, "--segments", str(args.segments),
               "--cpus", args.cpus, "--calibration-probe", "--reader-padding", "writer+1"]
    if args.tango_depth and policy == "tango":
        command.extend(["--tango-depth", str(args.tango_depth)])
    meta = json.loads(output([*command, "--probe-first", str(training_starts[0]), "--padding-schedule", "0"]))
    if not meta["valid"]:
        raise ValueError(f"{policy}/{trace}: calibration probe failed its payload check")
    # Four-byte phases in the burst workload have no suffix copy. The
    # address-class dispatcher alone would exceed their successful writers.
    needs_correction = trace not in ("small", "size-burst")
    if trace.startswith("pitch-"):
        needs_correction = int(trace.removeprefix("pitch-")) > 264
    if needs_correction and args.copy_class_correction and meta["libc_memcpy_offset"] == MEASURED_MEMCPY:
        command.append("--copy-class-correction")
        meta = json.loads(output([*command, "--probe-first", str(training_starts[0]), "--padding-schedule", "0"]))
    def addresses(probe):
        return [*(hex(loop_pc(symbols, probe[f"{role}_function_ip"], role)) for role in ("writer", "reader")),
                hex(probe["marker_ip"])]

    zero = collect(tracer, addresses(meta), command, [0], training_starts)
    # Take the paired difference on the same bytes. Separate processes may
    # resolve a different short/long memcpy path for the same trace phase.
    schedule = [frequent(w + 1 - r for w, r in phase) for phase in zero]
    if min(schedule) < 0 or max(schedule) > (1022 if "--copy-class-correction" in command else 1024):
        raise ValueError(f"{policy}/{trace}: cannot reach the target using the NOP sled: {schedule}")
    if meta["reader_padding_basis"] == "explicit-uniform-schedule" and (len(set(schedule)) != 1 or max(schedule) > 12):
        raise ValueError(f"{policy}/{trace}: no supported constant instruction count for {schedule}")
    # A uniform schedule selects a compile-time NOP specialization. Resolve
    # its own loop marker in the same binary before counting the held-out run.
    matched_meta = json.loads(output([*command, "--probe-first", str(verification_starts[0]),
                                      "--padding-schedule", ",".join(map(str, schedule))]))
    if (not matched_meta["valid"] or matched_meta["reader_padding_basis"] != meta["reader_padding_basis"]
            or matched_meta["reader_padding_by_phase"] != schedule
            or matched_meta["writer_function_ip"] != meta["writer_function_ip"]):
        raise ValueError(f"{policy}/{trace}: inconsistent verification probe")
    verified = collect(tracer, addresses(matched_meta), command, schedule, verification_starts)
    writer_counts, zero_counts, matched_counts, coverage = [], [], [], []
    for phase, runs in enumerate(verified):
        matches = [(w, r) for w, r in runs if r == w + 1]
        if len(matches) * 2 <= len(runs):
            raise ValueError(f"{policy}/{trace} phase {phase}: only {len(matches)}/{len(runs)} "
                             f"intervals matched writer+1, observations {runs}, schedule {schedule}")
        # Report one observed pair from each pass on the same path. A change
        # of code generation or a frequent unmodelled branch appears here.
        shared = [(w, r) for w, r in matches if (w, r - schedule[phase]) in zero[phase]]
        if not shared:
            raise ValueError(f"{policy}/{trace} phase {phase}: could not verify the unpadded and padded path")
        w, r = frequent(shared)
        writer_counts.append(w)
        zero_counts.append(r - schedule[phase])
        matched_counts.append(r)
        coverage.append(len(matches))
    result = {k: meta[k] for k in ("policy", "trace", "segments", "tango_publisher", "mcache_depth")}
    result.update(
        basis="closed-success-trace", reader_padding_basis=meta["reader_padding_basis"],
        zero_reader_function_ip=meta["reader_function_ip"], matched_reader_function_ip=matched_meta["reader_function_ip"],
        reference_path=("Interior iterations of the timed loops with space available and a prepublished backlog. "
                        "Counts include the client, memcpy and the selected padding path. Each phase reports an "
                        "observed writer/reader pair with reader = writer + 1. Coverage includes alternate paths."),
        copy_class_correction="--copy-class-correction" in command,
        reader_padding_by_phase=schedule, writer_instructions_by_phase=writer_counts,
        reader_unpadded_schedule_instructions_by_phase=zero_counts,
        reader_matched_instructions_by_phase=matched_counts,
        matches_by_phase=coverage, verification_windows_per_phase=len(verification_starts),
        zero_samples_by_phase=zero, verification_samples_by_phase=verified,
    )
    return result, meta["libc_memcpy_offset"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--binary", required=True, type=Path)
    parser.add_argument("--cpus", required=True, help="writer,reader CPU numbers on distinct physical cores")
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--tracer", type=Path, help="prebuilt count_spmc_loop helper")
    parser.add_argument("--policies", nargs="+", choices=("adapt128", "inline", "tango"), default=["adapt128", "inline"])
    parser.add_argument("--traces", nargs="+", default=["small", "alias", "mixed"],
                        help="small, mixed, alias (508-byte payload), size-burst or pitch-N (encoded frame size)")
    parser.add_argument("--probe-start", type=int, default=262144,
                        help="first calibration window, a positive multiple of 16")
    parser.add_argument("--probe-windows", type=int, default=8,
                        help="training and held-out windows per phase (default: 8 each)")
    parser.add_argument("--segments", type=int, choices=(2, 4), default=4)
    parser.add_argument("--tango-depth", type=int, default=0)
    parser.add_argument("--copy-class-correction", action=argparse.BooleanOptionalAction, default=True,
                        help="compensate for the verified glibc AVX memcpy path on the measured Zen 3 host")
    args = parser.parse_args()
    if args.probe_start < PERIOD or args.probe_start % PERIOD or args.probe_windows < 3:
        parser.error("--probe-start must be a positive multiple of 16 and --probe-windows must be at least 3")
    # Vary the start relative to segment rotations, bank cycles and credit returns.
    # Leave five complete intervening trace periods before held-out validation.
    training_starts = [args.probe_start + PERIOD * i for i in range(args.probe_windows)]
    verification_starts = [s + PERIOD * (args.probe_windows + 5) for s in training_starts]
    args.binary = args.binary.resolve(strict=True)
    if args.output.exists():
        parser.error("use a fresh output filename")
    libc_line = next(line for line in output(["ldd", args.binary]).splitlines() if "libc.so.6 =>" in line)
    libc = Path(libc_line.split("=>", 1)[1].split()[0])
    symbols = symbol_table(args.binary)
    result = {**run_identity(args.binary), "libc_sha256": digest(libc),
              "training_starts": training_starts, "verification_starts": verification_starts, "calibrations": []}
    args.copy_class_correction = args.copy_class_correction and result["libc_sha256"] == MEASURED_LIBC
    with tempfile.TemporaryDirectory() as tmp:
        tracer = args.tracer.resolve(strict=True) if args.tracer else Path(tmp) / "count_spmc_loop"
        if not args.tracer:
            source = Path(__file__).with_name("calibrations") / "count_spmc_loop.c"
            output(["cc", "-std=gnu17", "-O2", "-Wall", "-Wextra", "-Werror", source, "-o", tracer])
        result["counter_self_test_overhead"] = int(output([tracer, "--self-test"]))
        for policy, trace in itertools.product(args.policies, args.traces):
            entry, memcpy_offset = calibrate(args, tracer, symbols, policy, trace, training_starts, verification_starts)
            if result.setdefault("memcpy_offset", memcpy_offset) != memcpy_offset:
                raise ValueError("resolved libc memcpy changed during calibration")
            result["calibrations"].append(entry)
            print(f"{policy}/{trace}: {sum(entry['matches_by_phase'])}/{PERIOD * len(verification_starts)} verified",
                  flush=True)
    with args.output.open("x") as f:
        json.dump(result, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
