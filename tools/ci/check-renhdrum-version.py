#!/usr/bin/env python3
# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def read_header_version(path: Path) -> str:
    text = path.read_text(encoding="utf-8")
    match = re.search(r"#define\s+RENHDRUM_VERSION\s+0x([0-9a-fA-F]{6})\b", text)
    if not match:
        raise ValueError(f"{path.relative_to(ROOT)}: missing RENHDRUM_VERSION")
    raw = int(match.group(1), 16)
    return f"{(raw >> 16) & 0xFF}.{(raw >> 8) & 0xFF}.{raw & 0xFF}"


def check_pin(rel_path: str, pattern: str, expected: str) -> str | None:
    path = ROOT / rel_path
    if not path.is_file():
        return f"{rel_path}: file not found"
    text = path.read_text(encoding="utf-8")
    matches = re.findall(pattern, text)
    if not matches:
        return f"{rel_path}: version pin not found"
    mismatches = [value for value in matches if value != expected]
    if mismatches:
        return f"{rel_path}: expected {expected}, found {', '.join(mismatches)}"
    return None


def main() -> int:
    header = ROOT / "externals/renhdrum/renhdrum.h"
    if not header.is_file():
        print("externals/renhdrum/renhdrum.h: file not found", file=sys.stderr)
        return 1
    try:
        version = read_header_version(header)
    except ValueError as err:
        print(str(err), file=sys.stderr)
        return 1

    tag = f"v{version}"
    checks = [
        (".github/workflows/build-windows.yml", r"RENHDRUM_VERSION:\s*(v\d+\.\d+\.\d+)", tag),
        (
            ".github/workflows/build-linux.yml",
            r"git\s+clone\b[^\n]*--branch\s+(v\d+\.\d+\.\d+)[^\n]*(?:\n[^\n]*)?RenHDrum",
            tag,
        ),
        (
            ".github/workflows/build-macos.yml",
            r"git\s+clone\b[^\n]*--branch\s+(v\d+\.\d+\.\d+)[^\n]*(?:\n[^\n]*)?RenHDrum",
            tag,
        ),
        ("nix/renhdrum.nix", r'version\s*=\s*"(\d+\.\d+\.\d+)"', version),
    ]

    errors = []
    for rel_path, pattern, expected in checks:
        error = check_pin(rel_path, pattern, expected)
        if error:
            errors.append(error)

    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
