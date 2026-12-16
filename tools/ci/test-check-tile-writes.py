#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""tools/ci/check-tile-writes.py on small trees (test ci_check_tile_writes): a host builder that reads through
TILE-WRITES passes, each call of GUEST-WRITES with :traps outside it is refused with its file, line and
definition (any package prefix, over lines, through FUNCALL), the allowed guest readers pass, a call in a
comment, string or quoted name is none, and an allowed entry no call uses is refused. Prints OK, or each case
that differs."""
import os
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True  # the source tree stays as it is
CHECK = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'check-tile-writes.py')
MSG = 'calls guest-writes :traps outside TILE-WRITES (host side: use TILE-WRITES)'
bad = []


def tree(files):
    d = tempfile.mkdtemp(prefix='tilewrites-')
    subprocess.run(['git', 'init', '-q', d], check=True)
    for path, text in files.items():
        os.makedirs(os.path.dirname(os.path.join(d, path)), exist_ok=True)
        with open(os.path.join(d, path), 'w') as f:
            f.write(text)
    subprocess.run(['git', '-C', d, 'add', '-A'], check=True)
    return d


def case(label, files, want_rc, want_text=(), not_text=()):
    p = subprocess.run([sys.executable, CHECK, tree(files)], capture_output=True, text=True)
    out = p.stdout + p.stderr
    if p.returncode != want_rc or any(w not in out for w in want_text) or any(w in out for w in not_text):
        bad.append(f'{label}: exit {p.returncode} (want {want_rc}), output:\n{out}')


HOST = '''(in-package :isel)
(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun tile-writes (insn assume)
    "GUEST-WRITES with :traps, then the guard"
    (multiple-value-bind (w traps) (guest-writes insn assume :traps t)
      (values (if (always-traps-p traps) nil w) traps))))
'''

case('a builder through TILE-WRITES',
     {'src/isel/host.lisp': HOST,
      'src/isel/foo.lisp': '(defun foo-insn-result (insn)\n  (tile-writes insn (guest-assumptions insn)))\n'}, 0)
case('a builder that calls guest-writes :traps',
     {'src/isel/host.lisp': HOST,
      'src/isel/foo.lisp': '(in-package :isel)\n(eval-when (:execute)\n  (defun foo-insn-result (insn)\n'
                           '    (multiple-value-bind (w traps) (guest-writes insn (guest-assumptions insn) :traps t)\n'
                           '      (values w traps))))\n'}, 1,
     [f'src/isel/foo.lisp:4: (foo-insn-result ...) {MSG}: (guest-writes insn (guest-assumptions insn) :traps t)'])
case(':traps on its own line, a package prefix',
     {'src/rec/bar.lisp': '(defun bar-tile (i)\n  (isel::guest-writes i nil\n     :static-pc t\n     :traps t))\n'},
     1, [f'src/rec/bar.lisp:2: (bar-tile ...) {MSG}'])
case('through FUNCALL, in a LAMBDA',
     {'src/isel/baz.lisp': "(defun baz-tiles ()\n  (mapcar (lambda (i) (funcall #'guest-writes i nil :traps t)) l))\n"},
     1, [f'src/isel/baz.lisp:2: (baz-tiles ...) {MSG}'])
case('no :traps is no call of it',
     {'src/isel/foo.lisp': '(defun foo-insn-result (insn)\n  (guest-writes insn (guest-assumptions insn)))\n'}, 0)
case('a comment, a string, a quoted name',
     {'src/isel/foo.lisp': '; (guest-writes insn a :traps t)\n#| (guest-writes insn a :traps t) |#\n'
                           '(defun foo (x)\n  "(guest-writes x nil :traps t)"\n'
                           "  (list '(guest-writes-like a :traps t) #\\( x))\n"}, 0)
case('a guest reader on the list',
     {'src/isel/guest-mips.lisp': '(defun mips-writes (insn &optional (assume (guest-assumptions insn)))\n'
                                  '  (guest-writes insn assume :traps t))\n'}, 0)
case('... but not another definition of its file',
     {'src/isel/guest-mips.lisp': '(defun mips-writes (insn assume)\n  (guest-writes insn assume :traps t))\n'
                                  '(defun mips-tile (insn)\n  (guest-writes insn nil :traps t))\n'}, 1,
     [f'src/isel/guest-mips.lisp:4: (mips-tile ...) {MSG}'], ['(mips-writes ...)'])
case('an allowed entry that no call uses',
     {'src/isel/guest-mips.lisp': '(defun mips-writes (insn assume)\n  (tile-writes insn assume))\n'}, 1,
     ['src/isel/guest-mips.lisp: (mips-writes ...) is allowed to call guest-writes :traps but does not'])
case('outside src/ is not read',
     {'tests/isel/foo.lisp': '(defun t1 (i) (guest-writes i nil :traps t))\n'}, 0)

print('\n'.join(bad) if bad else 'OK')
sys.exit(1 if bad else 0)
