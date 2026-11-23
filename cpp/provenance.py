"""Identify the exact library and benchmark sources used to build a C++ executable."""
import argparse
from contextlib import contextmanager
from dataclasses import dataclass
import errno
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

BENCH_ROOT = Path(__file__).resolve().parents[1]


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def checkout(root):
    def git(*args):
        return subprocess.check_output(["git", "-C", root, *args], text=True).strip()
    return {"revision": git("rev-parse", "HEAD"),
            "dirty": bool(git("status", "--porcelain", "--untracked-files=normal"))}


def stamp(binary, bring_root, quill_headers_sha256=None):
    include = bring_root / "cpp/include"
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
    if quill_headers_sha256:
        manifest["external_inputs"] = {"quill_headers_sha256": quill_headers_sha256}
    metadata_path(binary).write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n")


def metadata_path(binary):
    return binary.with_name(binary.name + ".provenance.json")


@dataclass(frozen=True)
class BinarySnapshot:
    source: Path  # User-visible location for reruns and sidecar discovery.
    path: Path    # Private executable used for every probe and timed trial.
    manifest: dict
    identity: dict


@contextmanager
def snapshot_binary(binary):
    source = Path(binary).resolve(strict=True)
    if not os.access(source, os.X_OK):
        raise PermissionError(f"benchmark is not executable: {source}")
    sidecar = metadata_path(source)
    if not sidecar.is_file():
        raise ValueError(f"missing {sidecar}. Rebuild the benchmark with CMake, or copy its matching provenance file.")
    manifest = json.loads(sidecar.read_text())
    runner = checkout(BENCH_ROOT)
    # A sibling private executable preserves the runtime linker's $ORIGIN.
    try:
        temp = tempfile.NamedTemporaryFile(dir=source.parent, prefix=f".{source.stem}-",
                                           suffix=source.suffix, delete=False)
    except OSError as error:
        if error.errno not in (errno.EACCES, errno.EPERM, errno.EROFS):
            raise
        raise PermissionError(f"cannot create a private executable beside {source}. Copy the binary, its "
                              "provenance file and any relative shared libraries to a writable directory.") from error
    path = Path(temp.name)
    try:
        with temp, source.open("rb") as original:
            shutil.copyfileobj(original, temp)
        if digest(path) != manifest["binary_sha256"]:
            raise ValueError(f"binary does not match {sidecar}. Rebuild it or use its original provenance file.")
        path.chmod(0o500)
        identity = {key: manifest[key] for key in ("binary_sha256", "benchmark_build", "bring_build")}
        if "external_inputs" in manifest:
            identity["external_inputs"] = manifest["external_inputs"]
        identity["benchmark_runner"] = runner
        yield BinarySnapshot(source, path, manifest, identity)
    finally:
        if os.name == "nt":
            path.chmod(0o600)
        path.unlink()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--binary", type=Path, required=True)
    parser.add_argument("--bring-source", type=Path, required=True)
    parser.add_argument("--quill-headers-sha256", help="CMake-verified digest of the native Quill queue headers")
    args = parser.parse_args()
    stamp(args.binary.resolve(strict=True), args.bring_source.resolve(strict=True), args.quill_headers_sha256)
