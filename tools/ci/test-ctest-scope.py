#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""tools/ci/ctest-scope.py and cmake/ctestscope.cmake (test ci_ctest_scope): the command lines that name their tests
and the ones that do not, then a throwaway project with a test in its top folder and one in a folder below it, where
a ctest run that names no tests runs none of them; prints OK, or each case that differs.

  test-ctest-scope.py [CMAKE [CTEST]]   (default: cmake and ctest on PATH)"""
import os, shutil, subprocess, sys, tempfile

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.join(HERE, 'ctest-scope.py')
MODULE = os.path.join(os.path.dirname(os.path.dirname(HERE)), 'cmake', 'ctestscope.cmake').replace('\\', '/')
CMAKE = sys.argv[1] if len(sys.argv) > 1 else shutil.which('cmake')
CTEST = sys.argv[2] if len(sys.argv) > 2 else shutil.which('ctest')
bad = 0


def fail(text):
    global bad
    bad += 1
    print('FAIL ' + text)


def main():
    for args, want in ((['--test-dir', 'b'], 1), (['-j6', '-E', 'slow'], 1), (['-R', 'x'], 0), (['-Rx'], 0),
                       (['--tests-regex=x'], 0), (['-L', 'golden'], 0), (['-I', '1,3'], 0),
                       (['--tests-from-file', 'f'], 0), (['--rerun-failed'], 0)):
        r = subprocess.run([sys.executable, TOOL] + args, capture_output=True, text=True)
        if r.returncode != want:
            fail('ctest %s: exit %d, not %d' % (' '.join(args), r.returncode, want))
    if not CMAKE or not CTEST:
        print('test-ctest-scope: needs cmake and ctest (got %s, %s)' % (CMAKE, CTEST))
        return 1
    with tempfile.TemporaryDirectory(prefix='xspe-ctest-scope-') as top:
        src, build = os.path.join(top, 'src'), os.path.join(top, 'build')
        os.makedirs(os.path.join(src, 'sub'))
        with open(os.path.join(src, 'CMakeLists.txt'), 'w') as f:
            f.write('cmake_minimum_required(VERSION 3.28)\nproject(fake NONE)\nenable_testing()\n'
                    'add_test(NAME t_top COMMAND ${CMAKE_COMMAND} -E true)\nadd_subdirectory(sub)\n'
                    'include(%s)\nxspe_ctest_scope(${CMAKE_SOURCE_DIR})\n' % MODULE)
        with open(os.path.join(src, 'sub', 'CMakeLists.txt'), 'w') as f:
            f.write('add_test(NAME t_sub COMMAND ${CMAKE_COMMAND} -E true)\n')
        r = subprocess.run([CMAKE, '-S', src, '-B', build], capture_output=True, text=True)
        if r.returncode != 0:
            print('test-ctest-scope: configure failed: %s' % (r.stderr or r.stdout)[-400:])
            return 1

        def ctest(*args):
            r = subprocess.run([CTEST, '--test-dir', build] + list(args), capture_output=True, text=True)
            return r.returncode, r.stdout + r.stderr

        rc, out = ctest()
        if rc == 0 or 't_top' in out and 'Passed' in out.split('t_top', 1)[1].split('\n', 1)[0]:
            fail('a run with no selection: exit %d, and t_top ran\n%s' % (rc, out[-800:]))
        for t in ('t_top', 't_sub'):
            line = [l for l in out.splitlines() if (' %s ' % t) in l]
            if line and 'Passed' in line[0]:
                fail('a run with no selection ran %s: %s' % (t, line[0]))
        rc, out = ctest('-R', '^t_sub$')
        if rc != 0 or 'xspe_ctest_scope' not in out or 't_sub' not in out:
            fail('-R ^t_sub$: exit %d\n%s' % (rc, out[-800:]))
        rc, out = ctest('-R', '.')
        if rc != 0 or '3 tests' not in out and 'out of 3' not in out:
            fail('-R . (every test on purpose): exit %d\n%s' % (rc, out[-800:]))
    if bad == 0:
        print('test-ctest-scope: OK')
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
