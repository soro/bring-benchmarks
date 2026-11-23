#!/usr/bin/env python3
"""Build and run the Rust SPSC comparison and save every trial with its build inputs."""

import argparse
import csv
import json
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import sys
import tempfile

BENCH = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(BENCH / "cpp"))
from provenance import checkout, digest


def override_workspace(workspace, library):
    # Cargo path dependencies are relative to the manifest. Give this build its
    # own workspace view, retaining the exact driver and lockfile without
    # rewriting tracked manifests or moving the pinned submodule.
    (workspace / "rust").mkdir()
    (workspace / "deps").mkdir()
    shutil.copyfile(BENCH / "Cargo.toml", workspace / "Cargo.toml")
    shutil.copyfile(BENCH / "Cargo.lock", workspace / "Cargo.lock")
    shutil.copyfile(BENCH / "rust/Cargo.toml", workspace / "rust/Cargo.toml")
    (workspace / "rust/src").symlink_to(BENCH / "rust/src", target_is_directory=True)
    (workspace / "deps/bring").symlink_to(library, target_is_directory=True)


def source_state(library):
    sources = {}
    for label, root in (("bring", library), ("bench", BENCH)):
        crate = root / "rust"
        for path in [crate / "Cargo.toml", *sorted((crate / "src").rglob("*.rs"))]:
            sources[f"{label}/{path.relative_to(root).as_posix()}"] = digest(path)
    for name in ("Cargo.toml", "Cargo.lock", "rust/run_spsc.py", "cpp/provenance.py"):
        sources[f"bench/{name}"] = digest(BENCH / name)
    return {"benchmark_build": checkout(BENCH), "bring_build": checkout(library), "sources": sources}


def build(workspace, library, target, offline):
    command = ["cargo", "build", "--release", "--locked", "--manifest-path",
               str(workspace / "Cargo.toml"), "--target-dir", str(target), "-p", "bring-benchmarks-rust",
               "--bin", "benchmark_spsc", "--message-format=json-render-diagnostics"]
    if offline:
        command.append("--offline")
    result = subprocess.run(command, cwd=BENCH, stdout=subprocess.PIPE, text=True, check=True)
    artifacts = [m for m in map(json.loads, result.stdout.splitlines()) if m["reason"] == "compiler-artifact"]
    manifests = {Path(m["manifest_path"]).resolve() for m in artifacts if m["target"]["name"] == "bring"}
    if manifests != {(library / "rust/Cargo.toml").resolve()}:
        raise RuntimeError(f"unexpected Bring dependency selected by Cargo: {manifests}")
    executable, = [Path(m["executable"]) for m in artifacts if m["target"]["name"] == "benchmark_spsc"
                   and m.get("executable")]
    return executable


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bring-source", type=Path, help="use a local Bring checkout in place of the pinned submodule")
    parser.add_argument("--offline", action="store_true", help="build using the local Cargo dependency cache")
    parser.add_argument("--output", required=True, type=Path, help="new JSON file containing configuration and trials")
    parser.add_argument("options", nargs=argparse.REMAINDER, help="benchmark options after --")
    args = parser.parse_args()
    options = args.options[1:] if args.options[:1] == ["--"] else args.options
    if args.output.exists():
        parser.error("use a fresh output file")
    library = (args.bring_source or BENCH / "deps/bring").resolve(strict=True)
    state = source_state(library)
    with tempfile.TemporaryDirectory(prefix="bring-rust-bench-") as tmp:
        work = Path(tmp)
        workspace = BENCH
        if args.bring_source:
            override_workspace(work, library)
            workspace = work
        # A private target directory keeps concurrent Cargo builds from replacing
        # either the benchmark executable or its dependencies during this run.
        binary = build(workspace, library, work / "target", args.offline)
        if source_state(library) != state:
            raise RuntimeError("benchmark or library sources changed during compilation; retry the build")
        state["binary_sha256"] = digest(binary)
        proc = subprocess.run([binary, *options], text=True, stdout=subprocess.PIPE, check=True)
    lines = proc.stdout.splitlines()
    if len(lines) < 3 or not lines[0].startswith("items="):
        raise RuntimeError("expected the timed benchmark configuration and at least one trial")
    config = dict(field.split("=", 1) for field in lines[0].split())
    rows = []
    for row in csv.DictReader(lines[1:]):
        row["run"] = int(row["run"])
        row["round_position"] = int(row["round_position"])
        row["elapsed_ns"] = int(row["elapsed_ns"])
        row["checksum"] = int(row["checksum"])
        row["million_items_per_second"] = float(row["million_items_per_second"])
        row["ns_per_item"] = float(row["ns_per_item"])
        rows.append(row)
    rustc = os.environ.get("RUSTC", "rustc")
    state.update(arguments=options, configuration=config, rustc=subprocess.check_output([rustc, "-vV"], text=True),
                 rustflags=os.environ.get("RUSTFLAGS"), cargo_encoded_rustflags=os.environ.get("CARGO_ENCODED_RUSTFLAGS"),
                 command=shlex.join([binary.name, *options]), trials=rows)
    with args.output.open("x") as output:
        json.dump(state, output, indent=2)
        output.write("\n")
    print(proc.stdout, end="")


if __name__ == "__main__":
    main()
