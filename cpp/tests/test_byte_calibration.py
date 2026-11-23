"""Regression checks for attributing calibrated reader work to a timed byte workload."""

import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
from types import SimpleNamespace
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from buffers.spsc.run_spsc_byte_comparison import load_calibrations
from byte_calibration import record_calibration


def measurement(policy, trace, padding):
    return {
        "policy": policy, "trace": trace, "basis": "closed-success-trace", "reference_path": "timed success path",
        "reader_padding_basis": "explicit-phase-schedule", "copy_class_correction": False,
        "reader_padding_by_phase": [padding] * 16, "writer_instructions_by_phase": [99] * 16,
        "reader_unpadded_schedule_instructions_by_phase": [100 - padding] * 16,
        "reader_matched_instructions_by_phase": [100] * 16, "matches_by_phase": [3] * 16,
        "verification_windows_per_phase": 3,
        "zero_samples_by_phase": [[[99, 100 - padding]] * 3 for _ in range(16)],
        "verification_samples_by_phase": [[[99, 100]] * 3 for _ in range(16)],
    }


class ByteCalibration(unittest.TestCase):
    def setUp(self):
        self.directory = TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.path = Path(self.directory.name, "calibration.json")
        self.binary = SimpleNamespace(path=Path("binary"), identity={"binary_sha256": "current"})
        self.manifest = {
            "binary_sha256": "current", "family": "spsc", "libc_sha256": "test-libc", "memcpy_offset": 64,
            "training_starts": [16, 32, 48], "verification_starts": [160, 176, 192],
            "calibrations": [measurement("record", "small", 4), measurement("record", "alias", 19),
                             measurement("aeron", "small", 24), measurement("aeron", "alias", 40)],
        }

    def load(self):
        self.path.write_text(json.dumps(self.manifest))
        with patch("byte_calibration.loaded_libc_digest", return_value="test-libc"), \
             patch("byte_calibration.runtime_memcpy", return_value=64):
            return load_calibrations(self.binary, self.path, ["record", "aeron"], ["small", "alias"])

    def test_policy_and_trace_each_select_their_own_schedule(self):
        entries, provenance = self.load()
        self.assertEqual({k: e["reader_padding_by_phase"][0] for k, e in entries.items()},
                         {("record", "small"): 4, ("record", "alias"): 19, ("aeron", "small"): 24, ("aeron", "alias"): 40})
        for validation, mode in [(True, "schedule"), (False, "writer+1")]:
            row = {}
            record_calibration(row, entries["aeron", "alias"], validation)
            self.assertEqual(row["reader_padding_mode"], mode)
            self.assertEqual(row["requested_reader_padding"], "writer+1")
        self.assertEqual(len(provenance["calibration_sha256"]), 64)

    def test_reject_missing_trace_or_duplicate_policy(self):
        self.manifest["calibrations"][1] = self.manifest["calibrations"][0]
        with self.assertRaisesRegex(ValueError, "expected one calibration"):
            self.load()

    def test_reject_wrong_target_or_memcpy(self):
        for key, value, reason in [("binary_sha256", "old", "binary SHA"), ("libc_sha256", "older", "libc SHA"),
                                   ("memcpy_offset", 48, "runtime memcpy"), ("family", "spmc", "different byte-buffer")]:
            with self.subTest(key=key), patch.dict(self.manifest, {key: value}):
                with self.assertRaisesRegex(ValueError, reason):
                    self.load()

    def test_reject_one_bad_phase_even_if_most_other_samples_match(self):
        entry = self.manifest["calibrations"][0]
        entry["verification_samples_by_phase"][15] = [[99, 100], [99, 25], [99, 25]]
        entry["matches_by_phase"][15] = 1
        with self.assertRaisesRegex(ValueError, "phase 15"):
            self.load()

    def test_reject_reusing_training_windows_as_holdout(self):
        self.manifest["verification_starts"][1] = self.manifest["training_starts"][0]
        with self.assertRaisesRegex(ValueError, "held-out windows"):
            self.load()


if __name__ == "__main__":
    unittest.main()
