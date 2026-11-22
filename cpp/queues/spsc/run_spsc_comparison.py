#!/usr/bin/env python3
"""Run matched, shuffled SPSC comparisons; preserve raw rows and environment."""
import argparse
import csv
import datetime
import itertools
import json
import os
from pathlib import Path
import platform
import random
import statistics
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from provenance import BENCH_ROOT as ROOT, build_info, run_identity

KEYS = ("mode", "capacity", "payload", "batch", "writer_work", "reader_work", "reader_padding", "burst")


def workload(**changes):
    return dict(mode="threaded", capacity=16384, payload=64, batch=1,
                writer_work=0, reader_work=0, reader_padding=0, burst=1) | changes


def workloads(suite):
    if suite == "block-bounded-queue":
        return [workload(reader_padding=nops) for nops in (0, 16)]
    if suite == "smoke":
        return [workload(writer_work=w, reader_work=r) for w, r in [(0, 0), (0, 8), (8, 0)]]
    if suite == "work":
        # Independent axes plus the diagonal, not an assertion of matched rates.
        return [workload(writer_work=w, reader_work=r) for w, r in
                [(0, 0), (0, 2), (0, 4), (0, 8), (0, 16), (2, 0), (4, 0), (8, 0), (16, 0), (4, 4), (16, 16)]]
    if suite == "payload":
        return [workload(payload=p, writer_work=w, reader_work=r)
                for p, (w, r) in itertools.product([8, 64, 256], [(0, 0), (0, 8), (8, 0)])]
    if suite == "capacity":
        return [workload(capacity=n, payload=p) for n, p in itertools.product([1024, 16384], [8, 64, 256])]
    if suite == "batch":
        # burst=64 permits full batches even with work. Work is per group here.
        return [workload(batch=b, burst=64, writer_work=w, reader_work=r)
                for b, (w, r) in itertools.product([1, 64], [(0, 0), (0, 512), (512, 0)])]
    if suite == "bursts":
        # Equal nominal work/item, applied at different client burst boundaries.
        return [workload(burst=b, writer_work=w*b, reader_work=r*b)
                for b, (w, r) in itertools.product([1, 4, 32, 256], [(0, 8), (8, 0)])]
    if suite == "serial":
        return [workload(mode="serial", burst=b) for b in [1, 4, 8, 16, 64, 512, 8192]]
    return list({tuple(c.items()): c for name in ["work", "payload", "capacity", "batch", "bursts", "serial"]
                 for c in workloads(name)}.values())


def capture(command):
    result = subprocess.run(command, cwd=ROOT, text=True, capture_output=True)
    return dict(command=command, returncode=result.returncode, stdout=result.stdout, stderr=result.stderr)


def text_file(path):
    try:
        return Path(path).read_text().strip()
    except OSError:
        return None


def metadata(args, binary):
    cpus = sorted(os.sched_getaffinity(0)) if hasattr(os, "sched_getaffinity") else []
    topology = {}
    for cpu in cpus:
        base = Path(f"/sys/devices/system/cpu/cpu{cpu}")
        topology[cpu] = {name: text_file(base / path) for name, path in {
            "siblings": "topology/thread_siblings_list", "core": "topology/core_id",
            "package": "topology/physical_package_id", "governor": "cpufreq/scaling_governor",
            "driver": "cpufreq/scaling_driver", "min_khz": "cpufreq/scaling_min_freq",
            "max_khz": "cpufreq/scaling_max_freq"}.items()}
        topology[cpu]["caches"] = [{key: text_file(index / key) for key in
                                    ["level", "type", "size", "coherency_line_size", "shared_cpu_list"]}
                                   for index in sorted((base / "cache").glob("index*"))]
    return dict(started_utc=datetime.datetime.now(datetime.timezone.utc).isoformat(),
                arguments=vars(args), platform=platform.platform(), affinity=cpus, topology=topology,
                binary=str(binary), **run_identity(binary),
                sources=build_info(binary)["sources"],
                git_revision=capture(["git", "rev-parse", "HEAD"]), git_status=capture(["git", "status", "--short"]),
                compiler=capture([args.compiler, "--version"]), lscpu=capture(["lscpu"]),
                cmake_cache=text_file(binary.parents[1] / "CMakeCache.txt"),
                cpuinfo=text_file("/proc/cpuinfo"), load_before=os.getloadavg())


def summarize(rows, output):
    buckets = {}
    for row in rows:
        key = tuple(row[k] for k in KEYS + ("implementation", "block"))
        buckets.setdefault(key, []).append(row)
    summaries = []
    for key, group in sorted(buckets.items()):
        values = [row["ns_per_item"] for row in group]
        summaries.append(dict(zip(KEYS + ("implementation", "block"), key)) | dict(
            repetitions=len(values), median_ns=statistics.median(values), min_ns=min(values), max_ns=max(values),
            stdev_ns=statistics.stdev(values) if len(values) > 1 else 0,
            min_timed_ms=min(row["ns_per_item"] * row["items"] / 1e6 for row in group)))
    with (output / "summary.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(summaries[0]))
        writer.writeheader()
        writer.writerows(summaries)
    # Ratios pair the same workload/block/round, not unrelated best samples.
    pairs = {}
    for row in rows:
        if row["implementation"] == "single":
            continue
        key = tuple(row[k] for k in KEYS + ("block", "repetition"))
        pairs.setdefault(key, {})[row["implementation"]] = row["ns_per_item"]
    ratios = {}
    for key, pair in pairs.items():
        if "dual" in pair and "banked" in pair:
            ratios.setdefault(key[:-1], []).append(pair["dual"] / pair["banked"])
    with (output / "paired_ratios.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=[*KEYS, "block", "median_dual_over_banked", "min_ratio", "max_ratio"])
        writer.writeheader()
        for key, values in sorted(ratios.items()):
            writer.writerow(dict(zip(KEYS + ("block",), key)) | dict(
                median_dual_over_banked=statistics.median(values), min_ratio=min(values), max_ratio=max(values)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--binary", default="build/clang-mold-release/cpp/spsc_compare")
    parser.add_argument("--compiler", default="clang++", help="compiler used to build --binary; recorded, not used to rebuild")
    parser.add_argument("--suite", choices=["smoke", "work", "payload", "capacity", "batch", "bursts", "serial", "all", "block-bounded-queue"], default="smoke")
    parser.add_argument("--items", type=int, default=5000000)
    parser.add_argument("--repetitions", type=int, default=5)
    parser.add_argument("--seed", type=int, default=20261008)
    parser.add_argument("--notes", default="", help="record background work, power settings, or other run conditions")
    parser.add_argument("--writer-cpu", type=int, required=True)
    parser.add_argument("--reader-cpu", type=int, required=True)
    parser.add_argument("--blocks", type=int, nargs="+", default=[4, 8, 16, 64])
    parser.add_argument("--payloads", type=int, nargs="+", choices=[8, 64, 256],
                        help="payload widths for --suite block-bounded-queue (default: 64 bytes)")
    parser.add_argument("--work-pairs", nargs="+", help="override the work suite with explicit W:R pairs, e.g. 0:0 0:1 0:2")
    parser.add_argument("--timeout", type=float, default=90)
    parser.add_argument("--output", required=True, help="new output directory; existing results are never overwritten")
    args = parser.parse_args()
    if not 0 < args.items <= 1000000000 or args.repetitions < 1:
        parser.error("use positive items <= 1e9 and repetitions")
    if not args.blocks or any(b not in [4, 8, 16, 64] for b in args.blocks) or len(set(args.blocks)) != len(args.blocks):
        parser.error("blocks must be distinct members of 4,8,16,64")
    groups = workloads(args.suite)
    if args.payloads:
        if args.suite != "block-bounded-queue":
            parser.error("--payloads requires --suite block-bounded-queue")
        if len(set(args.payloads)) != len(args.payloads):
            parser.error("payload widths must be distinct")
        groups = [group | dict(payload=width) for width in args.payloads for group in groups]
    if args.work_pairs:
        if args.suite != "work":
            parser.error("--work-pairs requires --suite work")
        groups = []
        for pair in args.work_pairs:
            try:
                w, r = map(int, pair.split(":"))
                if not (0 <= w <= 1000000000 and 0 <= r <= 1000000000):
                    raise ValueError()
            except ValueError:
                parser.error("work pairs must be W:R with both values in 0..1e9")
            groups.append(workload(writer_work=w, reader_work=r))
        if len({tuple(c.items()) for c in groups}) != len(groups):
            parser.error("work pairs must be distinct")
    binary = (ROOT / args.binary).resolve()
    output = Path(args.output).resolve()
    output.mkdir(parents=True, exist_ok=False)
    info = metadata(args, binary)
    (output / "environment.json").write_text(json.dumps(info, indent=2) + "\n")
    rng = random.Random(args.seed)
    rows = []
    order = 0
    with (output / "raw.jsonl").open("w") as raw:
        for repetition in range(1, args.repetitions + 1):
            rng.shuffle(groups)
            for group in groups:
                if args.suite == "block-bounded-queue":
                    implementations = ["banked", "dual", "spmc-one-reader", "block-bounded-queue"]
                    candidates = list(itertools.product(implementations, args.blocks))
                else:
                    candidates = list(itertools.product(["banked", "dual"], args.blocks)) + [("single", 4)]
                rng.shuffle(candidates)
                for name, block in candidates:
                    case = group | dict(implementation=name, block=block, items=args.items,
                                        warmup=max(65536, 4 * group["capacity"]), writer_cpu=args.writer_cpu, reader_cpu=args.reader_cpu)
                    command = [str(binary)]
                    for key, value in case.items():
                        command.extend(["--" + key.replace("_", "-"), str(value)])
                    try:
                        process = subprocess.run(command, text=True, capture_output=True, timeout=args.timeout)
                    except subprocess.TimeoutExpired:
                        (output / "failure.json").write_text(json.dumps(dict(command=command, timeout_seconds=args.timeout), indent=2))
                        raise RuntimeError(f"trial timed out; see {output / 'failure.json'}") from None
                    if process.returncode:
                        (output / "failure.json").write_text(json.dumps(dict(command=command, returncode=process.returncode,
                                                                          stdout=process.stdout, stderr=process.stderr), indent=2))
                        raise RuntimeError(f"trial failed; see {output / 'failure.json'}")
                    row = json.loads(process.stdout)
                    if not row["valid"]:
                        raise RuntimeError("trial returned invalid checksum")
                    order += 1
                    row |= dict(repetition=repetition, order=order, command=command)
                    rows.append(row)
                    row.update(run_identity(binary))
                    raw.write(json.dumps(row) + "\n")
                    raw.flush()
            print(f"round {repetition}/{args.repetitions}: {order} trials", flush=True)
    summarize(rows, output)
    info["finished_utc"] = datetime.datetime.now(datetime.timezone.utc).isoformat()
    info["load_after"] = os.getloadavg()
    (output / "environment.json").write_text(json.dumps(info, indent=2) + "\n")
    short = sum(row["ns_per_item"] * row["items"] < 1e8 for row in rows)
    print(f"saved {len(rows)} trials to {output}; {short} timed intervals below 100 ms")


if __name__ == "__main__":
    main()
