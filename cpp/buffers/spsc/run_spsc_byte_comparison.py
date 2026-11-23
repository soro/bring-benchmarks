#!/usr/bin/env python3
"""Compare SPSC byte rings on matched record streams, one process at a time."""

import argparse
import json
from pathlib import Path
import random
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from provenance import run_identity


def balanced_order(size):
    # Williams design: alternate offsets from either end. For odd sizes, also
    # run the reversed rows to balance which policy immediately precedes each other one.
    return [0] + [(i + 1) // 2 if i % 2 else size - i // 2 for i in range(1, size)]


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
                        help="writer+1 reuses per-policy NOP counts from the reference Clang 22.1.8 x86-64 "
                             "ThinLTO build for four-byte records. Audit your binary to verify its counts.")
    parser.add_argument("--trace", choices=("small", "mixed", "alias"), help="limit the comparison to one payload trace")
    args = parser.parse_args()
    if len(set(args.policies)) != len(args.policies):
        parser.error("--policies must select distinct policies")
    if len(set(args.reader_padding)) != len(args.reader_padding):
        parser.error("--reader-padding must select distinct modes")
    n = len(args.policies)
    cycle = 2 * n if n > 1 and n % 2 else n
    rounds = args.rounds if args.rounds is not None else cycle * ((8 + cycle - 1) // cycle)
    if rounds < 1:
        parser.error("--rounds must be positive")

    rng = random.Random(args.seed)
    counts = {"small": 50_331_648, "mixed": 8_388_608, "alias": 8_388_608}
    workloads = [(trace, pad) for trace in ([args.trace] if args.trace else counts)
                 for pad in args.reader_padding if trace == "small" or pad != "writer+1"]
    if not workloads:
        parser.error("writer+1 padding requires the small trace")
    policies = args.policies
    order = balanced_order(n)
    identity = run_identity(args.binary)
    with args.output.open("x") as output:
        for round_id in range(rounds + 1):
            if round_id == 0 or (round_id - 1) % cycle == 0:
                rng.shuffle(policies)
            for case in rng.sample(range(len(workloads)), len(workloads)):
                trace, padding = workloads[case]
                reverse = cycle > n and (round_id - 1) % cycle >= n
                for step in (reversed(order) if reverse else order):
                    policy = policies[(round_id + case + step) % n]
                    command = [str(args.binary), "--policy", policy, "--trace", trace,
                               "--reader-padding", padding, "--writer-cpu", str(args.writer_cpu),
                               "--reader-cpu", str(args.reader_cpu), "--items",
                               str(262_147 if round_id == 0 else counts[trace])]
                    if round_id == 0:
                        command.append("--validate")
                    result = subprocess.run(command, capture_output=True, text=True, timeout=90)
                    if result.returncode:
                        raise RuntimeError(f"{command} failed: {result.stdout}{result.stderr}")
                    row = json.loads(result.stdout)
                    expected = {"policy": policy, "trace": trace, "valid": True, "validation": round_id == 0,
                                "writer_cpu": args.writer_cpu, "reader_cpu": args.reader_cpu}
                    if padding == "writer+1":
                        expected["reader_padding_mode"] = padding
                        expected["reader_padding_source"] = "reference-clang-22.1.8-x86_64-thinlto"
                    else:
                        expected["reader_padding"] = int(padding)
                    if not isinstance(row.get("reader_padding"), int) or any(row.get(k) != v for k, v in expected.items()):
                        raise RuntimeError(f"unexpected trial result for {command}: {row}")
                    row.update(round=round_id, **identity)
                    print(json.dumps(row), file=output, flush=True)
            print("validation passed" if round_id == 0 else f"round {round_id}/{rounds}", flush=True)


if __name__ == "__main__":
    main()
