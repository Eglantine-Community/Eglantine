#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""cache-verify.py: run a few of the runs ctil's run cache keeps again, with nothing taken from a cache, and hold
what each gives to what the cache keeps (ctil --cache-verify, tools/btil/src/runcache.c; docs/tests.md, "The run
cache's check"). A run of the cache whose output differs from a run without it is a false green: an input it
reads is not in its key.

  cache-verify.py --ctil CTIL --cache DIR [--runs N] [--budget S] [--max-run S] [--tries N]

Each run of a key's list (DIR/<key>.inputs) ends with how it was started ("cmd" lines: its time, the plan searches
it took from their cache, its folder, its arguments). The candidates are the runs of CTIL (the same file as the
run's own ctil first, then the lists written last), none that took a plan search from its cache (it would search
again), none past --max-run seconds. Each is started again in its folder with CTIL and --cache-verify, --emit's
file in a folder of this script's, --workers at most 2. ctil says whether it verified the run (exit 0), found it
different (1: the kept result and this run's bytes named), or had nothing to verify (3: the run was kept by
another ctil, or a file it read is gone or changed). Up to N runs verified, within S seconds.

Exit 0 when no run differed (each verified run and each skipped is listed, with why), 1 when one did, 2 when
refused."""
import argparse, os, re, subprocess, sys, tempfile, time

sys.dont_write_bytecode = True  # the source tree stays as it is


def say(text):
    print('cache-verify: ' + text, flush=True)


def runs_of(path):
    """the runs of the key's list PATH that say how they were started: [(result, us, searches, cwd, args)]"""
    try:
        with open(path, encoding='utf-8', errors='surrogateescape') as f:
            text = f.read()
    except OSError:
        return []
    got = []
    if not text.startswith('ctil runs 1\n'):
        return got
    name, cmd = None, {}
    for line in text.splitlines()[1:]:
        if line.startswith('run ') and name is None:
            name, cmd = line[4:], {'arg': []}
        elif line == 'end':
            if name and 'cwd' in cmd and cmd['arg'] and 'us' in cmd:
                got.append((name, int(cmd['us']), int(cmd.get('search', '0')), cmd['cwd'], cmd['arg']))
            name = None
        elif name and line.startswith('cmd\t'):
            _, what, value = line.split('\t', 2)
            if what == 'arg':
                cmd['arg'].append(value)
            else:
                cmd[what] = value
    return got


def command(args, ctil, cache, out_dir):
    """ARGS (a kept run's command) as a run that verifies it: CTIL, --cache CACHE and --cache-verify, --emit's file
    in OUT_DIR, --workers at most 2; None when it has no mode with --cache"""
    a = [ctil] + list(args[1:])
    for i, x in enumerate(a):
        if x == '--workers' and i + 1 < len(a) and a[i + 1].isdigit():
            a[i + 1] = str(min(2, int(a[i + 1])))
    for i, x in enumerate(a):
        if x == '--emit' and i + 1 < len(a):
            a[i + 1] = os.path.join(out_dir, 'emitted.c')
    for i, x in enumerate(a):
        if x == '--cache' and i + 1 < len(a):
            a[i + 1] = cache
            return a[:i + 2] + ['--cache-verify'] + a[i + 2:]
    return None


def main(argv):
    ap = argparse.ArgumentParser(prog='cache-verify.py', description=__doc__.split('\n\n')[0])
    ap.add_argument('--ctil', required=True, help='the ctil that runs them again')
    ap.add_argument('--cache', required=True, help="ctil's run cache (--cache DIR)")
    ap.add_argument('--runs', type=int, default=3, help='the runs to verify (default 3)')
    ap.add_argument('--budget', type=float, default=30.0, help='the seconds it may take (default 30)')
    ap.add_argument('--max-run', type=float, default=5.0, help="a candidate's most seconds when kept (default 5)")
    ap.add_argument('--tries', type=int, default=60, help='the most candidates started (default 60)')
    a = ap.parse_args(argv)
    ctil = os.path.realpath(a.ctil)
    if not os.path.isfile(ctil) or not os.path.isdir(a.cache):
        print('cache-verify: refused: --ctil %s is no file or --cache %s is no folder' % (a.ctil, a.cache),
              file=sys.stderr)
        return 2
    lists = []
    for n in os.listdir(a.cache):
        if n.endswith('.inputs') and len(n) == 64 + len('.inputs'):
            p = os.path.join(a.cache, n)
            try:
                lists.append((os.path.getmtime(p), p))
            except OSError:
                pass  # removed by another run's limit since
    lists.sort(reverse=True)
    cands, seen, commands, why_not = [], set(), set(), {'took a plan search from its cache': 0, 'ran past --max-run': 0,
                                       'its folder is gone': 0,
                                       'the command of another candidate (another ctil kept it)': 0}
    for _, p in lists:
        for name, us, searches, cwd, args in runs_of(p):
            if name in seen:
                continue
            seen.add(name)
            if searches:
                why_not['took a plan search from its cache'] += 1
            elif us > a.max_run * 1e6:
                why_not['ran past --max-run'] += 1
            elif not os.path.isdir(cwd):
                why_not['its folder is gone'] += 1
            elif (cwd, tuple(args[1:])) in commands:
                why_not['the command of another candidate (another ctil kept it)'] += 1
            else:
                own = os.path.realpath(os.path.join(cwd, args[0])) == ctil
                commands.add((cwd, tuple(args[1:])))
                cands.append((0 if own else 1, us, name, cwd, args))
    cands.sort(key=lambda c: c[0])  # this ctil's own runs first, each kind in the lists' order, newest first
    say('%d run(s) say how they were started in %s; %d candidate(s); not candidates: %s'
        % (len(seen), a.cache, len(cands), ', '.join('%d %s' % (n, w) for w, n in why_not.items()) or 'none'))
    start = time.monotonic()
    verified, skipped, bad, tried = [], 0, [], 0
    with tempfile.TemporaryDirectory(prefix='xspe-cache-verify-') as out_dir:
        for _, us, name, cwd, args in cands:
            left = a.budget - (time.monotonic() - start)
            if len(verified) >= a.runs or tried >= a.tries or left <= 0:
                break
            cmd = command(args, ctil, a.cache, out_dir)
            if not cmd:
                skipped += 1
                continue
            tried += 1
            t0 = time.monotonic()
            try:
                r = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, errors='replace',
                                   stdin=subprocess.DEVNULL, timeout=max(left, 1.0))
            except subprocess.TimeoutExpired:
                say('stopped %s past the budget (%.0f s): not verified' % (name[:12], a.budget))
                break
            took = time.monotonic() - t0
            short = ' '.join(os.path.basename(x) if os.sep in x else x for x in args[1:])[:160]
            m = re.search(r'--cache-verify: this run gave the bytes the run cache keeps: .*?([0-9a-f]{64})\.run',
                          r.stderr)
            if r.returncode == 0 and m:
                # the result ctil held the run to: this ctil's own of the command, which another ctil's list named
                got = m.group(1)
                if got in verified:
                    say('%s again (%s): verified already' % (got[:12], name[:12]))
                    continue
                verified.append(got)
                say('verified %s (%.2f s, kept in %.2f s)%s: %s' % (got[:12], took, us / 1e6,
                    '' if got == name else ', started as %s was' % name[:12], short))
            elif r.returncode == 3:
                skipped += 1
            else:
                bad.append(name)
                lines = [l for l in r.stderr.splitlines() if 'ctil' in l][-3:] or r.stderr.splitlines()[-3:]
                say('DIFFERS %s (exit %d, %.2f s): %s\n  cwd %s\n  %s\n  %s' % (
                    name[:12], r.returncode, took, short, cwd, ' '.join(cmd), '\n  '.join(lines)))
    say('%d verified, %d differ, %d with nothing to verify (another ctil, or an input gone), %.1f s'
        % (len(verified), len(bad), skipped, time.monotonic() - start))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
