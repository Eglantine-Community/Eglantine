#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""tools/ci/check-getenv.py on small trees and hook calls (test ci_check_getenv): the platform's names pass, each
other read of an environment variable in each language is refused with its line, the ratchet file allows what it
lists and no more, and the hook refuses an edit that adds a read. Prints OK, or each case that differs."""
import json
import os
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True  # the source tree stays as it is
CHECK = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'check-getenv.py')
bad = []


def tree(files, left=None):
    d = tempfile.mkdtemp(prefix='getenv-')
    subprocess.run(['git', 'init', '-q', d], check=True)
    for path, text in files.items():
        os.makedirs(os.path.dirname(os.path.join(d, path)) or d, exist_ok=True)
        with open(os.path.join(d, path), 'w') as f:
            f.write(text)
    if left is not None:
        os.makedirs(os.path.join(d, 'tools/ci'), exist_ok=True)
        with open(os.path.join(d, 'tools/ci/getenv-left.txt'), 'w') as f:
            f.write(left)
    subprocess.run(['git', '-C', d, 'add', '-A'], check=True)
    return d


def run(args, stdin=None, env=None):
    p = subprocess.run([sys.executable, CHECK] + args, capture_output=True, text=True, input=stdin, env=env)
    return p.returncode, p.stdout + p.stderr


def case(name, files, want_rc, want_text=(), left=None):
    rc, out = run([tree(files, left)])
    if rc != want_rc or any(w not in out for w in want_text):
        bad.append(f'{name}: exit {rc} (want {want_rc}), output:\n{out}')


case('the platform\'s names', {'a.c': 'char *h = getenv("HOME"); char *x = getenv("XDG_CONFIG_HOME");\n',
                               'b.cmake': 'set(d "$ENV{HOME}/.cache")\n'}, 0)
case('a setting of our own in C', {'a.c': 'int f(void)\n{\n\treturn getenv("KIT_FOO") != 0;\n}\n'}, 1,
     ['a.c:3: getenv reads KIT_FOO'])
case('a name that is not a literal', {'a.c': 'const char *g(const char *n) { return getenv(n); }\n'}, 1,
     ['a name that is not a literal'])
case('a comment is no read', {'a.c': '/* getenv("KIT_FOO") */\n// getenv("KIT_BAR")\n'}, 0)
case('a resolute\'s CTIL_ENV', {'r.c': 'const char *v = getenv(CTIL_ENV("FS_ROOT"));\n'}, 1, ['CTIL_ENV reads KIT_FS_ROOT'])
case('Lisp', {'a.lisp': '(defun f () (%getenv "XSPE_X"))\n; (%getenv "IN_A_COMMENT")\n'}, 1,
     ['a.lisp:1: %getenv reads XSPE_X'])
case('CMake', {'CMakeLists.txt': 'set(X "$ENV{XSPE_X}")\n# $ENV{IN_A_COMMENT}\n'}, 1, ['CMakeLists.txt:1: $ENV reads XSPE_X'])
case('Python', {'t.py': 'import os\nx = os.environ.get("XSPE_X")\ny = os.environ["HOME"]\n'}, 1, ['t.py:2: os.environ reads XSPE_X'])
case('a getenv implemented, not called', {'src/os/win32/dll/ucrtbase.lisp': '(%getenv name)\n'}, 0)
case('the ratchet allows what it lists', {'a.c': 'getenv("KIT_A"); getenv("KIT_B");\n'}, 0, left='a.c 2\n')
case('... and no more', {'a.c': 'getenv("KIT_A"); getenv("KIT_B"); getenv("KIT_C");\n'}, 1,
     ['a.c: 3 reads, tools/ci/getenv-left.txt allows 2'], left='a.c 2\n')
case('... and a count that fell is written down', {'a.c': 'getenv("KIT_A");\n'}, 1, ['--update'], left='a.c 2\n')

# --update lowers a count, never raises one
d = tree({'a.c': 'getenv("KIT_A");\n'}, left='a.c 2\n')
rc, out = run(['--update', d])
if rc != 0 or open(os.path.join(d, 'tools/ci/getenv-left.txt')).read().splitlines()[-1] != 'a.c 1':
    bad.append(f'--update lowers: exit {rc}\n{out}')
d = tree({'a.c': 'getenv("KIT_A"); getenv("KIT_B");\n'}, left='a.c 1\n')
rc, out = run(['--update', d])
if rc != 1 or 'lowers counts only' not in out:
    bad.append(f'--update refuses a rise: exit {rc}\n{out}')

# the hook: an edit that adds a read is refused (exit 2); one that removes or keeps them is not
proj = tempfile.mkdtemp(prefix='getenv-hook-')
env = dict(os.environ, CLAUDE_PROJECT_DIR=proj)
for name, call, want in [
    ('a Write that reads', {'tool_name': 'Write', 'tool_input': {'file_path': proj + '/a.c',
                                                                 'content': 'x = getenv("KIT_X");\n'}}, 2),
    ('a Write of HOME', {'tool_name': 'Write', 'tool_input': {'file_path': proj + '/a.c',
                                                              'content': 'x = getenv("HOME");\n'}}, 0),
    ('an Edit that removes one', {'tool_name': 'Edit', 'tool_input': {
        'file_path': proj + '/a.c', 'old_string': 'x = getenv("KIT_X");', 'new_string': 'x = opt.x;'}}, 0),
    ('an Edit that adds one', {'tool_name': 'Edit', 'tool_input': {
        'file_path': proj + '/a.lisp', 'old_string': '(f)', 'new_string': '(%getenv "KIT_X")'}}, 2),
    ('outside the project', {'tool_name': 'Write', 'tool_input': {'file_path': '/elsewhere/a.c',
                                                                  'content': 'getenv("KIT_X");'}}, 0),
]:
    rc, out = run(['--hook'], stdin=json.dumps(call), env=env)
    if rc != want:
        bad.append(f'hook, {name}: exit {rc} (want {want})\n{out}')

print('\n'.join(bad) if bad else 'OK')
sys.exit(1 if bad else 0)
