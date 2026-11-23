#!/usr/bin/env python3
"""Compare SPSC byte rings on matched record streams, one process at a time."""

import argparse
import json
from pathlib import Path
import random
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from byte_calibration import read_calibration, record_calibration, validate_phase_evidence
from provenance import snapshot_binary


def balanced_order(size):
    # Williams design: alternate offsets from either end. For odd sizes, also
    # run the reversed rows to balance which policy immediately precedes each other one.
    return [0] + [(i + 1) // 2 if i % 2 else size - i // 2 for i in range(1, size)]


def load_calibrations(binary, path, policies, traces):
    if not path.is_file():
        raise ValueError(f"no calibration at {path}. Generate one with calibrate_spsc_byte_padding.py "
                         "for this binary, policy list and trace list, or select --reader-padding 0 16")
    manifest, provenance = read_calibration(binary, path, "spsc")
    entries = {}
    for policy in policies:
        for trace in traces:
            matches = [entry for entry in manifest["calibrations"]
                       if entry["policy"] == policy and entry["trace"] == trace]
            if len(matches) != 1:
                raise ValueError(f"expected one calibration in {path} for {policy}/{trace}, found {len(matches)}")
            entry = matches[0]
            validate_phase_evidence(entry, path)
            entries[policy, trace] = entry
    return entries, provenance


def run_trial(args, binary, policy, trace, padding, items, validation, calibrations):
    command = [str(binary.path), "--policy", policy, "--trace", trace,
               "--writer-cpu", str(args.writer_cpu), "--reader-cpu", str(args.reader_cpu),
               "--items", str(items), "--warmup", str(args.warmup)]
    expected = {"policy": policy, "trace": trace, "items": items, "warmup": args.warmup,
                "validation": validation, "valid": True,
                "writer_cpu": args.writer_cpu, "reader_cpu": args.reader_cpu}
    if validation:
        command.append("--validate")
    if padding == "writer+1":
        entries, provenance = calibrations
        entry = entries[policy, trace]
        basis = entry["reader_padding_basis"]
        phases = entry["reader_padding_by_phase"]
        command.extend(["--reader-padding", "schedule", "--padding-schedule", ",".join(map(str, phases))])
        if entry["copy_class_correction"]:
            command.append("--copy-class-correction")
        if basis == "explicit-uniform-schedule":
            command.append("--uniform-padding")
        expected.update(reader_padding_mode="schedule", reader_padding=None, reader_padding_basis=basis,
                        reader_padding_by_phase=phases, copy_class_correction=entry["copy_class_correction"],
                        libc_memcpy_offset=provenance["calibration_memcpy_offset"])
    else:
        command.extend(["--reader-padding", padding])
        expected.update(reader_padding_mode="fixed", reader_padding=int(padding))
    trial = subprocess.run(command, capture_output=True, text=True, timeout=90)
    if trial.returncode:
        raise RuntimeError(f"{command} failed: {trial.stdout}{trial.stderr}")
    row = json.loads(trial.stdout)
    if any(k not in row or row[k] != v for k, v in expected.items()):
        raise RuntimeError(f"unexpected trial result for {command}: {row}")
    if padding == "writer+1":
        row.update(provenance)
        record_calibration(row, entry, validation)
    return row


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--binary", type=Path, default=Path("build/clang-mold-release/cpp/spsc_byte_compare"))
    parser.add_argument("--writer-cpu", type=int, required=True)
    parser.add_argument("--reader-cpu", type=int, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--rounds", type=int,
                        help="timed rounds (default: complete order cycles covering at least eight rounds)")
    parser.add_argument("--seed", type=int, default=20261120)
    parser.add_argument("--policies", nargs="+", choices=("record", "cached", "aeron", "quill"),
                        default=["record", "cached"],
                        help="distinct policies to compare in balanced order")
    parser.add_argument("--reader-padding", nargs="+", choices=("0", "16", "writer+1"), default=["0", "16"],
                        help="writer+1 requires measured counts for every selected policy and trace")
    parser.add_argument("--calibration", type=Path, help="defaults to <binary>.calibration.json")
    parser.add_argument("--items", type=int, help="override the timed record count for every trace")
    parser.add_argument("--warmup", type=int, default=524_288)
    parser.add_argument("--validation-items", type=int, default=262_147)
    parser.add_argument("--trace", choices=("small", "mixed", "alias"), help="limit the comparison to one payload trace")
    args = parser.parse_args()
    if len(set(args.policies)) != len(args.policies):
        parser.error("--policies must select distinct policies")
    if len(set(args.reader_padding)) != len(args.reader_padding):
        parser.error("--reader-padding must select distinct modes")
    n = len(args.policies)
    cycle = 2 * n if n > 1 and n % 2 else n
    rounds = args.rounds if args.rounds is not None else cycle * ((8 + cycle - 1) // cycle)
    if rounds < 1 or args.warmup < 0 or args.validation_items < 1 or (args.items is not None and args.items < 1):
        parser.error("rounds and record counts must be positive, and warmup must be nonnegative")

    with snapshot_binary(args.binary) as binary:
        run(args, binary, rounds, cycle)


def run(args, binary, rounds, cycle):

    rng = random.Random(args.seed)
    counts = {"small": 50_331_648, "mixed": 8_388_608, "alias": 8_388_608}
    traces = [args.trace] if args.trace else list(counts)
    workloads = [(trace, pad) for trace in traces for pad in args.reader_padding]
    calibrations = None
    if "writer+1" in args.reader_padding:
        path = args.calibration or Path(str(binary.source) + ".calibration.json")
        calibrations = load_calibrations(binary, path, args.policies, traces)
    policies = args.policies
    n = len(policies)
    order = balanced_order(n)
    with args.output.open("x") as output:
        for round_id in range(rounds + 1):
            if round_id == 0 or (round_id - 1) % cycle == 0:
                rng.shuffle(policies)
            for case in rng.sample(range(len(workloads)), len(workloads)):
                trace, padding = workloads[case]
                reverse = cycle > n and (round_id - 1) % cycle >= n
                for step in (reversed(order) if reverse else order):
                    policy = policies[(round_id + case + step) % n]
                    validate = round_id == 0
                    items = args.validation_items if validate else args.items or counts[trace]
                    row = run_trial(args, binary, policy, trace, padding, items, validate, calibrations)
                    if calibrations:
                        row["sweep_calibration_sha256"] = calibrations[1]["calibration_sha256"]
                    row.update(round=round_id, **binary.identity)
                    print(json.dumps(row), file=output, flush=True)
            print("validation passed" if round_id == 0 else f"round {round_id}/{rounds}", flush=True)


if __name__ == "__main__":
    main()
