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
from provenance import snapshot_binary


def rounds(args):
    rng = random.Random(args.seed)
    names = ["masked", "rotating-masked", "block-bounded-queue"]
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
    parser.add_argument("--short-rotation", action="store_true",
                        help="also measure the rotating queue with a two-lap epoch")
    parser.add_argument("--disruptor", action="store_true",
                        help="also measure the multi-producer Disruptor worker pool with competing readers")
    parser.add_argument("--output", type=Path, required=True, help="new JSONL file")
    args = parser.parse_args()
    if args.repetitions < 1:
        parser.error("repetitions must be positive")
    with (snapshot_binary(args.bin_dir / "mpmc_compare") as timed_binary,
          snapshot_binary(args.bin_dir / "mpmc_compare_diagnostics") as diagnostics_binary,
          args.output.open("x") as output):
        for repetition, cases in enumerate(rounds(args)):
            diagnostic = repetition == 0
            items = min(args.items, 262144) if diagnostic else args.items
            for name, padding in cases:
                binary = diagnostics_binary if diagnostic else timed_binary
                command = [str(binary.path), "--implementation", name, "--reader-padding", str(padding),
                           "--items", str(items), "--warmup", str(args.warmup), "--cpus", args.cpus]
                result = subprocess.run(command, check=True, text=True, stdout=subprocess.PIPE, timeout=90)
                row = json.loads(result.stdout)
                if (row["implementation"] != name or row["reader_padding"] != padding or
                        row["diagnostics"] != diagnostic or not row["valid"]):
                    raise RuntimeError(f"unexpected benchmark result: {row}")
                row.update(repetition=repetition, **binary.identity)
                print(json.dumps(row), file=output, flush=True)
            print("diagnostics complete" if diagnostic else f"round {repetition}/{args.repetitions}", flush=True)


if __name__ == "__main__":
    main()
