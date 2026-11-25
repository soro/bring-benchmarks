"""Collect four queue implementations in balanced adjacent groups on two physical cores."""

import argparse
import fcntl
import gzip
import json
import os
from pathlib import Path
import platform
import shutil
import sys

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT))
from cpp.provenance import snapshot_binary
from tools.campaign.run import Campaign, now, output, sha
from tools.campaign.useful_reader.run import ARMS, read_rows, validate
from tools.campaign.banked_broadcast.build import SOURCE_ARCHIVE

CASES = ("bring-spmc-4", "bring-banked-coarse", "bring-banked-pairs", "pex-bbq-64")
ROUNDS = 8


def schedule():
    # Rotate a Williams square across rounds and offset its starting row by
    # workload. Every queue immediately follows each other queue twice per arm.
    for r in range(ROUNDS):
        order = list(range(len(ARMS)))
        shift = 3 * (r // 2)
        order = order[shift:] + order[:shift]
        if r % 2:
            order.reverse()
        for index, arm in enumerate(order):
            work, dose = ARMS[arm]
            for position, offset in enumerate((0, 1, 3, 2)):
                yield dict(iteration=r + 1, position=index * len(CASES) + position + 1,
                           case=CASES[(offset + r + arm) % len(CASES)], reader_work=work, dose=dose)


def collect(args):
    if args.messages < 5 * 16384:
        raise ValueError("each transfer must span at least five full laps")
    campaign = Campaign(args, worker_count=2)
    campaign.stage = "banked-broadcast"
    campaign.number = len(read_rows(campaign.dir / "thermal.jsonl"))
    jobs = list(schedule())
    host_path = campaign.dir / "host.json"
    with snapshot_binary(campaign.build / "banked_broadcast") as binary:
        source_archive = campaign.build / SOURCE_ARCHIVE
        if sha(source_archive) != binary.manifest["bring_source_archive_sha256"]:
            raise ValueError("library snapshot disagrees with executable provenance")
        manifest = dict(cpus=campaign.cpus, siblings=[sorted(s) for s in campaign.siblings],
                        messages=args.messages, rounds=ROUNDS, schedule=jobs, cases=CASES,
                        binary_sha256=binary.identity["binary_sha256"], collector_sha256=sha(__file__),
                        previous_workloads_sha256=sha(ROOT / "tools/campaign/useful_reader/run.py"),
                        scheduling_sha256=sha(ROOT / "tools/campaign/run.py"),
                        frequency_sha256=sha(ROOT / "tools/campaign/frequency.py"),
                        min_pause_s=campaign.min_pause, max_start_c=campaign.temp_limit,
                        max_idle_busy_pct=campaign.busy_limit, housekeeping_cpu=campaign.housekeeping,
                        sensor=str(campaign.sensor), clock_monitor=campaign.clocks.metadata(), kernel=platform.release())
        manifest = json.loads(json.dumps(manifest))
        if host_path.exists():
            recorded = json.loads(host_path.read_text())
            if any(recorded[k] != v for k, v in manifest.items()):
                raise ValueError("existing trials use a different configuration, collector or executable")
            manifest = recorded
        else:
            manifest.update(topology=json.loads(output(["lscpu", "--json"])), started=now())
            (campaign.dir / "build.json").write_text(json.dumps(binary.manifest, indent=2) + "\n")
            shutil.copyfile(source_archive, campaign.dir / SOURCE_ARCHIVE)
            host_path.write_text(json.dumps(manifest, indent=2) + "\n")
        path = campaign.dir / "trials.jsonl"
        existing = read_rows(path)
        if len(existing) > len(jobs):
            raise ValueError("unexpected extra trials")
        with path.open("a") as log:
            for i, job in enumerate(jobs):
                if i < len(existing):
                    validate(existing[i], job, manifest)
                    continue
                result = campaign.invoke([binary.path, job["case"], job["reader_work"], job["dose"],
                                          args.messages, *campaign.cpus])
                result.check_returncode()
                row = json.loads(result.stdout)
                if any(row[k] != job[k] for k in ("case", "reader_work")):
                    raise ValueError(f"wrong compiled workload: {job}")
                row.update(job, binary_sha256=manifest["binary_sha256"], launch=campaign.last_trial)
                validate(row, job, manifest)
                print(json.dumps(row, separators=(",", ":"), allow_nan=False), file=log, flush=True)
                if job["position"] == len(CASES) * len(ARMS):
                    print(f"{now()} completed round {job['iteration']}/{ROUNDS}", flush=True)


def archive(source, target):
    manifest = json.loads((source / "host.json").read_text())
    build = json.loads((source / "build.json").read_text())
    if (sha(source / SOURCE_ARCHIVE) != build["bring_source_archive_sha256"]
            or build["binary_sha256"] != manifest["binary_sha256"] or manifest["schedule"] != list(schedule())):
        raise ValueError("header snapshot, schedule or executable identity differs")
    thermal = {r["trial"]: r for r in read_rows(source / "thermal.jsonl")}
    digests, seen = {}, set()
    for job, row in zip(schedule(), read_rows(source / "trials.jsonl"), strict=True):
        validate(row, job, manifest)
        if row["timed_digest"] is not None:
            value = (row["timed_digest"], row["validation_digest"])
            if digests.setdefault(row["mix_rounds"], value) != value:
                raise ValueError("digest disagrees across queues or repetitions")
        launch = row["launch"]
        if launch["trial"] in seen or launch != thermal.get(launch["trial"]):
            raise ValueError("duplicate trial or missing thermal record")
        seen.add(launch["trial"])
    target.mkdir(parents=True, exist_ok=True)
    for name in ("host.json", "build.json", SOURCE_ARCHIVE, "trials.jsonl", "thermal.jsonl"):
        data = (source / name).read_bytes()
        if name.endswith(".jsonl"):
            data = gzip.compress(data, compresslevel=9, mtime=0)
            name += ".gz"
        (target / name).write_bytes(data)
    (target / "SHA256SUMS").write_text("".join(
        f"{sha(p)}  {p.name}\n" for p in sorted(target.iterdir()) if p.is_file() and p.name != "SHA256SUMS"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    run = commands.add_parser("run")
    run.add_argument("--build", type=Path, required=True)
    run.add_argument("--output", type=Path, required=True)
    run.add_argument("--cpus", default="12,14")
    run.add_argument("--messages", type=int, default=8388608)
    run.add_argument("--pause", type=float, default=.75)
    run.add_argument("--max-start-temp", type=float, default=48)
    run.add_argument("--max-idle-busy", type=float, default=20)
    run.add_argument("--sensor", type=Path)
    run.set_defaults(rounds=ROUNDS)
    pack = commands.add_parser("archive")
    pack.add_argument("source", type=Path)
    pack.add_argument("target", type=Path)
    args = parser.parse_args()
    if args.action == "archive":
        archive(args.source, args.target)
    else:
        with open(f"/tmp/bring-benchmark-campaign-{os.getuid()}.lock", "a") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            collect(args)
