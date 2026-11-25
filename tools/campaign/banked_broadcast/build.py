"""Build four broadcast comparisons with the exact reader code from the preceding study."""

import argparse
import gzip
import io
import json
from pathlib import Path
import shlex
import shutil
import subprocess
import sys
import tarfile
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT))
from cpp.provenance import checkout, digest, metadata_path

REFERENCE = ROOT / "docs/results/2026-11-24-useful-reader/raw/build.json"
CLIENT = ROOT / "tools/campaign/useful_reader/useful_reader.cpp"
BBQ_ADAPTER = ROOT / "cpp/comparisons/benchmark_folly_spsc_queue.cpp"
SOURCE_ARCHIVE = "bring-headers.tar.gz"


def archive_headers(root, headers, output):
    # A versioned archive of precisely the library headers seen by the compiler
    # makes this build reproducible while the library working tree is uncommitted.
    with output.open("wb") as stream, gzip.GzipFile(filename="", mode="wb", fileobj=stream, mtime=0) as compressed:
        with tarfile.open(fileobj=compressed, mode="w") as tar:
            for name in sorted(headers):
                data = (root / name).read_bytes()
                entry = tarfile.TarInfo(name)
                entry.mode, entry.size = 0o644, len(data)
                tar.addfile(entry, io.BytesIO(data))


def build(bring_root, output, compiler):
    reference = json.loads(REFERENCE.read_text())
    # Freeze the old benchmark, its compiler settings and the external comparator.
    # The three Bring adapters all select headers from the same new source tree.
    original_sources = {name: value for name, value in reference["sources"].items()
                        if not name.startswith("deps/bring/")}
    for name, expected in original_sources.items():
        if digest(ROOT / name) != expected:
            raise ValueError(f"preceding study input changed: {name}")
    compiler_version = subprocess.check_output([compiler, "--version"], text=True)
    original_flags = reference["command"][1:reference["command"].index("-I")]
    output.mkdir(parents=True, exist_ok=True)
    workload_prefix, entry, _ = CLIENT.read_text().partition("\nint main(int argc, char **argv)")
    if not entry:
        raise ValueError("could not separate the study's reader and writer code from its command-line driver")
    generated_workloads = output / "useful_reader_workloads.inc"
    generated_workloads.write_text(workload_prefix)
    adapter = BBQ_ADAPTER.read_text()
    generated_adapter = output / "bbq_adapter.inc"
    generated_adapter.write_text(adapter[adapter.index("template <std::size_t BlockSize> class BbqAdapter"):
                                         adapter.index("void BM_BBQ_Spsc(")])
    if digest(generated_adapter) != reference["generated_adapter_sha256"]:
        raise ValueError("likewise/BBQ adapter differs from the earlier study")

    source = HERE / "banked_broadcast.cpp"
    binary = output / "banked_broadcast"
    depfile = output / "banked_broadcast.d"
    with tempfile.TemporaryDirectory(dir=output, prefix="compile-") as directory:
        frozen = Path(directory)
        include = frozen / "cpp/include"
        shutil.copytree(bring_root / "cpp/include", include)
        command = [compiler, *original_flags, "-I", str(output), "-I", str(ROOT / "cpp/comparisons"),
                   "-I", str(ROOT / "tools/campaign/padding"), "-I", str(include),
                   "-isystem", str(ROOT / "contrib/bbq"), "-MD", "-MF", str(depfile),
                   str(source), "-lrt", "-fuse-ld=mold", "-o", str(binary)]
        subprocess.run(command, check=True)
        dependencies = [Path(t).resolve() for t in shlex.split(depfile.read_text().replace("\\\n", " "))[1:]]
        headers = {p.relative_to(frozen).as_posix(): digest(p) for p in dependencies if p.is_relative_to(include)}
        if not headers or any(p.is_relative_to(ROOT / "deps/bring") for p in dependencies):
            raise ValueError("unexpected Bring include path")
        if any(digest(bring_root / name) != value for name, value in headers.items()):
            raise ValueError("the Bring headers changed during compilation")
        archive_headers(frozen, headers, output / SOURCE_ARCHIVE)

    sources = {name: digest(ROOT / name) for name in original_sources}
    for p in [source, Path(__file__).resolve(), REFERENCE]:
        sources[p.relative_to(ROOT).as_posix()] = digest(p)
    # The extracted source archive is also a complete valid --bring input.
    library = checkout(bring_root) if (bring_root / ".git").exists() else {"revision": None, "dirty": None}
    manifest = dict(binary_sha256=digest(binary), benchmark_build=checkout(ROOT), bring_build=library,
                    external_inputs={"bbq": checkout(ROOT / "contrib/bbq")},
                    previous_binary_sha256=reference["binary_sha256"], sources=sources,
                    bring_headers=headers, bring_source_archive_sha256=digest(output / SOURCE_ARCHIVE),
                    generated_adapter_sha256=digest(generated_adapter),
                    generated_workloads_sha256=digest(generated_workloads),
                    compiler_version=compiler_version, previous_compiler_version=reference["compiler_version"],
                    command=command, capacity=16384, payload_bytes=64, reclamation_segments=4,
                    publication_stride=8, bank_width=16, bank_count=8, bbq_block=64)
    metadata_path(binary).write_text(json.dumps(manifest, sort_keys=True, indent=2) + "\n")
    print(binary)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bring", required=True, type=Path, help="library checkout or extracted header archive")
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--compiler", default="clang++")
    args = parser.parse_args()
    build(args.bring.resolve(), args.output.resolve(), args.compiler)
