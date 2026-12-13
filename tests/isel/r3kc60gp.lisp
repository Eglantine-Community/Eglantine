;;;; r3kc60gp.lisp - the R3000A on the CDC 6600 instruction by instruction (GUEST-PLANS): a write at the host's register width.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; GUEST-PLANS (src/isel/autopair.lisp) covers an instruction's writes together through COVER-STRATEGY
;;;; (search.lisp), which wraps a register's value to 64 bits. The 6600's tiles wrap theirs to 60 (the X
;;;; registers of DEFREGS), so a value that SIMP cannot show to fit (here a GPR read with no width of its
;;;; own: *GUEST-VALUE-WIDTHS* nil, the generic front's default) found no tile. GUEST-SEARCH now gives the
;;;; strategy the host's register width (INSN-HOST's :gpr-width), and a write that the 64-bit wrap leaves
;;;; uncovered is covered at that width. Each variant is checked on samples and proved by SAT; each
;;;; refused instruction is named with its reason.

(in-package :isel)

(let ((*guest-value-widths* nil) (*print-pretty* nil))
  (multiple-value-bind (plans refusals) (guest-plans 'isa.mips::r3000a (c60-host 'isa.cdc60::cdc6600))
    (print-auto-pair "r3000a -> cdc6600, instruction by instruction" 'isa.mips::r3000a plans refusals)
    (dolist (p plans)
      (dolist (v (cdr p))
        (format t "  ~(~A~) ~S~%" (car p) v)))))
