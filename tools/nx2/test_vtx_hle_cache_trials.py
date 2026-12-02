#!/usr/bin/env python3

# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

RUNNER = Path(__file__).with_name("vtx_hle_cache_trials.py").resolve()
RECIPE = "nvn_pipelines.k0123456789abcdef.bin"
DRIVER = "nvn_pipelines.vkcache"


class CacheTrials(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.seed = self.root / "seeds"
        self.seed.mkdir()
        (self.seed / RECIPE).write_bytes(b"test recipe")
        (self.seed / DRIVER).write_bytes(b"test driver cache")
        (self.seed / "vulkan_legacy.bin").write_bytes(b"must not copy")

    def run_trial(self, mode, output, args=(), env=None):
        return subprocess.run(
            [sys.executable, "-I", str(RUNNER), "--mode", mode, "--output", str(output),
             *map(str, args)], env=env, capture_output=True, timeout=12,
        )

    @staticmethod
    def manifest(output):
        return json.loads((output / "trial.json").read_text(encoding="utf-8"))

    def test_cache_modes_and_hashes(self):
        for mode, expected in (
            ("cold", ()), ("recipe-only", (RECIPE,)), ("driver-file-only", (DRIVER,)),
            ("both", (RECIPE, DRIVER)),
        ):
            with self.subTest(mode=mode):
                output = self.root / mode
                args = []
                if RECIPE in expected:
                    args += ["--recipe", self.seed / RECIPE]
                if DRIVER in expected:
                    args += ["--driver-file", self.seed / DRIVER]
                result = self.run_trial(mode, output, args)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(set(p.name for p in (output / "nvn-cache").iterdir()),
                                 set(expected))
                manifest = self.manifest(output)
                self.assertEqual(manifest["status"], "ready")
                self.assertEqual(manifest["mode"], mode)
                self.assertEqual(manifest["seed_files"], [
                    {"name": name, "bytes": (self.seed / name).stat().st_size,
                     "sha256": hashlib.sha256((self.seed / name).read_bytes()).hexdigest()}
                    for name in expected
                ])
        self.assertEqual((self.seed / RECIPE).read_bytes(), b"test recipe")

    def test_existing_output_refused_without_writing(self):
        output = self.root / "existing"
        output.mkdir()
        marker = output / "keep"
        marker.write_text("untouched", encoding="utf-8")
        result = self.run_trial("cold", output)
        self.assertEqual(result.returncode, 2)
        self.assertEqual(list(output.iterdir()), [marker])
        self.assertEqual(marker.read_text(encoding="utf-8"), "untouched")

    def test_invalid_seeds_do_not_create_output(self):
        output = self.root / "output"
        for mode, args in (
            ("cold", ("--recipe", self.seed / RECIPE)),
            ("both", ("--recipe", self.seed / RECIPE)),
            ("recipe-only", ("--recipe", self.seed / "vulkan_legacy.bin")),
            ("driver-file-only", ("--driver-file", self.root / DRIVER)),
        ):
            with self.subTest(mode=mode):
                self.assertEqual(self.run_trial(mode, output, args).returncode, 2)
                self.assertFalse(output.exists())

    def test_timeout_required_and_validated(self):
        output = self.root / "output"
        self.assertEqual(self.run_trial("cold", output, ["--"]).returncode, 2)
        for timeout in ((), ("--timeout-seconds", "nan"), ("--timeout-seconds", "0"),
                        ("--timeout-seconds", "86401")):
            args = [*timeout, "--", sys.executable, "-c", "raise SystemExit('never run')"]
            self.assertEqual(self.run_trial("cold", output, args).returncode, 2)
        self.assertFalse(output.exists())

    def test_foreground_exact_arguments_and_cache_environment(self):
        output = self.root / "output"
        old = self.root / "profile-cache"
        old.mkdir()
        saved = old / RECIPE
        saved.write_bytes(b"untouched live cache")
        inherited = {
            **os.environ,
            "EDEN_NX2_NVN_CACHE_DIR": str(old),
            "MESA_SHADER_CACHE_DISABLE": "false",
        }
        # The semicolon, spaces and dollar sign must be passed verbatim, not interpreted.
        argument = "two words; $PATH"
        fake = ("import json,os,sys; from pathlib import Path;"
                "p=os.environ['EDEN_NX2_NVN_CACHE_DIR'];"
                "Path(p,'fake-output').write_text('ok');"
                "print(json.dumps([p, os.environ['MESA_SHADER_CACHE_DISABLE'], sys.argv[1]]));"
                "sys.exit(7)")
        result = self.run_trial("cold", output, [
            "--disable-mesa-disk-cache", "--timeout-seconds", 10, "--",
            sys.executable, "-c", fake, argument,
        ], env=inherited)
        self.assertEqual(result.returncode, 7, result.stderr)
        manifest = self.manifest(output)
        self.assertEqual(manifest["status"], "exited")
        self.assertEqual(manifest["child_exit_code"], 7)
        self.assertNotIn(argument, (output / "trial.json").read_text(encoding="utf-8"))
        cache = output / "nvn-cache"
        log = json.loads((output / "child.log").read_text(encoding="utf-8"))
        self.assertEqual(log, [str(cache), "true", argument])
        self.assertTrue((cache / "fake-output").is_file())
        self.assertEqual(saved.read_bytes(), b"untouched live cache")

    def test_timeout_records_outcome(self):
        output = self.root / "output"
        result = self.run_trial("cold", output, [
            "--timeout-seconds", 0.4, "--", sys.executable, "-c",
            "import time; print('started', flush=True); time.sleep(20)",
        ])
        self.assertEqual(result.returncode, 124, result.stderr)
        self.assertEqual(self.manifest(output)["status"], "timeout")
        self.assertIn("started", (output / "child.log").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
