import json
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
from types import SimpleNamespace
import unittest

CPP = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(CPP))
from provenance import digest, metadata_path, snapshot_binary
from buffers.spmc.run_spmc_byte_comparison import load_calibration


def write_build(path, program, version):
    path.write_text(f"#!{sys.executable}\n" + program)
    path.chmod(0o700)
    build = {"revision": version, "dirty": False}
    manifest = {"binary_sha256": digest(path), "benchmark_build": build, "bring_build": build,
                "external_inputs": {"quill_headers_sha256": "fixture"}}
    metadata_path(path).write_text(json.dumps(manifest))
    return manifest


@unittest.skipUnless(os.name == "posix", "test executables use a Python shebang")
class BinaryProvenance(unittest.TestCase):
    def test_rebuild_between_trials(self):
        with TemporaryDirectory() as directory:
            source = Path(directory) / "compare"
            first = write_build(source, "print(1)", "first")
            with snapshot_binary(source) as run:
                second = write_build(source, "print(2)", "second")
                self.assertEqual(subprocess.check_output([run.path]), b"1\n")
                self.assertEqual(run.source, source)
                self.assertEqual(run.path.parent, source.parent)
                self.assertEqual(run.identity["binary_sha256"], first["binary_sha256"])
                self.assertEqual(run.identity["external_inputs"], first["external_inputs"])
                self.assertEqual(run.manifest, first)
            self.assertFalse(run.path.exists())
            with snapshot_binary(source) as next_run:
                self.assertEqual(next_run.manifest, second)
                self.assertEqual(subprocess.check_output([next_run.path]), b"2\n")

    def test_mismatched_manifest_fails_before_launch_and_cleans_up(self):
        with TemporaryDirectory() as directory:
            source = Path(directory) / "compare"
            write_build(source, "print(1)", "first")
            source.write_text("print(2)")
            with self.assertRaisesRegex(ValueError, "binary does not match"):
                with snapshot_binary(source):
                    self.fail("mismatched binary was accepted")
            self.assertEqual(set(source.parent.iterdir()), {source, metadata_path(source)})

    def test_calibration_for_rebuilt_binary_cannot_label_running_sweep(self):
        with TemporaryDirectory() as directory:
            source = Path(directory) / "compare"
            write_build(source, "print(1)", "first")
            with snapshot_binary(source) as run:
                second = write_build(source, "print(2)", "second")
                calibration = Path(str(source) + ".calibration.json")
                calibration.write_text(json.dumps({"binary_sha256": second["binary_sha256"]}))
                args = SimpleNamespace(calibration=None, cpus=[0, 1], policies=["inline"],
                                       traces=["small"], segments=4, tango_depth=0)
                with self.assertRaisesRegex(ValueError, "binary SHA-256 differs"):
                    load_calibration(args, run)

    def test_mpmc_snapshots_diagnostics_and_timing_before_first_trial(self):
        # The first diagnostic invocation simulates a linker replacing both
        # build outputs. Launching through either build path would now fail.
        with TemporaryDirectory() as directory:
            root = Path(directory)
            originals = [root / "mpmc_compare", root / "mpmc_compare_diagnostics"]
            shas = {}
            for diagnostic, source in enumerate(originals):
                program = f"""
import json, os, sys
from pathlib import Path
marker = Path({str(root / 'rebuilt')!r})
if not marker.exists():
    marker.touch()
    for filename in {list(map(str, originals))!r}:
        path = Path(filename)
        replacement = path.with_suffix(".new")
        replacement.write_text("#!/bin/sh\\nexit 7\\n")
        replacement.chmod(0o700)
        os.replace(replacement, path)
args = dict(zip(sys.argv[1::2], sys.argv[2::2]))
print(json.dumps(dict(implementation=args["--implementation"], reader_padding=int(args["--reader-padding"]),
                      diagnostics={bool(diagnostic)}, valid=True)))
"""
                shas[bool(diagnostic)] = write_build(source, program, "initial")["binary_sha256"]
            output = root / "rows.jsonl"
            subprocess.run([sys.executable, CPP / "queues/mpmc/run_mpmc_comparison.py", "--bin-dir", root,
                            "--output", output, "--cpus", "0,1,2,3", "--repetitions", "1"],
                           check=True, capture_output=True)
            rows = [json.loads(line) for line in output.read_text().splitlines()]
            self.assertEqual([row["diagnostics"] for row in rows], [True] * 6 + [False] * 6)
            for row in rows:
                self.assertEqual(row["binary_sha256"], shas[row["diagnostics"]])


if __name__ == "__main__":
    unittest.main()
