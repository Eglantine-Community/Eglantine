#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""run-tests.py: build and run the tests a change or a name selects, and no others (docs/tests.md, "Running tests").

  run-tests.py --build DIR RANGE              the tests the commit range reaches (affected-tests.py)
  run-tests.py --build DIR -R REGEX           the tests whose name matches (ctest's -R)
  run-tests.py --build DIR -L LABEL           the tests with the label (ctest's -L)
  run-tests.py --build DIR NAME...            these tests

  -j N            jobs for the build and for ctest (default: the CPUs)
  --timeout S     each test's limit in seconds (default 1800)
  --accept        write the selected tests' goldens (-DXSPE_ACCEPT=ON), then configure back to OFF and run them
                  again as the check; the goldens that changed are listed
  --no-build      run without building first
  --dry-run       say what would be built and run, and stop
  --local-cache   allow a tree whose ctil run cache or plan-search cache is its own (docs/tests.md, "Running tests")
  --wrap CMD      run each build and ctest under CMD (a lock: --wrap "lock.sh build")

A selection is required: there is no form that runs the whole suite. Each step prints the command it runs. Only the
targets the selected tests read are built (affected-tests.py's map of what each test reads; the whole build when a
test reads a file it cannot place). Python 3, on Linux, the BSDs, macOS and Windows: it calls cmake, ctest, ninja
and git and no shell. Exit 0 when each selected test passed, 1 when one did not, 2 when refused."""
import argparse, importlib.util, json, os, re, shlex, subprocess, sys

sys.dont_write_bytecode = True  # the source tree stays as it is
HERE = os.path.dirname(os.path.abspath(__file__))


def load(name, file):
    spec = importlib.util.spec_from_file_location(name, os.path.join(HERE, file))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


at = load('affected_tests', 'affected-tests.py')


class Refused(Exception):
    pass


def say(text):
    print('run-tests: ' + text, flush=True)


def call(cmd, wrap=(), capture=False, check=True):
    """run CMD (a list) under WRAP; its output goes to this terminal unless CAPTURE"""
    full = list(wrap) + list(cmd)
    if not capture:
        say('$ ' + ' '.join(shlex.quote(c) for c in full))
    r = subprocess.run(full, capture_output=capture, text=True)
    if check and r.returncode != 0:
        raise Refused('%s exited %d%s' % (' '.join(full[:3]), r.returncode,
                                          (': ' + (r.stderr or r.stdout).strip()[-400:]) if capture else ''))
    return r


class Tree:
    def __init__(self, build):
        self.build = os.path.realpath(build)
        if not os.path.isfile(os.path.join(self.build, 'CMakeCache.txt')):
            raise Refused('%s is not a configured build tree: it has no CMakeCache.txt' % build)
        self.cache = at.cache_entries(self.build)
        self.src = os.path.realpath(self.value('CMAKE_HOME_DIRECTORY'))
        self.cmake = self.value('CMAKE_COMMAND', 'cmake')
        self.ctest = self.value('CMAKE_CTEST_COMMAND', 'ctest')
        self.generator = self.value('CMAKE_GENERATOR')

    def value(self, key, default=''):
        return self.cache.get(key, ('', default))[1] or default

    def own_caches(self):
        """the caches this tree keeps for itself, each with where it is: an empty setting is the tree's own folder
        (cmake/searchcache.cmake, cmake/ctilcache.cmake), and so is a path inside the tree"""
        own = []
        for key, folder in (('XSPE_CTIL_CACHE', 'ctil-cache'), ('XSPE_SEARCH_CACHE', 'search-cache')):
            v = self.value(key)
            if v.upper() == 'OFF':
                continue
            path = os.path.realpath(v) if v else os.path.join(self.build, folder)
            if path == self.build or path.startswith(self.build + os.sep):
                own.append('%s=%s' % (key, v or '(empty: %s)' % path))
        return own

    def listed(self, *select):
        """the names ctest lists for SELECT (-R REGEX or -L LABEL)"""
        out = call([self.ctest, '--test-dir', self.build, '--show-only=json-v1'] + list(select), capture=True).stdout
        return [t['name'] for t in json.loads(out).get('tests', [])]


def targets_for(tree, names):
    """the build targets the tests NAMES read, from affected-tests.py's map; 'all' for a test whose read it cannot
    place, and for a tree it cannot read (no Ninja)"""
    if 'Ninja' not in tree.generator:
        say('%s was generated for %s, not Ninja: the targets cannot be read, so the whole build is made'
            % (tree.build, tree.generator or 'no generator'))
        return ['all']
    reads = at.Reads(tree.build)
    reads.load()
    outs = set()
    for n in names:
        if n not in reads.tests:
            raise Refused('%s has no test %s' % (tree.build, n))
        outs |= reads.tests[n]['built_outs']
    return reads.resolve_targets(outs) if outs else []


def from_range(tree, rng, a):
    """the tests RNG reaches and the targets they need, as affected-tests.py prints them"""
    cmd = [sys.executable, os.path.join(HERE, 'affected-tests.py'), '--build', tree.build, '--targets', rng]
    r = call(cmd, capture=True, check=False)
    if r.returncode != 0:
        raise Refused('affected-tests.py refused the range: %s' % (r.stderr or r.stdout).strip()[-600:])
    names, targets = [], []
    for line in r.stdout.splitlines():
        m = re.match(r"ctest --test-dir .* -R '\^\((.*)\)\$'$", line)
        if m:
            names = [n.replace('\\', '') for n in m.group(1).split('|')]
        if line.startswith('targets: '):
            targets = [] if line == 'targets: none' else line[len('targets: '):].split()
    return names, targets


def run(tree, names, a, wrap):
    """ctest on NAMES, named one by one; the names that did not pass"""
    failed_log = os.path.join(tree.build, 'Testing', 'Temporary', 'LastTestsFailed.log')
    if os.path.exists(failed_log):
        os.remove(failed_log)
    call([tree.ctest, '--test-dir', tree.build, '-R', at.ctest_regex(names), '-j', str(a.jobs),
          '--timeout', str(a.timeout), '--output-on-failure'], wrap, check=False)
    if not os.path.exists(failed_log):
        return []
    return [line.split(':', 1)[1].strip() for line in open(failed_log, encoding='utf-8', errors='replace')
            if ':' in line]


def configure(tree, accept, wrap):
    call([tree.cmake, '-S', tree.src, '-B', tree.build, '-DXSPE_ACCEPT=' + ('ON' if accept else 'OFF')], wrap)


def changed(tree):
    """the source tree's files changed or new, as git sees them (an accept run writes goldens there)"""
    r = call(['git', '-C', tree.src, 'status', '--porcelain', '--untracked-files=all'], capture=True, check=False)
    return {line[3:] for line in r.stdout.splitlines() if line.strip()}


def main(argv):
    ap = argparse.ArgumentParser(prog='run-tests.py', description=__doc__.split('\n\n')[0])
    ap.add_argument('--build', required=True, help='a configured build tree')
    ap.add_argument('-R', dest='regex', help='the tests whose name matches (ctest -R)')
    ap.add_argument('-L', dest='label', help='the tests with this label (ctest -L)')
    ap.add_argument('-j', dest='jobs', type=int, default=os.cpu_count() or 1)
    ap.add_argument('--timeout', type=int, default=1800)
    ap.add_argument('--accept', action='store_true')
    ap.add_argument('--no-build', action='store_true')
    ap.add_argument('--dry-run', action='store_true')
    ap.add_argument('--local-cache', action='store_true')
    ap.add_argument('--wrap', default='', help='a command each build and ctest runs under')
    ap.add_argument('what', nargs='*', help='a commit range (A..B, A...B or B), or test names')
    a = ap.parse_args(argv)
    wrap = shlex.split(a.wrap)
    try:
        tree = Tree(a.build)
        own = tree.own_caches()
        if own and not a.local_cache:
            raise Refused('%s keeps its own %s: configure it with the shared caches (-C cmake/dev-cache.cmake), or '
                          'give --local-cache' % (tree.build, ', '.join(own)))
        given = [x for x in (a.regex, a.label) if x] + ([a.what] if a.what else [])
        if len(given) != 1:
            raise Refused('give one selection: a commit range, -R REGEX, -L LABEL or test names (got %d). '
                          'There is no form that runs every test' % len(given))
        targets = None
        if a.regex:
            names = tree.listed('-R', a.regex)
        elif a.label:
            names = tree.listed('-L', a.label)
        elif len(a.what) == 1 and ('..' in a.what[0] or not tree.listed('-R', at.ctest_regex(a.what))):
            names, targets = from_range(tree, a.what[0], a)
            if not names:
                say('no test reaches %s' % a.what[0])
                return 0
        else:
            names = sorted(set(a.what))
            missing = sorted(set(names) - set(tree.listed('-R', at.ctest_regex(names))))
            if missing:
                raise Refused('%s has no test %s' % (tree.build, ', '.join(missing)))
        if not names:
            raise Refused('the selection names no test of %s' % tree.build)
        if targets is None and not a.no_build:
            targets = targets_for(tree, names)
        say('%d test(s): %s' % (len(names), ' '.join(names[:40]) + (' ...' if len(names) > 40 else '')))
        say('targets: %s' % (' '.join(targets) if targets else 'none'))
        if a.dry_run:
            return 0
        if targets and not a.no_build:
            call([tree.cmake, '--build', tree.build, '--parallel', str(a.jobs), '--target'] + targets, wrap)
        if a.accept:
            before = changed(tree)
            configure(tree, True, wrap)
            try:
                run(tree, names, a, wrap)
            finally:
                configure(tree, False, wrap)
            say('goldens changed: %s' % (' '.join(sorted(changed(tree) - before)) or 'none'))
        failed = run(tree, names, a, wrap)
        if failed:
            say('%d of %d did not pass: %s' % (len(failed), len(names), ' '.join(failed)))
            return 1
        say('%d of %d passed' % (len(names), len(names)))
        return 0
    except Refused as e:
        print('run-tests: refused: %s' % e, file=sys.stderr)
        return 2


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
