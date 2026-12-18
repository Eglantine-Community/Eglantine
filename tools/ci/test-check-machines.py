#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Self-test for ctil --check and tools/ci/check-machines.py."""

import argparse
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CORE_FILES = (
    'src/core/package.lisp',
    'src/core/types.lisp',
    'src/core/bits.lisp',
    'src/core/host.lisp',
)


def run_check(ctil: Path, files: list[Path], cache: Path | None = None):
    cmd = [str(ctil), '--check']
    if cache is not None:
        cmd.extend(['--cache', str(cache)])
    cmd.extend(str(f) for f in files)
    return subprocess.run(cmd, capture_output=True, text=True, timeout=30)


def main() -> int:
    ap = argparse.ArgumentParser(description='Self-test for ctil --check')
    ap.add_argument('ctil', type=Path, help='Path to ctil binary')
    args = ap.parse_args()

    ctil = args.ctil.resolve()
    core = [ROOT / p for p in CORE_FILES]

    with tempfile.TemporaryDirectory(prefix='xspe-test-check-machines-') as td:
        td_path = Path(td)
        cache = td_path / 'cache'
        cache.mkdir()

        # 1. Valid entry with fixed-width runtime types passes (and caches cleanly).
        ok_file = td_path / 'ok.lisp'
        ok_file.write_text(
            '(in-package :core)\n'
            '(defun add-u64 (a b)\n'
            '  (declare (type u64 a b))\n'
            '  (wrap 64 (+ a b)))\n'
            '(define-entry main "main" ()\n'
            '  (wrap 32 (add-u64 1 2)))\n',
            encoding='utf-8',
        )
        r = run_check(ctil, core + [ok_file], cache=cache)
        if r.returncode != 0:
            print(f'FAIL: valid file rejected: {r.stderr}', file=sys.stderr)
            return 1
        r2 = run_check(ctil, core + [ok_file], cache=cache)
        if r2.returncode != 0:
            print(f'FAIL: cached valid file rejected: {r2.stderr}', file=sys.stderr)
            return 1

        # 2. Invalid runtime type `(type i64 ...)` (regression from #2453) must fail.
        bad_type = td_path / 'bad_type.lisp'
        bad_type.write_text(
            '(in-package :core)\n'
            '(defun bad-i64 (a)\n'
            '  (declare (type u64 a))\n'
            '  (let ((x a))\n'
            '    (declare (type i64 x))\n'
            '    x))\n'
            '(define-entry main "main" ()\n'
            '  (wrap 32 (bad-i64 0)))\n',
            encoding='utf-8',
        )
        r = run_check(ctil, core + [bad_type], cache=cache)
        if r.returncode == 0 or 'no fixed-width runtime representation' not in (r.stderr or ''):
            print(f'FAIL: invalid (type i64) not caught (rc={r.returncode}): {r.stderr}', file=sys.stderr)
            return 1

        # 3. Missing package reference must fail.
        bad_pkg = td_path / 'bad_pkg.lisp'
        bad_pkg.write_text(
            '(in-package :core)\n'
            '(defun bad-pkg () (no.such.pkg:missing-fn 1))\n'
            '(define-entry main "main" () (bad-pkg))\n',
            encoding='utf-8',
        )
        r = run_check(ctil, core + [bad_pkg], cache=cache)
        if r.returncode == 0 or 'no package' not in (r.stderr or '').lower():
            print(f'FAIL: missing package not caught (rc={r.returncode}): {r.stderr}', file=sys.stderr)
            return 1

        # 4. Syntax error must fail.
        bad_syn = td_path / 'bad_syn.lisp'
        bad_syn.write_text('(in-package :core)\n(defun broken (x)\n', encoding='utf-8')
        r = run_check(ctil, core + [bad_syn], cache=cache)
        if r.returncode == 0:
            print('FAIL: syntax error not caught', file=sys.stderr)
            return 1

    print('OK: ctil --check passes valid entry (cold+cached) and catches i64 type, missing package, syntax error')
    return 0


if __name__ == '__main__':
    sys.exit(main())
