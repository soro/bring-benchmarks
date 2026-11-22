"""Identify the exact library and benchmark sources used to build a C++ executable."""
import argparse
from functools import cache
import hashlib
import json
from pathlib import Path
import subprocess

BENCH_ROOT = Path(__file__).resolve().parents[1]


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def checkout(root):
    def git(*args):
        return subprocess.check_output(["git", "-C", root, *args], text=True).strip()
    return {"revision": git("rev-parse", "HEAD"),
            "dirty": bool(git("status", "--porcelain", "--untracked-files=normal"))}


def stamp(binary, bring_root):
    include = bring_root / "cpp/include"
    if not include.is_dir():  # Checkpoints preceding the source-layout migration
        include = bring_root / "cpp/implementations/include"
    if not (include / "bring").is_dir():
        raise ValueError(f"could not locate public Bring headers in {bring_root}")

    # Prefixes distinguish the two source trees even when the library is a submodule.
    files = {}
    for name, root, directory in (("bench", BENCH_ROOT, BENCH_ROOT / "cpp"), ("bring", bring_root, include)):
        for path in sorted(directory.rglob("*")):
            if path.is_file() and (path.suffix in (".c", ".cpp", ".hpp", ".py", ".cmake")
                                   or path.name == "CMakeLists.txt"):
                files[f"{name}/{path.relative_to(root).as_posix()}"] = digest(path)
    files["bench/CMakeLists.txt"] = digest(BENCH_ROOT / "CMakeLists.txt")
    manifest = {"binary_sha256": digest(binary), "benchmark_build": checkout(BENCH_ROOT),
                "bring_build": checkout(bring_root), "sources": files}
    metadata_path(binary).write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n")


def metadata_path(binary):
    return binary.with_name(binary.name + ".provenance.json")


@cache
def build_info(binary):
    path = metadata_path(binary)
    if not path.is_file():
        raise ValueError(f"missing {path}. Rebuild the benchmark with CMake, or copy its matching provenance file.")
    manifest = json.loads(path.read_text())
    if manifest["binary_sha256"] != digest(binary):
        raise ValueError(f"binary does not match {path}. Rebuild it or use its original provenance file.")
    return manifest


@cache
def run_identity(binary):
    manifest = build_info(binary)
    return {"binary_sha256": manifest["binary_sha256"],
            "benchmark_build": manifest["benchmark_build"], "bring_build": manifest["bring_build"],
            "benchmark_runner": checkout(BENCH_ROOT)}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--binary", type=Path, required=True)
    parser.add_argument("--bring-source", type=Path, required=True)
    args = parser.parse_args()
    stamp(args.binary.resolve(strict=True), args.bring_source.resolve(strict=True))
