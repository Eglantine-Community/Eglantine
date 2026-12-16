#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""tools/ci/check-ctil-cache.py on small ctest listings (test ci_check_ctil_cache): a test that runs ctil with the
run cache passes, one with none is refused with its name and why, one that gives -DRUN_CACHE=OFF passes and is named,
a test that runs no ctil (or ctil --read) is not held to it. Prints OK, or each case that differs."""
import json
import os
import shutil
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True  # the source tree stays as it is
CHECK = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'check-ctil-cache.py')
TMP = tempfile.mkdtemp(prefix='ctilcache-')
CTIL = '/b/tools/ctil/ctil'
bad = []


def script(name, text):
    path = os.path.join(TMP, name)
    with open(path, 'w') as f:
        f.write(text)
    return path


READS = script('reads.cmake', 'include(caches.cmake)\nexecute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} x)\n')
DEAF = script('deaf.cmake', 'execute_process(COMMAND ${CTIL} --eval x)\n')


def case(name, tests, want_rc, want_text=()):
    path = os.path.join(TMP, 'tests.json')
    with open(path, 'w') as f:
        json.dump({'kind': 'ctestInfo', 'version': {'major': 1, 'minor': 0},
                   'tests': [{'name': n, 'command': c} for n, c in tests]}, f)
    p = subprocess.run([sys.executable, CHECK, '--json', path], capture_output=True, text=True)
    out = p.stdout + p.stderr
    if p.returncode != want_rc or any(w not in out for w in want_text):
        bad.append(f'{name}: exit {p.returncode} (want {want_rc}), output:\n{out}')


cached = ['-DRUN_CACHE=/c/ctil', '-DRUN_CACHE_MAX=8192', '-DCC_LAUNCHER=cmake;-E;env;ccache']
case('ctil --eval with the cache after the mode',
     [('a', [CTIL, '@a.rsp', '--eval', '--cache', '/c', '--cache-max', '8', 'x.lisp'])], 0, ['1 with the run cache'])
case('ctil --eval with none', [('a', [CTIL, '@a.rsp', '--eval', 'x.lisp'])], 1,
     ['a: ctil --eval with no --cache after the mode'])
case('ctil --emit: the cache after the file',
     [('a', [CTIL, '--emit', 'o.c', '--cache', '/c', 'x.lisp']), ('b', [CTIL, '--emit', '--cache', 'x.lisp'])], 1,
     ['b: ctil --emit with no --cache'])
case('ctil --read keeps nothing', [('r', [CTIL, '@r.rsp', '--read', 'x.lisp'])], 0, ['0 tests run ctil'])
case('a script with the caches', [('s', ['cmake', f'-DCTIL={CTIL}', *cached, '-DCC=clang', '-P', READS])], 0,
     ['1 tests run ctil: 1 with the run cache, 0 without'])
case('a script with none', [('s', ['cmake', f'-DCTIL={CTIL}', '-DCC=clang', '-P', READS])], 1,
     ['s: a script given -DCTIL and no -DRUN_CACHE'])
case('a script that compiles C and has no launcher',
     [('s', ['cmake', f'-DCTIL={CTIL}', '-DRUN_CACHE=/c', '-DRUN_CACHE_MAX=8', '-DCC=clang', '-P', READS])], 1,
     ['s: a script given -DCC and the run cache, and no -DCC_LAUNCHER'])
case('a script that never reads the cache', [('s', ['cmake', f'-DCTIL={CTIL}', *cached, '-P', DEAF])], 1,
     [f'{DEAF} is given -DRUN_CACHE and reads neither'])
case('-DRUN_CACHE=OFF: without it on purpose, named',
     [('off', ['cmake', f'-DCTIL={CTIL}', '-DRUN_CACHE=OFF', '-DCC=clang', '-P', DEAF])], 0,
     ['0 with the run cache, 1 without it on purpose (-DRUN_CACHE=OFF: off)'])
case('a test that runs no ctil', [('p', ['python3', 'x.py']), ('c', ['cmake', '-DCC=clang', '-P', DEAF]),
                                 ('g', ['cmake', '-DCTIL=/b/tests/lib_hidgame_c', '-DMODE=', '-P', DEAF])], 0,
     ['0 tests run ctil'])
p = subprocess.run([sys.executable, CHECK], capture_output=True, text=True)
if p.returncode != 2 or '--ctest CTEST --build BUILD' not in p.stdout:
    bad.append(f'no arguments: exit {p.returncode} (want 2, the usage), output:\n{p.stdout}{p.stderr}')

shutil.rmtree(TMP)
if bad:
    print('\n'.join(bad))
    sys.exit(1)
print('OK')
