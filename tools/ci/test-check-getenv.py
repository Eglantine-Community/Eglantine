#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""tools/ci/check-getenv.py on small trees and hook calls (test ci_check_getenv): the platform's names pass, each
other read of an environment variable in each language is refused with its line, a read whose name is not spelt
(a variable, a wrapper's parameter) is refused whatever the ratchet file allows, the ratchet file allows what it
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


case('the platform\'s names', {'a.c': 'char *h = getenv("HOME"); char *x = getenv("XDG_CONFIG_HOME");\n'
                               'char *a = getenv("XAUTHORITY"), *s = getenv("SSH_TTY"), *v = getenv("SDL_VIDEODRIVER");\n',
                               'b.cmake': 'set(d "$ENV{HOME}/.cache")\n'}, 0)
case('a setting of our own in C', {'a.c': 'int f(void)\n{\n\treturn getenv("KIT_FOO") != 0;\n}\n'}, 1,
     ['a.c:3: getenv reads KIT_FOO'])
case('a comment is no read', {'a.c': '/* getenv("KIT_FOO") */\n// getenv("KIT_BAR")\n'}, 0)
case('a string literal is no read', {'a.c': 'const char *p = "char *getenv(const char *name); getenv(\\"X\\")";\n'}, 0)
case('a declaration is no read', {'a.h': 'char *getenv(const char *name);\nconst char *dos_getenv(const char *n);\n'}, 0)
case('a resolute\'s CTIL_ENV', {'r.c': 'const char *v = getenv(CTIL_ENV("FS_ROOT"));\n'}, 1, ['r.c:1: getenv reads KIT_FS_ROOT'])
case('... counted once', {'r.c': 'const char *v = getenv(CTIL_ENV("FS_ROOT"));\n'}, 0, left='r.c 1\n')
case('CTIL_ENV_PREFIX "NAME" read as CTIL_ENV("NAME") is', {'r.c': 'x(getenv(CTIL_ENV_PREFIX "FLASH"));\n'}, 1,
     ['r.c:1: getenv reads KIT_FLASH'])
case('CTIL_ENV_PREFIX "NAME" in a message is no read',
     {'r.c': 'void f(void)\n{\n\tfprintf(stderr, CTIL_ENV_PREFIX "FLASH=%s\\n", v);\n}\n'}, 0)
case('two reads in one statement', {'a.c': 'int f(void) { return getenv("KIT_A") || getenv("KIT_B"); }\n'}, 1,
     ['a.c: 2 reads, tools/ci/getenv-left.txt allows 1'], left='a.c 1\n')
case('dos_getenv is a read', {'d.c': 'const char *v = dos_getenv(CTIL_ENV("JOY"));\n'}, 1, ['d.c:1: dos_getenv reads KIT_JOY'])
case('GetEnvironmentVariableA names its variable first', {'w.c': 'GetEnvironmentVariableA("KIT_X", b, sizeof b);\n'}, 1,
     ['w.c:1: GetEnvironmentVariableA reads KIT_X'])
case('getenv_s names its variable last', {'w.c': 'getenv_s(&n, b, sizeof b, "KIT_X");\n'}, 1, ['w.c:1: getenv_s reads KIT_X'])

# a read whose name is not spelt: refused whatever the ratchet allows
case('a variable', {'a.c': 'int f(void)\n{\n\tconst char *n = "KIT_X";\n\treturn getenv(n) != 0;\n}\n'}, 1,
     ['a.c:4: getenv reads a name it does not spell: its argument, n, is no literal'], left='a.c 5\n')
case('a wrapper: a function that hands its parameter to getenv',
     {'a.c': 'static const char *nonempty(const char *var)\n{\n\tconst char *v = getenv(var);\n'
             '\treturn v && *v ? v : 0;\n}\nconst char *r(void) { return nonempty(CTIL_ENV("FS_ROOT")); }\n'}, 1,
     ['a.c:3: getenv reads a name it does not spell: the function nonempty hands its parameter var to it'],
     left='a.c 5\n')
case('... CTIL_N(NAME) the wrapper\'s name',
     {'u.c': 'const char *CTIL_N(setting_val)(const char *name)\n{\n\treturn getenv(name);\n}\n'}, 1,
     ['u.c:3: getenv reads a name it does not spell: the function setting_val hands its parameter name to it'],
     left='u.c 5\n')
case('a name built at run time',
     {'u.c': 'uint8_t CTIL_N(host_setting_given)(const char *name)\n{\n\tchar var[256];\n'
             '\tsnprintf(var, sizeof var, CTIL_ENV("%s"), name);\n\treturn getenv(var) != 0;\n}\n'}, 1,
     ['u.c:5: getenv reads a name it does not spell: its argument, var, is no literal'], left='u.c 5\n')
case('a name the preprocessor chooses',
     {'k.c': 'const char *d = getenv(CTIL_ENV(\n#if KMS\n"DRM_DEV"\n#else\n"FB_DEV"\n#endif\n));\n'}, 1,
     ['k.c:1: getenv reads a name it does not spell'], left='k.c 5\n')
case('Python: a wrapper', {'t.py': 'import os\ndef env(k):\n    return os.environ.get(k, "")\n'}, 1,
     ['t.py:3: os.environ reads a name it does not spell: the function env hands its parameter k to it'],
     left='t.py 5\n')
case('Python: a loop over names', {'t.py': 'import os\nfor k in ("A", "B"):\n    v = os.environ.get(k)\n'}, 1,
     ['t.py:3: os.environ reads a name it does not spell: its argument, k, is no literal'], left='t.py 5\n')
case('Lisp: a wrapper', {'a.lisp': '(defun env (name) (%getenv name))\n'}, 1,
     ['a.lisp:1: %getenv reads a name it does not spell: the function env hands its parameter name to it'],
     left='a.lisp 5\n')
case('a getenv a program runs implemented, not called',
     {'tools/ctil/resolute/unix/unix.c': 'int64_t CTIL_N(host_cbc_sys)(uint32_t k, uint64_t a0)\n{\n'
                                         '\tchar p0[256];\n\treturn getenv(p0) != 0;\n}\n'}, 0)
case('... in that function alone',
     {'tools/ctil/resolute/unix/unix.c': 'int other(const char *p0)\n{\n\treturn getenv(p0) != 0;\n}\n'}, 1,
     ['the function other hands its parameter p0 to it'])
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
    ('an Edit that hides a name', {'tool_name': 'Edit', 'tool_input': {
        'file_path': proj + '/a.c', 'old_string': 'v = getenv(CTIL_ENV("FS_ROOT"));',
        'new_string': 'v = getenv(var);'}}, 2),
    ('outside the project', {'tool_name': 'Write', 'tool_input': {'file_path': '/elsewhere/a.c',
                                                                  'content': 'getenv("KIT_X");'}}, 0),
]:
    rc, out = run(['--hook'], stdin=json.dumps(call), env=env)
    if rc != want:
        bad.append(f'hook, {name}: exit {rc} (want {want})\n{out}')

print('\n'.join(bad) if bad else 'OK')
sys.exit(1 if bad else 0)
