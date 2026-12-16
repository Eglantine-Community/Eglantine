#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""check-tile-writes.py - each host tile builder reads its instruction through TILE-WRITES (src/isel/host.lisp).

TILE-WRITES is GUEST-WRITES with :traps and the always-trap guard (ALWAYS-TRAPS-P): a host form one of whose
trap conditions always holds writes nothing there, so no builder makes a tile of it. A builder that calls
GUEST-WRITES with :traps itself has no guard. New host layers (one file each under src/isel/) are added fast,
so this check reads every Lisp file of src/ as forms and refuses each call of GUEST-WRITES with :traps outside
TILE-WRITES:

  (guest-writes ... :traps ...)               any package prefix (isel::guest-writes)
  (funcall #'guest-writes ... :traps ...)     and APPLY, with #'guest-writes or 'guest-writes

A call is allowed when the definition it is in (the innermost DEFUN, DEFMACRO, DEFMETHOD) is in ALLOWED with
its file: TILE-WRITES itself, and the readers of a GUEST instruction, which keep its trap conditions apart and
need no guard (a guest form that always traps is a raise to translate, not a tile to refuse). An entry that no
call uses (in a file the tree has) is refused too, so the list stays the list of the calls there are.

  check-tile-writes.py [ROOT]   check the tree (git ls-files src/); exit 1 with each call refused
"""

import os
import subprocess
import sys

# (file, definition) -> why that call of GUEST-WRITES :traps reads no host instruction for a tile
ALLOWED = {
    ('src/isel/host.lisp', 'tile-writes'): 'the guard itself: GUEST-WRITES :traps, then ALWAYS-TRAPS-P',
    ('src/isel/pair.lisp', 'insn-pair-guards'): 'the guards of a guest instruction of a pair',
    ('src/isel/pair.lisp', 'insn-pair-tilings'): 'the results of a guest instruction of a pair (INSN-RESULTS '
                                                 'with the guest reader)',
    ('src/isel/pair.lisp', 'prove-insn-pair'): 'the guest side of a pair proof: what the guest instruction writes',
    ('src/isel/split.lisp', 'prove-wide-pair'): 'the guest side of a wide (limb) pair proof',
    ('src/isel/fnprove.lisp', 'fn-insn-writes'): 'a guest instruction of a guest function FN-STEP runs (its '
                                                    'traps split off, the exception place read as 0)',
    ('src/isel/guest-mips.lisp', 'mips-writes'): 'the MIPS guest reader (a MIPS host tile reads through '
                                                 'MIPS-BUILD-TILE, which uses TILE-WRITES)',
    ('src/rec/devirt.lisp', 'dv-writes'): 'the recompiler folds a guest instruction (devirtualization)',
}

DEFINERS = ('defun', 'defmacro', 'defmethod', 'defgeneric')
MESSAGE = 'calls guest-writes :traps outside TILE-WRITES (host side: use TILE-WRITES)'


class Sym(str):
    """a symbol as read: its name in lower case, the package prefix kept"""


class Form(list):
    """a list as read, with the line it starts on"""
    line = 0


DELIMS = set('()";\'`, \t\r\n')


def read_forms(text):
    """the top-level forms of TEXT, a Lisp file: lists (Form), symbols (Sym), strings (str). Reader macros
    become lists: 'x (quote x), #'x (function x), `x and ,x their forms; #+/#- feature expressions are kept as
    forms; comments (; and #| |#) and character literals (#\\x) are skipped or read as atoms"""
    pos = 0
    line = 1
    n = len(text)

    def skip():
        nonlocal pos, line
        while pos < n:
            c = text[pos]
            if c == '\n':
                line += 1
                pos += 1
            elif c in ' \t\r\f':
                pos += 1
            elif c == ';':
                while pos < n and text[pos] != '\n':
                    pos += 1
            elif text.startswith('#|', pos):
                depth = 1
                pos += 2
                while pos < n and depth:
                    if text.startswith('|#', pos):
                        depth -= 1
                        pos += 2
                    elif text.startswith('#|', pos):
                        depth += 1
                        pos += 2
                    else:
                        if text[pos] == '\n':
                            line += 1
                        pos += 1
            else:
                return

    def atom():
        nonlocal pos, line
        start = pos
        while pos < n and text[pos] not in DELIMS:
            if text[pos] == '|':
                pos += 1
                while pos < n and text[pos] != '|':
                    if text[pos] == '\n':
                        line += 1
                    pos += 1
            elif text[pos] == '\\':
                pos += 1
            pos += 1
        return Sym(text[start:pos].lower())

    def wrap(head, start_line):
        f = Form([Sym(head), read()])
        f.line = start_line
        return f

    def read():
        nonlocal pos, line
        skip()
        if pos >= n:
            raise EOFError
        c = text[pos]
        start_line = line
        if c == '(':
            pos += 1
            f = Form()
            f.line = start_line
            while True:
                skip()
                if pos >= n:
                    raise EOFError
                if text[pos] == ')':
                    pos += 1
                    return f
                f.append(read())
        if c == ')':
            pos += 1
            return read()  # a stray close: skip it
        if c == '"':
            pos += 1
            out = []
            while pos < n and text[pos] != '"':
                if text[pos] == '\\':
                    pos += 1
                if pos < n:
                    if text[pos] == '\n':
                        line += 1
                    out.append(text[pos])
                pos += 1
            pos += 1
            return ''.join(out)
        if c == "'":
            pos += 1
            return wrap('quote', start_line)
        if c == '`':
            pos += 1
            return wrap('quasiquote', start_line)
        if c == ',':
            pos += 1
            if pos < n and text[pos] == '@':
                pos += 1
            return wrap('unquote', start_line)
        if c == '#' and pos + 1 < n:
            d = text[pos + 1]
            if d == "'":
                pos += 2
                return wrap('function', start_line)
            if d == '\\':
                pos += 3  # #\x, then the rest of a name (#\Space)
                while pos < n and text[pos] not in DELIMS:
                    pos += 1
                return Sym('#\\char')
            if d == '(':
                pos += 1
                return read()
            if d in '+-':
                pos += 2
                return wrap('#' + d, start_line)
            if d == '.':
                pos += 2
                return wrap('#.', start_line)
        return atom()

    forms = []
    while True:
        try:
            forms.append(read())
        except EOFError:
            return forms


def name(x):
    """the name of the symbol X without its package prefix, or None"""
    return x.rsplit(':', 1)[-1] if isinstance(x, Sym) else None


def is_guest_writes(x):
    """is X guest-writes, #'guest-writes or 'guest-writes?"""
    if name(x) == 'guest-writes':
        return True
    return (isinstance(x, Form) and len(x) == 2 and name(x[0]) in ('function', 'quote')
            and name(x[1]) == 'guest-writes')


def calls(form, where='<top level>'):
    """[(line, definition, call)] of each call of GUEST-WRITES with :traps in FORM; DEFINITION the innermost
    DEFUN, DEFMACRO, DEFMETHOD around it"""
    found = []
    if not isinstance(form, Form) or not form:
        return found
    head = name(form[0])
    if head in DEFINERS and len(form) > 1 and isinstance(form[1], (Sym, Form)):
        n1 = form[1]
        if isinstance(n1, Form):  # (defun (setf x) ...)
            n1 = Sym('(' + ' '.join(str(s) for s in n1 if isinstance(s, str)) + ')')
        where = name(n1) if isinstance(n1, Sym) and not str(n1).startswith('(') else str(n1)
    args = None
    if head == 'guest-writes':
        args = form[1:]
    elif head in ('funcall', 'apply') and len(form) > 1 and is_guest_writes(form[1]):
        args = form[2:]
    if args is not None and any(isinstance(a, Sym) and a == ':traps' for a in args):
        found.append((form.line, where, form))
    for x in form:
        found.extend(calls(x, where))
    return found


def show(x, limit=100):
    """X printed as Lisp, cut at LIMIT characters"""
    def p(y):
        if isinstance(y, Form):
            if len(y) == 2 and name(y[0]) == 'quote':
                return "'" + p(y[1])
            if len(y) == 2 and name(y[0]) == 'function':
                return "#'" + p(y[1])
            return '(' + ' '.join(p(z) for z in y) + ')'
        if isinstance(y, Sym):
            return str(y)
        return '"' + y + '"'
    s = p(x)
    return s if len(s) <= limit else s[:limit - 4] + ' ...)'


def lisp_files(root):
    """the Lisp files of src/ under ROOT that git knows, relative to ROOT"""
    try:
        out = subprocess.run(['git', '-C', root, 'ls-files', '-z', '--', 'src'], capture_output=True, check=True,
                             text=True).stdout
        files = [f for f in out.split('\0') if f.endswith('.lisp')]
    except (subprocess.CalledProcessError, FileNotFoundError):
        files = []
        for d, _, names in os.walk(os.path.join(root, 'src')):
            files.extend(os.path.relpath(os.path.join(d, f), root) for f in names if f.endswith('.lisp'))
    return sorted(f.replace(os.sep, '/') for f in files)


def check(root):
    """[message] of each call refused and each entry of ALLOWED that no call uses"""
    bad = []
    used = set()
    files = lisp_files(root)
    for path in files:
        try:
            with open(os.path.join(root, path), encoding='utf-8', errors='replace') as f:
                text = f.read()
        except OSError:
            continue
        if 'guest-writes' not in text.lower():
            continue
        for form in read_forms(text):
            for line, where, call in calls(form):
                if (path, where) in ALLOWED:
                    used.add((path, where))
                    continue
                bad.append(f'{path}:{line}: ({where} ...) {MESSAGE}: {show(call)}')
    for key in sorted(k for k in set(ALLOWED) - used if k[0] in files):
        bad.append(f'{key[0]}: ({key[1]} ...) is allowed to call guest-writes :traps but does not: '
                   f'take it off ALLOWED in tools/ci/check-tile-writes.py')
    return bad


def main(argv):
    root = argv[1] if len(argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
    bad = check(os.path.abspath(root))
    if bad:
        print('\n'.join(bad))
        return 1
    print('OK')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
