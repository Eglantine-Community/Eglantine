#!/usr/bin/env python3
# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

import argparse
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from output import write_if_changed

CODECS = ("bc.lisp", "astc.lisp")


def core_files(cmake, source_root):
    pattern = (
        r"(?:set\(|list\(APPEND )XSPE_LISP\b(.*?)\)\s*$"
        r"|include\(\$\{CMAKE_CURRENT_LIST_DIR\}/(core/[\w/]+)\.cmake\)"
    )
    files = []
    for match in re.finditer(pattern, cmake.read_text(encoding="utf-8"), re.M | re.S):
        if match.group(2):
            nested = source_root / f"{match.group(2)}.cmake"
            files += core_files(nested, source_root)
        else:
            files += [
                cmake.parent / name
                for name in re.findall(
                    r"\$\{CMAKE_CURRENT_LIST_DIR\}/([\w/.]+\.lisp)", match.group(1)
                )
            ]
    return files


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--ctil", type=Path, required=True)
    parser.add_argument("--xspe", type=Path, required=True)
    parser.add_argument("--entries", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()

    source_root = args.xspe / "src"
    files = core_files(source_root / "files.cmake", source_root)
    if not files:
        raise SystemExit("texfmt.py: no XSPE_LISP files in xspe's src/files.cmake")
    files += [source_root / "lib" / "texfmt" / name for name in CODECS]

    args.output.parent.mkdir(parents=True, exist_ok=True)
    emitted = args.output.with_suffix(".emit")
    subprocess.run(
        [args.ctil, "--emit", emitted, "--engine", "texfmt", "--prefix", "xspe",
         *files, args.entries],
        check=True,
    )
    write_if_changed(args.output, emitted.read_text(encoding="utf-8"))
    emitted.unlink()


if __name__ == "__main__":
    main()
