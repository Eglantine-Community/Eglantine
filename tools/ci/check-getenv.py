#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""check-getenv.py - xspe's own code reads no environment variable (CLAUDE.md, "No getenv").

A setting is an option on a command line: ctil's (--workers, --set NAME=VALUE, docs/ctil.md "Usage"), the
binary's (define-options, docs/run.md) or a CMake cache variable (-D). An environment variable is state that no
command line shows, so a run cannot be repeated from what it says. This check finds each read of one:

  C, C++, Objective-C  getenv, secure_getenv, _wgetenv, getenv_s, _dupenv_s, GetEnvironmentVariable(A|W),
                       CTIL_ENV("NAME") (a resolute's KIT_NAME)
  Lisp                 %getenv, ext:getenv, si:getenv, sb-ext:posix-getenv
  CMake                $ENV{NAME}, DEFINED ENV{NAME}
  Python               os.environ[...], os.environ.get(...), os.getenv(...)
  PowerShell           $env:NAME

A read is allowed when its name is one of the platform's (ALLOWED: where the user's files are, the display the
session has, the search path) or one a host program owns and that xspe reads to talk to it (the Vulkan loader's
VK_DRIVER_FILES). Every other read is refused, and so is a read whose name is not a literal.

Files that implement a getenv instead of calling one are not read (NOT_READS: the guest's C runtime of the Win32
HLE, which reads the guest's environment block; xcc's libc and its tests; the vendored CPM).

What is left to remove (tools/ci/getenv-left.txt, "PATH COUNT" a line) is a ratchet: a file may have as many
reads as its line says, a file with no line none. A count that falls must fall in the file too (--update).

  check-getenv.py [ROOT]          check the tree (git ls-files); exit 1 with each read refused
  check-getenv.py --update [ROOT] write getenv-left.txt from the tree as it is (after a removal)
  check-getenv.py --hook          a PreToolUse hook: refuse an Edit or Write whose new text reads one
"""

import json
import os
import re
import subprocess
import sys

ALLOWED = re.compile(
    r'^(HOME|USERPROFILE|HOMEDRIVE|HOMEPATH|APPDATA|LOCALAPPDATA|PROGRAMDATA|PROGRAMFILES|SYSTEMROOT|WINDIR|'
    r'TMPDIR|TEMP|TMP|PATH|PATHEXT|SHELL|USER|USERNAME|LOGNAME|LANG|LC_[A-Z]+|TERM|'
    r'XDG_[A-Z_]+|DISPLAY|WAYLAND_DISPLAY|WAYLAND_SOCKET|'
    r'VK_DRIVER_FILES|VK_ICD_FILENAMES|VK_LAYER_PATH|VK_ADD_LAYER_PATH|VULKAN_SDK|'
    r'SDL_ORIENTATIONS|'
    r'CCACHE_DIR|CPM_SOURCE_CACHE|CPM_DONT_UPDATE_MODULE_PATH|CMAKE_BUILD_PARALLEL_LEVEL|'
    r'CLAUDE_PROJECT_DIR)$'
)

NOT_READS = re.compile(
    r'^(src/os/win32/dll/|tools/xcc/libc/|tests/xcc/|tests/win32/w9xtest\.c$|cmake/cpmutil/|'
    r'src/os/orbis/gen/nids\.lisp$|tools/ci/check-getenv\.py$|tools/ci/test-check-getenv\.py$)'
)

LEFT = 'tools/ci/getenv-left.txt'

C_EXT = ('.c', '.h', '.cc', '.cpp', '.m', '.mm')

C_READ = re.compile(
    r'\b(secure_getenv|getenv|_wgetenv|getenv_s|_dupenv_s|_wdupenv_s|GetEnvironmentVariable[AW]?)\s*\(([^;]*)'
)
C_ENV = re.compile(r'\bCTIL_ENV\s*\(\s*"(\w+)"')
LISP_READ = re.compile(r'\((%getenv|ext:getenv|si:getenv|sb-ext:posix-getenv)\s+([^)\s]*)')
CMAKE_READ = re.compile(r'\$ENV\{(\w*)\}|DEFINED\s+ENV\{(\w*)\}')
PY_READ = re.compile(r'\bos\.(?:environ\s*\[|environ\.get\s*\(|getenv\s*\()\s*([^,\])]*)')
PS_READ = re.compile(r'\$env:(\w+)', re.I)


def literal(arg):
    """the name a read's argument spells, or None when it is not a literal"""
    m = re.match(r'\s*(?:L)?["\']([^"\']*)["\']', arg)
    return m.group(1) if m else None


def strip_c_comments(text):
    """TEXT with C comments and string-free lines kept line for line (so line numbers stay)"""
    out = re.sub(r'/\*.*?\*/', lambda m: '\n' * m.group(0).count('\n'), text, flags=re.S)
    return re.sub(r'//[^\n]*', '', out)


def reads(path, text):
    """[(line, name or None, how)] of each environment read in TEXT, the file at PATH"""
    found = []

    def add(pos, name, how):
        found.append((text.count('\n', 0, pos) + 1, name, how))

    if path.endswith(C_EXT):
        body = strip_c_comments(text)
        for m in C_READ.finditer(body):
            arg = m.group(2)
            if m.group(1) in ('getenv_s', '_dupenv_s', '_wdupenv_s'):
                arg = arg.split(',', 3)[-1] if arg.count(',') >= 2 else arg
            elif m.group(1).startswith('GetEnvironmentVariable'):
                arg = arg.split(',', 1)[0]
            add(m.start(), literal(arg), m.group(1))
        for m in C_ENV.finditer(body):
            add(m.start(), 'KIT_' + m.group(1), 'CTIL_ENV')
    elif path.endswith('.lisp'):
        code = re.sub(r';[^\n]*', '', text)
        for m in LISP_READ.finditer(code):
            add(m.start(), literal(m.group(2)), m.group(1))
    elif path.endswith('.cmake') or os.path.basename(path) == 'CMakeLists.txt':
        code = re.sub(r'(?m)^\s*#[^\n]*', '', text)
        for m in CMAKE_READ.finditer(code):
            add(m.start(), m.group(1) or m.group(2) or None, '$ENV')
    elif path.endswith('.py'):
        for m in PY_READ.finditer(text):
            add(m.start(), literal(m.group(1)), 'os.environ')
    elif path.endswith('.ps1'):
        for m in PS_READ.finditer(text):
            add(m.start(), m.group(1).upper(), '$env:')
    return found


def refused(path, text):
    if NOT_READS.match(path):
        return []
    return [(line, name, how) for line, name, how in reads(path, text) if not (name and ALLOWED.match(name))]


def tracked(root):
    out = subprocess.run(['git', '-C', root, 'ls-files', '-z'], capture_output=True, check=True).stdout
    return [p for p in out.decode().split('\0') if p]


def scan(root):
    """{path: [(line, name, how)]} of the reads refused in the tree"""
    result = {}
    for path in tracked(root):
        if not (path.endswith(C_EXT + ('.lisp', '.cmake', '.py', '.ps1')) or os.path.basename(path) == 'CMakeLists.txt'):
            continue
        try:
            with open(os.path.join(root, path), encoding='utf-8', errors='replace') as f:
                text = f.read()
        except OSError:
            continue
        r = refused(path, text)
        if r:
            result[path] = r
    return result


def read_left(root):
    left = {}
    p = os.path.join(root, LEFT)
    if os.path.exists(p):
        for line in open(p, encoding='utf-8'):
            line = line.split('#', 1)[0].strip()
            if line:
                path, n = line.rsplit(None, 1)
                left[path] = int(n)
    return left


def write_left(root, found):
    with open(os.path.join(root, LEFT), 'w', encoding='utf-8') as f:
        f.write('# The environment reads left to remove (tools/ci/check-getenv.py): PATH COUNT a line.\n'
                '# A count may only fall. Remove the reads, then run tools/ci/check-getenv.py --update.\n')
        for path in sorted(found):
            f.write(f'{path} {len(found[path])}\n')


def describe(path, line, name, how):
    what = f'{name}' if name else 'a name that is not a literal'
    return f'{path}:{line}: {how} reads {what}: give it as an option (CLAUDE.md, "No getenv")'


def check(root):
    found, left, bad = scan(root), read_left(root), []
    for path in sorted(set(found) | set(left)):
        n, allowed = len(found.get(path, [])), left.get(path, 0)
        if n > allowed:
            bad += [describe(path, *r) for r in found[path]]
            if allowed:
                bad.append(f'{path}: {n} reads, {LEFT} allows {allowed}')
        elif n < allowed:
            bad.append(f'{path}: {n} reads, {LEFT} says {allowed}: run tools/ci/check-getenv.py --update')
    for b in bad:
        print(b)
    print(f'check-getenv: {sum(len(v) for v in found.values())} reads left in {len(found)} files'
          f'{"" if not bad else ", " + str(len(bad)) + " problems"}')
    return 1 if bad else 0


def hook():
    """refuse an Edit, MultiEdit or Write whose new text reads an environment variable"""
    call = json.load(sys.stdin)
    params = call.get('tool_input', {})
    path = params.get('file_path') or ''
    project = os.environ.get('CLAUDE_PROJECT_DIR', os.getcwd()).rstrip('/') + '/'
    if not path.startswith(project):
        return 0
    rel = path[len(project):]
    tool = call.get('tool_name', '')
    if tool == 'Write':
        new = [params.get('content', '')]
    elif tool == 'Edit':
        new = [params.get('new_string', '')]
    elif tool == 'MultiEdit':
        new = [e.get('new_string', '') for e in params.get('edits', [])]
    else:
        return 0
    old = params.get('old_string', '') if tool == 'Edit' else ''
    before = len(refused(rel, old))
    after = [r for text in new for r in refused(rel, text)]
    if len(after) > before:
        for r in after:
            print(describe(rel, *r), file=sys.stderr)
        print('xspe reads no environment variable except the platform\'s (HOME, XDG_*, ...): make it an option '
              '(ctil --set, define-options, a CMake -D). tools/ci/check-getenv.py', file=sys.stderr)
        return 2
    return 0


def main(argv):
    if argv[1:2] == ['--hook']:
        return hook()
    update = argv[1:2] == ['--update']
    args = argv[2:] if update else argv[1:]
    root = args[0] if args else subprocess.run(['git', 'rev-parse', '--show-toplevel'], capture_output=True,
                                               text=True, check=True).stdout.strip()
    if update:
        found, left = scan(root), read_left(root)
        rise = [p for p in found if len(found[p]) > left.get(p, 0)]
        if left and rise:
            for p in rise:
                for r in found[p]:
                    print(describe(p, *r))
            print(f'check-getenv: --update lowers counts only; {len(rise)} files read more than {LEFT} allows')
            return 1
        write_left(root, found)
        return check(root)
    return check(root)


if __name__ == '__main__':
    sys.exit(main(sys.argv))
