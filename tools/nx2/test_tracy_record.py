#!/usr/bin/env python3

# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

import os
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))
from tracy_record import prune


class RetentionTest(unittest.TestCase):
    def test_prunes_oldest_until_both_limits_hold(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            for index in range(3):
                path = directory / f"{index}.tracy"
                path.write_bytes(b"x" * 10)
                os.utime(path, (index + 1, index + 1))
            prune(directory, 21, 3)
            self.assertEqual(sorted(path.name for path in directory.glob("*.tracy")),
                             ["1.tracy", "2.tracy"])
            prune(directory, 100, 1)
            self.assertEqual(sorted(path.name for path in directory.glob("*.tracy")), ["2.tracy"])


if __name__ == "__main__":
    unittest.main()
