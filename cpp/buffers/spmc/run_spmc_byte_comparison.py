#!/usr/bin/env python3
"""Compare reliable byte broadcasts with prejoined, pinned readers."""

import argparse
import itertools
import json
import math
from pathlib import Path
import random
import shlex
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from byte_calibration import read_calibration, record_calibration, validate_phase_evidence
from provenance import snapshot_binary


def cpu_list(value):
    try:
        cpus = [int(token) for token in value.split(",")]
    except ValueError:
        raise argparse.ArgumentTypeError("expected a comma-separated CPU list") from None
    if len(cpus) < 2 or min(cpus) < 0 or len(cpus) != len(set(cpus)):
        raise argparse.ArgumentTypeError("select distinct nonnegative CPUs for one writer and at least one reader")
    return cpus


def trial_orders(policies):
    return list(itertools.permutations(policies))


def load_calibration(args, binary):
    binary_digest = binary.identity["binary_sha256"]
    path = args.calibration or Path(str(binary.source) + ".calibration.json")
    output = path.with_name(path.name + ".new") if path.exists() else path
    command = ["python3", str(Path(__file__).with_name("calibrate_spmc_byte_padding.py")),
               "--binary", str(binary.source), "--cpus", f"{args.cpus[0]},{args.cpus[1]}",
               "--policies", *args.policies, "--traces", *args.traces, "--segments", str(args.segments),
               "--tango-depth", str(args.tango_depth), "--output", str(output)]
    regenerate = shlex.join(command)
    if output != path:
        regenerate += f" and pass --calibration {shlex.quote(str(output))} to this runner"
    if not path.is_file():
        raise ValueError(f"no calibration for {binary.source} (SHA-256 {binary_digest}). "
                         f"Run {regenerate} or select fixed --reader-padding 0 16")
    try:
        manifest, provenance = read_calibration(binary, path, "spmc")
    except ValueError as error:
        raise ValueError(f"{error}. Run {regenerate}") from error
    entries = {}
    for policy, trace in itertools.product(args.policies, args.traces):
        tango = policy == "tango"
        segments = None if tango else args.segments
        matches = [entry for entry in manifest["calibrations"]
                   if entry["policy"] == policy and entry["trace"] == trace and entry["segments"] == segments
                   and (not tango or not args.tango_depth or entry["mcache_depth"] == args.tango_depth)]
        if len(matches) != 1:
            raise ValueError(f"expected one calibration in {path} for {policy}/{trace}, "
                             f"segments={segments}, Tango depth={args.tango_depth or 'default'}; found {len(matches)}")
        entry = matches[0]
        validate_phase_evidence(entry, path)
        if entry.get("copy_class_correction") and "calibration_memcpy_offset" not in provenance:
            raise ValueError(f"copy path correction requires a pinned runtime memcpy implementation in {path}")
        if tango and (entry["tango_publisher"] not in ("avx", "scalar")
                      or type(entry["mcache_depth"]) is not int or entry["mcache_depth"] < 1):
            raise ValueError(f"invalid Tango publisher or descriptor depth for {trace} in {path}")
        entries[policy, trace] = entry
    return entries, provenance


def run_trial(args, binary, policy, workload, validation, calibrations):
    readers, trace, padding, scope = workload
    cpus = args.cpus[:readers + 1]
    tango = policy == "tango"
    items = args.validation_items if validation else (args.small_items if trace == "small" else args.large_items)
    command = [str(binary.path), "--policy", policy, "--trace", trace,
               "--cpus", ",".join(map(str, cpus)), "--reader-padding", str(padding),
               "--pad-scope", scope, "--items", str(items), "--warmup", str(args.warmup),
               "--segments", str(args.segments)]
    if padding == "writer+1":
        entry = calibrations[policy, trace]
        command.extend(["--padding-schedule", ",".join(map(str, entry["reader_padding_by_phase"]))])
        if entry.get("copy_class_correction", False):
            command.append("--copy-class-correction")
    if tango and args.tango_depth:
        command.extend(["--tango-depth", str(args.tango_depth)])
    if validation:
        command.append("--validate")
    trial = subprocess.run(command, capture_output=True, text=True, timeout=args.timeout)
    if trial.returncode:
        raise RuntimeError(f"{command} failed ({trial.returncode}): {trial.stdout}{trial.stderr}")
    row = json.loads(trial.stdout)
    expected = {"policy": policy, "trace": trace, "cpus": cpus, "readers": readers,
                "pad_scope": scope, "items": items, "warmup": args.warmup,
                "validation": validation, "valid": True}
    if padding == "writer+1":
        # Earlier native binaries echoed the requested name. Both raw formats
        # still have to report the exact schedule, copy mode and libc offset.
        if row.get("reader_padding_mode") not in ("schedule", "writer+1"):
            raise RuntimeError(f"expected scheduled padding for {command}: {row}")
        expected["reader_padding"] = None
        expected["reader_padding_basis"] = entry.get("reader_padding_basis", "explicit-phase-schedule")
        expected["reader_padding_by_phase"] = entry["reader_padding_by_phase"]
        expected["copy_class_correction"] = entry.get("copy_class_correction", False)
        if tango:
            expected["tango_publisher"] = entry["tango_publisher"]
            expected["mcache_depth"] = entry["mcache_depth"]
    else:
        expected["reader_padding_mode"] = "fixed"
        expected["reader_padding"] = int(padding)
    expected["segments"] = None if tango else args.segments
    if tango and args.tango_depth:
        expected["mcache_depth"] = args.tango_depth
    if any(k not in row or row[k] != v for k, v in expected.items()):
        raise RuntimeError(f"unexpected trial result for {command}: {row}")
    publications = row["publications_per_second"]
    deliveries = row["deliveries_per_second"]
    if (not 0 < publications < math.inf or not math.isclose(deliveries, publications * readers, rel_tol=1e-5)):
        raise RuntimeError(f"inconsistent publication or delivery rate for {command}: {row}")
    if padding == "writer+1":
        record_calibration(row, entry, validation)
    return row


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--binary", type=Path, default=Path("build/clang-mold-release/cpp/spmc_byte_compare"))
    parser.add_argument("--cpus", type=cpu_list, required=True,
                        help="writer,reader1,reader2,... on distinct physical cores, e.g. 2,4,6,8,10")
    parser.add_argument("--readers", nargs="+", type=int,
                        help="use prefixes of the CPU list (default: 1, 2 and 4 readers where available)")
    parser.add_argument("--policies", nargs="+", choices=("adapt128", "inline", "tango"), default=["adapt128", "inline"],
                        help="compare the two Bring buffers by default; select tango when built with Firedancer")
    parser.add_argument("--traces", nargs="+", default=["small", "mixed", "alias"],
                        help="small, mixed, alias (508-byte payload), size-burst or pitch-N (encoded frame size)")
    parser.add_argument("--one-padded", action=argparse.BooleanOptionalAction, default=False,
                        help="also pad a single reader in multi-reader runs")
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--reader-padding", nargs="+", choices=("0", "16", "writer+1"),
                       help="compare selected modes (default: unpadded and calibrated writer+1)")
    modes.add_argument("--writer-plus-one-only", action="store_true", help="alias for --reader-padding writer+1")
    parser.add_argument("--calibration", type=Path, help="instruction-calibration JSON for this binary and libc")
    parser.add_argument("--segments", type=int, choices=(2, 4), default=4, help="reclamation segments for Bring")
    parser.add_argument("--tango-depth", type=int, default=0,
                        help="override Tango's descriptor depth (power of two, 0 uses its default geometry)")
    parser.add_argument("--small-items", type=int, default=16_777_216, help="timed records for the four-byte trace")
    parser.add_argument("--large-items", type=int, default=2_097_152, help="timed records for mixed and 508-byte traces")
    parser.add_argument("--warmup", type=int, default=262_144)
    parser.add_argument("--validation-items", type=int, default=262_147)
    parser.add_argument("--rounds", type=int,
                        help="timed rounds following validation (default: complete order cycles covering at least six rounds)")
    parser.add_argument("--timeout", type=int, default=120, help="wall-clock timeout in seconds per subprocess")
    parser.add_argument("--seed", type=int, default=20261121)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    readers = args.readers or [n for n in (1, 2, 4) if n < len(args.cpus)]
    if min(readers) < 1 or max(readers) >= len(args.cpus):
        parser.error("each requested reader count needs that many reader CPUs in addition to the writer")
    if any(len(values) != len(set(values)) for values in (readers, args.policies, args.traces)):
        parser.error("reader counts, policies and traces must each be distinct")
    orders_per_cycle = trial_orders(args.policies)
    if args.rounds is None:
        args.rounds = math.ceil(6 / len(orders_per_cycle)) * len(orders_per_cycle)
    if min(args.rounds, args.small_items, args.large_items, args.validation_items, args.timeout) < 1 or args.warmup < 0:
        parser.error("counts and timeout must be positive and warmup must be nonnegative")
    if args.tango_depth < 0 or args.tango_depth & (args.tango_depth - 1):
        parser.error("Tango depth must be zero or a power of two")
    if args.tango_depth and "tango" not in args.policies:
        parser.error("a Tango depth override requires the tango policy")

    padding_modes = args.reader_padding or (["writer+1"] if args.writer_plus_one_only else ["0", "writer+1"])
    if len(set(padding_modes)) != len(padding_modes):
        parser.error("--reader-padding must select distinct modes")
    workloads = [(n, trace, padding, scope)
                 for n in readers for trace in args.traces
                 for padding in padding_modes for scope in ("all", "one")
                 if scope == "all" or (padding != "0" and n > 1 and args.one_padded)]
    with snapshot_binary(args.binary) as binary:
        calibrations, provenance = {}, {}
        if "writer+1" in padding_modes:
            try:
                calibrations, provenance = load_calibration(args, binary)
            except (OSError, KeyError, TypeError, AttributeError, ValueError, subprocess.CalledProcessError) as error:
                parser.error(str(error))
        run(args, binary, workloads, orders_per_cycle, calibrations, provenance)


def run(args, binary, workloads, orders_per_cycle, calibrations, provenance):
    rng = random.Random(args.seed)
    with args.output.open("x") as output:
        for round_id in range(args.rounds + 1):
            validation = round_id == 0
            slot = (round_id - 1) % len(orders_per_cycle)
            if not validation and slot == 0:
                orders = {case: rng.sample(orders_per_cycle, len(orders_per_cycle)) for case in workloads}
            for case in rng.sample(workloads, len(workloads)):
                order = rng.choice(orders_per_cycle) if validation else orders[case][slot]
                for policy in order:
                    row = run_trial(args, binary, policy, case, validation, calibrations)
                    if case[2] == "writer+1":
                        if ("calibration_memcpy_offset" in provenance
                                and row.get("libc_memcpy_offset") != provenance["calibration_memcpy_offset"]):
                            raise RuntimeError("the benchmark resolved a different memcpy implementation than its calibration")
                        row.update(provenance)
                    if provenance:
                        row["sweep_calibration_sha256"] = provenance["calibration_sha256"]
                    row.update(round=round_id, **binary.identity)
                    print(json.dumps(row), file=output, flush=True)
            print("validation passed" if validation else f"round {round_id}/{args.rounds}", flush=True)


if __name__ == "__main__":
    main()
