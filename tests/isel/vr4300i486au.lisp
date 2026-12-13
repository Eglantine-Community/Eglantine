;;;; vr4300i486au.lisp - every VR4300 instruction on IA-32 (the i486) through autopair.lisp, with no pair file.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The coverage of the auto pair: each instruction searched, sampled and proved (GUEST-PLANS), its
;;;; 64-bit registers held as two 32-bit halves by the generic front (split.lisp), the refusals by reason.
(in-package :isel)
(progn
  (multiple-value-bind (plans refusals) (guest-plans 'isa.mips::vr4300 (isel-host :i386))
    (print-auto-pair "vr4300 -> i386 (i486)" 'isa.mips::vr4300 plans refusals)
    (format t "with a plan:~{ ~(~A~)~}~%" (mapcar #'first plans))))
