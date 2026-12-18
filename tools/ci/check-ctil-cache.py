#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""check-ctil-cache.py - every test that runs ctil keeps its runs in ctil's run cache, and compiles the C through the
build's launcher (tests/caches.cmake, tests/CMakeLists.txt's xspe_test_caches).

A test runs ctil when its command is ctil in --eval or --emit (--read keeps nothing), or a CMake script given
-DCTIL=<ctil> (a test program in its place, as lib_hidgame_c's, is no ctil). Each says how it uses the run cache:

  ctil itself  --cache DIR after the mode (xspe_ctil_cache_args)
  a script     -DRUN_CACHE=DIR, or -DRUN_CACHE=OFF: it runs ctil without the cache on purpose (it tests a cache, a
               profile or ctil's command line) and is held to nothing more
A script given a run cache also gives -DCC_LAUNCHER= (empty: no launcher) when it is given -DCC= (it compiles C),
and reads them (the script, from the source tree, names ctil_cache_args or RUN_CACHE): an argument it never reads
keeps nothing.

  check-ctil-cache.py --ctest CTEST --build BUILD  the tests of the build tree BUILD, as CTEST --show-only=json-v1
                                                   lists them
  check-ctil-cache.py --json FILE                  the tests of a saved ctest --show-only=json-v1

Exit 1 with each test refused and why; else a line of the counts and the tests that run ctil without the cache.
"""

import json
import os
import re
import subprocess
import sys

MODES = ('--eval', '--emit', '--check')


def is_ctil(path):
    return re.search(r'(^|[/\\])ctil(\.exe)?$', path) is not None


def script_of(cmd):
    """the -P script of a cmake command, or None"""
    for i, a in enumerate(cmd[:-1]):
        if a == '-P':
            return cmd[i + 1]
    return None


def defines(cmd):
    """{NAME: value} of the command's -DNAME=value arguments (the last one of a name wins, as in cmake)"""
    d = {}
    for a in cmd:
        m = re.match(r'-D([A-Za-z_][A-Za-z0-9_]*)(?::[A-Z]+)?=(.*)$', a, re.S)
        if m:
            d[m.group(1)] = m.group(2)
    return d


def reads_cache(script, seen):
    """whether the script names ctil_cache_args or RUN_CACHE (None: it cannot be read here)"""
    if script not in seen:
        try:
            with open(script, encoding='utf-8') as f:
                text = f.read()
            seen[script] = re.search(r'\bctil_cache_args\b|\bRUN_CACHE\b', text) is not None
        except OSError:
            seen[script] = None
    return seen[script]


def check(tests):
    """(refused, counts, off): refused is [(test, why)], off the tests that give -DRUN_CACHE=OFF"""
    refused = []
    off = []
    counts = {'ctil': 0, 'cached': 0}
    scripts = {}
    for t in tests:
        name = t.get('name', '?')
        cmd = t.get('command') or []
        if not cmd:
            continue
        if is_ctil(cmd[0]):
            mode = next((a for a in cmd[1:] if a in MODES or a == '--read'), None)
            if mode not in MODES:
                continue
            counts['ctil'] += 1
            after = cmd[cmd.index(mode) + (2 if mode == '--emit' else 1):]
            if '--cache' in after:
                counts['cached'] += 1
            else:
                refused.append((name, f'ctil {mode} with no --cache after the mode (xspe_ctil_cache_args)'))
            continue
        d = defines(cmd)
        if 'CTIL' not in d or not is_ctil(d['CTIL'].split(';')[0]):
            continue
        counts['ctil'] += 1
        if 'RUN_CACHE' not in d:
            refused.append((name, 'a script given -DCTIL and no -DRUN_CACHE (xspe_test_caches, or -DRUN_CACHE=OFF '
                                  'when it runs ctil without the cache on purpose)'))
            continue
        if d['RUN_CACHE'] == 'OFF':
            off.append(name)
            continue
        counts['cached'] += 1
        if 'CC' in d and 'CC_LAUNCHER' not in d:
            refused.append((name, 'a script given -DCC and the run cache, and no -DCC_LAUNCHER (xspe_test_caches)'))
        script = script_of(cmd)
        if script and reads_cache(script, scripts) is False:
            refused.append((name, f'{script} is given -DRUN_CACHE and reads neither RUN_CACHE nor ctil_cache_args '
                                  '(tests/caches.cmake)'))
    return refused, counts, off


def main(argv):
    if len(argv) == 3 and argv[1] == '--json':
        with open(argv[2], encoding='utf-8') as f:
            data = json.load(f)
    elif len(argv) == 5 and argv[1] == '--ctest' and argv[3] == '--build':
        p = subprocess.run([argv[2], '--test-dir', argv[4], '--show-only=json-v1'], capture_output=True, text=True)
        if p.returncode != 0:
            print(f'{argv[2]} --test-dir {argv[4]} --show-only=json-v1: exit {p.returncode}\n{p.stderr}')
            return 1
        data = json.loads(p.stdout)
    else:
        print(__doc__.strip().split('\n\n')[-2])
        return 2
    refused, counts, off = check(data.get('tests', []))
    for name, why in refused:
        print(f'{name}: {why}')
    if refused:
        print(f'{len(refused)} of the {counts["ctil"]} tests that run ctil refused')
        return 1
    print(f'{counts["ctil"]} tests run ctil: {counts["cached"]} with the run cache, {len(off)} without it on purpose '
          f'(-DRUN_CACHE=OFF: {" ".join(sorted(off)) or "none"})')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
