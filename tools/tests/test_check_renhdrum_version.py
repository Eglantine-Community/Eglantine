#!/usr/bin/env python3
# SPDX-FileCopyrightText: Copyright 2027 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

import contextlib
import importlib.util
import io
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SPEC = importlib.util.spec_from_file_location(
    "check_renhdrum_version",
    Path(__file__).resolve().parent.parent / "ci" / "check-renhdrum-version.py")
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)

CLONE = "          git clone --depth 1 --branch {} \\\n            https://github.com/trzz1214/RenHDrum dir\n"
PINS = {
    ".github/workflows/build-windows.yml": ("  RENHDRUM_VERSION: {}\n", "v0.9.3"),
    ".github/workflows/build-linux.yml": (CLONE, "v0.9.3"),
    ".github/workflows/build-macos.yml": (CLONE, "v0.9.3"),
    "nix/renhdrum.nix": ('  version = "{}";\n', "0.9.3"),
}


class VersionPinTest(unittest.TestCase):
    def run_main(self, overrides=None):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            header = root / "externals/renhdrum/renhdrum.h"
            header.parent.mkdir(parents=True)
            header.write_text("#define RENHDRUM_VERSION 0x000903\n", encoding="utf-8")
            for name, (template, version) in PINS.items():
                path = root / name
                path.parent.mkdir(parents=True, exist_ok=True)
                value = (overrides or {}).get(name, version)
                path.write_text(template.format(value), encoding="utf-8")
            errors = io.StringIO()
            with mock.patch.object(MODULE, "ROOT", root), contextlib.redirect_stderr(errors):
                return MODULE.main(), errors.getvalue()

    def test_matching_pins_pass(self):
        self.assertEqual(self.run_main(), (0, ""))

    def test_other_version_fails(self):
        for name, (_, version) in PINS.items():
            with self.subTest(name=name):
                code, errors = self.run_main({name: version.replace("0.9.3", "0.9.2")})
                self.assertEqual(code, 1)
                self.assertIn(name, errors)

    def test_tag_suffix_fails(self):
        for name, (_, version) in PINS.items():
            for suffix in ("-rc.1", ".1", "+build"):
                with self.subTest(name=name, suffix=suffix):
                    code, errors = self.run_main({name: version + suffix})
                    self.assertEqual(code, 1)
                    self.assertIn(version + suffix, errors)


if __name__ == "__main__":
    unittest.main()
