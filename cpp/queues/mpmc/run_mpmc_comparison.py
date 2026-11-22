#!/usr/bin/env python3
"""Validate and compare 2P/2C work queues on four physical cores."""

import argparse
import itertools
import json
from pathlib import Path
import random
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from provenance import run_identity


REPAIRED = "block-bounded-queue"
UNREPAIRED = "block-bounded-queue-unrepaired-invalid"


def rounds(args):
    rng = random.Random(args.seed)
    if args.compare_unrepaired:
        # Keep same-padding runs adjacent. For each pad, alternate which binary
        # runs first across rounds, with opposite starting orders for the two pads.
        first = rng.randrange(2)
        for repetition in range(args.repetitions + 1):
            cases = []
            for pad in rng.sample((0, 16), 2):
                names = (REPAIRED, UNREPAIRED)
                if (repetition + first + (pad == 16)) % 2:
                    names = names[::-1]
                names = ("masked", *names) if rng.randrange(2) else (*names, "masked")
                cases.extend((name, pad) for name in names)
            yield cases
    else:
        names = ["masked", "rotating-masked", REPAIRED]
        if args.short_rotation:
            names.append("rotating-masked-short-epoch")
        if args.disruptor:
            names.append("disruptor-worker-pool")
        cases = list(itertools.product(names, (0, 16)))
        yield rng.sample(cases, len(cases))  # Diagnostics run before any timing.
        # In a full cycle every case visits each position once and immediately
        # follows each other case once. Alternate offsets from the ends.
        positions = [0]
        for i in range(1, len(cases) // 2):
            positions.extend((i, len(cases) - i))
        positions.append(len(cases) // 2)
        for repetition in range(args.repetitions):
            shift = repetition % len(cases)
            if shift == 0:
                rng.shuffle(cases)
            yield [cases[(i + shift) % len(cases)] for i in positions]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bin-dir", type=Path, default=Path("build/clang-mold-release/cpp"))
    parser.add_argument("--cpus", required=True, help="writer0,writer1,reader0,reader1")
    parser.add_argument("--items", type=int, default=4194304)
    parser.add_argument("--warmup", type=int, default=65536)
    parser.add_argument("--repetitions", type=int, default=5)
    parser.add_argument("--seed", type=int, default=20261120)
    suite = parser.add_mutually_exclusive_group()
    suite.add_argument("--compare-unrepaired", action="store_true",
                       help="pair repaired BBQ with its invalid upstream baseline and include the masked reference")
    suite.add_argument("--short-rotation", action="store_true",
                       help="also measure the rotating queue with a two-lap epoch")
    parser.add_argument("--disruptor", action="store_true",
                        help="also measure the multi-producer Disruptor worker pool with competing readers")
    parser.add_argument("--output", type=Path, required=True, help="new JSONL file")
    args = parser.parse_args()
    if args.repetitions < 1:
        parser.error("repetitions must be positive")
    if args.disruptor and args.compare_unrepaired:
        parser.error("--disruptor cannot be combined with --compare-unrepaired")
    with args.output.open("x") as output:
        for repetition, cases in enumerate(rounds(args)):
            diagnostic = repetition == 0
            items = min(args.items, 262144) if diagnostic else args.items
            for name, padding in cases:
                unrepaired = name == UNREPAIRED
                target = "mpmc_compare_unrepaired_invalid" if unrepaired else "mpmc_compare"
                binary = args.bin_dir / (target + ("_diagnostics" if diagnostic else ""))
                command = [str(binary), "--implementation", name, "--reader-padding", str(padding),
                           "--items", str(items), "--warmup", str(args.warmup), "--cpus", args.cpus]
                result = subprocess.run(command, text=True, stdout=subprocess.PIPE, timeout=90)
                if result.returncode and not (unrepaired and result.returncode == 1):
                    result.check_returncode()
                row = json.loads(result.stdout)
                if (row["implementation"] != name or row["reader_padding"] != padding or
                        row["diagnostics"] != diagnostic or row["valid"] != (not unrepaired)):
                    raise RuntimeError(f"unexpected benchmark result: {row}")
                if unrepaired:
                    if row["workload_checks_passed"] != (result.returncode == 0):
                        raise RuntimeError(f"workload check disagrees with exit status: {row}")
                    if result.returncode:
                        print(f"upstream workload check failed in round {repetition}, padding {padding}", file=sys.stderr)
                row.update(repetition=repetition, **run_identity(binary))
                print(json.dumps(row), file=output, flush=True)
            print("diagnostics complete" if diagnostic else f"round {repetition}/{args.repetitions}", flush=True)


if __name__ == "__main__":
    main()
