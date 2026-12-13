;;;; r3ka64au.lisp - every R3000A instruction on the A64 table, with no pair file: which have a proved plan, and why not.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A second pair of GUEST-PLANS (src/isel/autopair.lisp), after A64 on x86-64: the R3000A (a PS1
;;;; build's, its loads and stores through a machine's bus) as a guest of the generic front on the A64
;;;; host's isel table. No file of the pair declares anything: each instruction searched alone with a
;;;; time limit, its variants checked on samples and proved by SAT, the proved ones kept. The plans
;;;; only: no recompiler of the R3000A runs on A64 yet (src/rec/mips.lisp writes x86). No cost is printed.

(in-package :isel)

(progn
  (multiple-value-bind (plans refusals) (guest-plans 'isa.mips::r3000a (isel-host :a64))
    (print-auto-pair "r3000a -> a64" 'isa.mips::r3000a plans refusals)
    (format t "with a plan:~{ ~(~A~)~}~%" (mapcar #'first plans))))
