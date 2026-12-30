#!/usr/bin/env python3

# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

import json
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))
from tracy_overhead import compare


class OverheadTest(unittest.TestCase):
    def test_paired_trial_and_mismatch(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            baseline, profiled = root / "baseline", root / "profiled"
            for directory, fps in ((baseline, 100), (profiled, 80)):
                directory.mkdir()
                (directory / "suite.json").write_text(json.dumps({
                    "cases": ["test"], "variants": ["hle"], "repeats": 1,
                    "frame_limit": "unlocked", "resolution": "1x", "cache": "cold",
                }), encoding="utf-8")
                (directory / "trials.json").write_text(json.dumps([{
                    "case": "test", "variant": "hle", "repeat": 1, "status": "ok",
                    "result": {"presents_per_second": fps, "median_frametime_ms": 1000 / fps,
                               "median_game_fps": fps, "peak_rss_mib": fps},
                }]), encoding="utf-8")
            result = compare(baseline, profiled)
            self.assertAlmostEqual(result["median_change_percent"]["presents_per_second"], -20)
            self.assertAlmostEqual(result["median_change_percent"]["median_frametime_ms"], 25)
            suite = json.loads((profiled / "suite.json").read_text(encoding="utf-8"))
            suite["frame_limit"] = "capped"
            (profiled / "suite.json").write_text(json.dumps(suite), encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "suite mismatch: frame_limit"):
                compare(baseline, profiled)


if __name__ == "__main__":
    unittest.main()
