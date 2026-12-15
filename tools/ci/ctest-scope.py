#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""ctest-scope.py: the setup of fixture xspe_ctest_scope, which every test requires (cmake/ctestscope.cmake): a ctest
run that names no tests stops before any test runs (docs/tests.md, "Running tests").

It reads the command line of the process that started it. When that process is ctest and its command line has no
-R, -L, -I, --tests-from-file or --rerun-failed (or their long forms), it says so and exits 1, and ctest runs none of
the tests that require the fixture. To run every test on purpose, name them all: ctest -R .
A parent that is not ctest, or a command line it cannot read, is said and not checked (exit 0).

  ctest-scope.py            the check, on the parent process
  ctest-scope.py ARG...     the check on ARG... as a ctest command line (its test)"""
import os, shlex, subprocess, sys

SELECT = ('-R', '--tests-regex', '-L', '--label-regex', '-I', '--tests-information', '--tests-from-file',
          '--rerun-failed')


def selects(argv):
    """does the ctest command line ARGV name the tests it runs"""
    for a in argv[1:]:
        if a in SELECT or a.split('=', 1)[0] in SELECT:
            return True
        if len(a) > 2 and a[:2] in ('-R', '-L', '-I'):  # -R^name$: the value in the same word
            return True
    return False


def command_line(pid):
    """the command line of process PID as a list of words, and how it was read"""
    proc = '/proc/%d/cmdline' % pid
    if os.path.exists(proc):
        with open(proc, 'rb') as f:
            return [w.decode('utf-8', 'replace') for w in f.read().split(b'\0') if w], proc
    if os.name == 'nt':
        query = '(Get-CimInstance Win32_Process -Filter "ProcessId=%d").CommandLine' % pid
        r = subprocess.run(['powershell', '-NoProfile', '-Command', query], capture_output=True, text=True)
        return shlex.split(r.stdout.strip(), posix=False), 'powershell Get-CimInstance'
    r = subprocess.run(['ps', '-ww', '-o', 'command=', '-p', str(pid)], capture_output=True, text=True)
    text = r.stdout.strip()
    try:
        return shlex.split(text), 'ps'
    except ValueError:
        return text.split(), 'ps'


def check(argv):
    """0 when ARGV (ctest's command line) names its tests, else 1, with why"""
    if selects(argv):
        print('ctest-scope: ctest names its tests (%s)' % ' '.join(argv[1:]))
        return 0
    print('ctest-scope: ctest was started with no selection (%s): name the tests with -R, -L, -I or '
          '--tests-from-file, or run tools/ci/run-tests.py (docs/tests.md, "Running tests"). To run every test on '
          'purpose: ctest -R .' % (' '.join(argv) or 'ctest'), file=sys.stderr)
    return 1


def main(args):
    if args:
        return check(['ctest'] + args)
    pid = os.getppid()
    try:
        argv, how = command_line(pid)
    except (OSError, ValueError) as e:
        print('ctest-scope: the command line of process %d cannot be read (%s): not checked' % (pid, e))
        return 0
    if not argv:
        print('ctest-scope: the command line of process %d is empty (read with %s): not checked' % (pid, how))
        return 0
    name = os.path.basename(argv[0].strip('"')).lower()
    if not name.startswith('ctest'):
        print('ctest-scope: started by %s, not ctest: not checked' % argv[0])
        return 0
    return check(argv)


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
