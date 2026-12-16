#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""run-tests.py: build and run the tests a change or a name selects, and no others (docs/tests.md, "Running tests").

  run-tests.py --build DIR RANGE              the tests the commit range reaches (affected-tests.py)
  run-tests.py --build DIR -R REGEX           the tests whose name matches (ctest's -R)
  run-tests.py --build DIR -L LABEL           the tests with the label (ctest's -L)
  run-tests.py --build DIR NAME...            these tests

  -j N            jobs for the build and for ctest. Without it, CMake's own variables: CMAKE_BUILD_PARALLEL_LEVEL
                  set, no --parallel goes to the build; CTEST_PARALLEL_LEVEL set, no -j goes to ctest, and its value
                  is the budget of the RUN_SERIAL split; each unset, the CPUs
  --timeout S     each test's limit in seconds (default 1800)
  --accept        write the selected tests' goldens (-DXSPE_ACCEPT=ON), then configure back to OFF and run them
                  again as the check; the goldens that changed are listed, and each selected test whose command does
                  not pass the golden args (-DACCEPT=ON, tests/CMakeLists.txt's xspe_golden_args) is named
  --no-build      run without building first
  --dry-run       say what would be built and run, and stop
  --local-cache   allow a tree whose ctil run cache or plan-search cache is its own (docs/tests.md, "Running tests")
  --wrap CMD      run each build and ctest under CMD

A selection is required: there is no form that runs the whole suite. Each step prints the command it runs. Only the
targets the selected tests read are built (affected-tests.py's map of what each test reads; the whole build when a
test reads a file it cannot place). Python 3, on Linux, the BSDs, macOS and Windows: it calls cmake, ctest, ninja
and git and no shell. Exit 0 when each selected test passed, 1 when one did not, 2 when refused."""
import argparse, concurrent.futures, importlib.util, json, os, re, shlex, signal, subprocess, sys
import xml.etree.ElementTree as ET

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
    """ctest on NAMES, named one by one; the names that did not pass. The tests with RUN_SERIAL (ctest runs each
    alone, every other CPU idle: the GPU's) each get a ctest of their own, up to -j of them side by side, beside
    the ctest of the others: they share the GPU as correctness tests do. Each ctest writes its own JUnit file, so
    no run reads another's results"""
    listed = json.loads(call([tree.ctest, '--test-dir', tree.build, '--show-only=json-v1', '-R',
                              at.ctest_regex(names)], capture=True).stdout).get('tests', [])
    serial = sorted(t['name'] for t in listed if t['name'] in names and any(
        p['name'] == 'RUN_SERIAL' and p['value'] for p in t.get('properties', [])))
    plain = [n for n in names if n not in serial]
    out = os.path.join(tree.build, 'Testing', 'run-tests')
    os.makedirs(out, exist_ok=True)

    # one budget of -j: with both kinds, half the jobs go to the RUN_SERIAL tests' ctests, the rest to the others' -j
    side = min(len(serial), max(1, a.jobs // 2) if plain else a.jobs)
    plain_jobs = max(1, a.jobs - side) if serial else a.jobs

    def one(group, tag):
        junit = os.path.join(out, tag + '.xml')
        if os.path.exists(junit):
            os.remove(junit)
        # a RUN_SERIAL test's ctest skips the fixture setups, which ran once before (-FS)
        jobs = ['-j', str(a.jobs if tag == 'setup' else plain_jobs if tag == 'plain' else 1)] if a.ctest_jobs else []
        r = call([tree.ctest, '--test-dir', tree.build, '-R', at.ctest_regex(group)] + jobs +
                 ['--timeout', str(a.timeout), '--output-on-failure', '--output-junit', junit] +
                 (['-FS', '.*'] if tag.startswith('serial-') else []), wrap, check=False)
        if not os.path.exists(junit):
            return list(group) if r.returncode else []
        bad = []
        for case in ET.parse(junit).getroot().iter('testcase'):
            if case.get('name') in group and (case.find('failure') is not None or case.get('status') == 'fail'
                                              or case.find('error') is not None):
                bad.append(case.get('name'))
        return bad if (bad or r.returncode == 0) else [n for n in group]

    failed = []
    if serial:
        say('%d test(s) with RUN_SERIAL, each in a ctest of its own (up to %d at once, the others at %s): %s'
            % (len(serial), side, ('-j %d' % plain_jobs) if a.ctest_jobs else 'CTEST_PARALLEL_LEVEL', ' '.join(serial)))
        # the setups of the fixtures they require run once, first: a ctest of its own per test would run each
        # setup again in every one of them (a 17-minute setup 15 times, gidoneon)
        every = json.loads(call([tree.ctest, '--test-dir', tree.build, '--show-only=json-v1'],
                                capture=True).stdout).get('tests', [])
        props = {t['name']: {p['name']: p['value'] for p in t.get('properties', [])} for t in every}
        wanted = set()
        for n in serial:
            wanted |= set(props.get(n, {}).get('FIXTURES_REQUIRED') or []) - set(at.GATE_FIXTURES)
        setups = sorted(n for n, p in props.items() if wanted & set(p.get('FIXTURES_SETUP') or []))
        if setups:
            say('the setups of their fixtures, once: %s' % ' '.join(setups))
            failed += one(setups, 'setup')
            plain = [n for n in plain if n not in setups]
    with concurrent.futures.ThreadPoolExecutor(max_workers=1 + side) as pool:
        jobs = ([pool.submit(one, plain, 'plain')] if plain else []) + \
               [pool.submit(one, [n], 'serial-' + n) for n in serial]
        for j in jobs:
            failed += j.result()
    return sorted(set(failed))


def jobs_given(a):
    """a.jobs, the budget of jobs, and a.build_jobs and a.ctest_jobs, whether -j goes to cmake --build and to ctest.
    -j N goes to both. Without it, CMake's own variables: CMAKE_BUILD_PARALLEL_LEVEL set (not empty), cmake --build
    reads it and gets no --parallel; CTEST_PARALLEL_LEVEL set, ctest reads it and gets no -j, and its value is the
    budget of the RUN_SERIAL split; each unset, the CPUs, passed. A CTEST_PARALLEL_LEVEL that is not a whole number
    from 1 is refused, named"""
    if a.jobs is not None:
        if a.jobs < 1:
            raise Refused('-j %d is not a number of jobs from 1' % a.jobs)
        a.build_jobs = a.ctest_jobs = True
        return '-j %d' % a.jobs
    cpus = os.cpu_count() or 1
    build = os.environ.get('CMAKE_BUILD_PARALLEL_LEVEL', '')
    ctest = os.environ.get('CTEST_PARALLEL_LEVEL', '')
    if ctest and not re.fullmatch(r'[1-9][0-9]*', ctest):
        raise Refused('CTEST_PARALLEL_LEVEL=%r is not a whole number of jobs from 1: unset it, or give -j N' % ctest)
    a.build_jobs, a.ctest_jobs = not build, not ctest
    a.jobs = int(ctest) if ctest else cpus
    return 'the build %s, ctest %s' % ('CMAKE_BUILD_PARALLEL_LEVEL=%s' % build if build else '-j %d (the CPUs)' % cpus,
                                       'CTEST_PARALLEL_LEVEL=%s' % ctest if ctest else '-j %d (the CPUs)' % cpus)


def no_accept(tree, names):
    """the tests of NAMES whose command, in the tree configured with XSPE_ACCEPT=ON, passes no -DACCEPT=ON (the
    golden args, tests/CMakeLists.txt's xspe_golden_args): --accept cannot write their goldens"""
    listed = json.loads(call([tree.ctest, '--test-dir', tree.build, '--show-only=json-v1', '-R',
                              at.ctest_regex(names)], capture=True).stdout).get('tests', [])
    cmds = {t['name']: t.get('command') or [] for t in listed}
    return sorted(n for n in names if not any(c.upper() == '-DACCEPT=ON' for c in cmds.get(n, [])))


def configure(tree, accept, wrap):
    call([tree.cmake, '-S', tree.src, '-B', tree.build, '-DXSPE_ACCEPT=' + ('ON' if accept else 'OFF')], wrap)


def changed(tree):
    """the source tree's files changed or new, as git sees them (an accept run writes goldens there)"""
    r = call(['git', '-C', tree.src, 'status', '--porcelain', '--untracked-files=all'], capture=True, check=False)
    return {line[3:] for line in r.stdout.splitlines() if line.strip()}


def stop(signum, frame):
    """SIGTERM as an interrupt, so that --accept configures the tree back to XSPE_ACCEPT=OFF"""
    raise KeyboardInterrupt


def main(argv):
    signal.signal(signal.SIGTERM, stop)
    ap = argparse.ArgumentParser(prog='run-tests.py', description=__doc__.split('\n\n')[0])
    ap.add_argument('--build', required=True, help='a configured build tree')
    ap.add_argument('-R', dest='regex', help='the tests whose name matches (ctest -R)')
    ap.add_argument('-L', dest='label', help='the tests with this label (ctest -L)')
    ap.add_argument('-j', dest='jobs', type=int, default=None)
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
        say('jobs: %s' % jobs_given(a))
        if a.dry_run:
            return 0
        if targets and not a.no_build:
            call([tree.cmake, '--build', tree.build] + (['--parallel', str(a.jobs)] if a.build_jobs else []) +
                 ['--target'] + targets, wrap)
        if a.accept:
            before = changed(tree)
            configure(tree, True, wrap)
            try:
                blind = no_accept(tree, names)
                run(tree, names, a, wrap)
            finally:
                configure(tree, False, wrap)
            say('goldens changed: %s' % (' '.join(sorted(changed(tree) - before)) or 'none'))
            for n in blind:
                say("--accept cannot write %s's golden: its test does not pass the golden args (see tests/golden.cmake)"
                    % n)
        failed = run(tree, names, a, wrap)
        if failed:
            say('%d of %d did not pass: %s' % (len(failed), len(names), ' '.join(failed)))
            return 1
        say('%d of %d passed' % (len(names), len(names)))
        return 0
    except Refused as e:
        print('run-tests: refused: %s' % e, file=sys.stderr)
        return 2
    except KeyboardInterrupt:
        print('run-tests: stopped', file=sys.stderr)
        return 130


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
