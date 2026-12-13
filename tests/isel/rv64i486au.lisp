;;;; rv64i486au.lisp - every RV64 instruction on IA-32 (the i486) through autopair.lisp, with no pair file.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A second guest wider than its host (vr4300i486au.lisp is the first): its 64-bit registers held as two
;;;; 32-bit halves by the generic front (frontwide.lisp), each plan sampled and proved; the coverage.
(in-package :isel)
(progn
  (multiple-value-bind (plans refusals) (guest-plans 'isa.rv64::rv64 (isel-host :i386))
    (print-auto-pair "rv64 -> i386 (i486)" 'isa.rv64::rv64 plans refusals)
    (format t "with a plan:~{ ~(~A~)~}~%" (mapcar #'first plans))))
