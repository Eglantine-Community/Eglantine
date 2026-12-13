;;;; vr4300i486au.lisp - every VR4300 instruction on IA-32 (the i486) through autopair.lisp, with no pair file.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The coverage of the auto pair: each instruction searched, sampled and proved (GUEST-PLANS), its
;;;; 64-bit registers held as two 32-bit halves by the generic front (split.lisp), the refusals by reason.
(in-package :isel)
;; A STAND-IN for the build's address facts (frontmem.lisp), until the N64 machine declares them (its
;; RDRAM, src/sys/n64): in kernel mode (Status, its guard), KSEG0 and KSEG1 are unmapped, the low 512 MiB of physical
;; addresses [VR4300, 5.2.4]; and a jump's 64-bit target is its 32-bit pc slot where it is a sign-extended
;; 32-bit address (vrdefs.lisp, VR4300-PC-TARGET). Elsewhere each call is the interpreter's
(define-guest-address-map isa.mips::vr4300 isa.mips:vr4300-translate :address 1 :size 3
  :ranges ((#xFFFFFFFF80000000 #xFFFFFFFFBFFFFFFF (logand va #x1FFFFFFF)))
  :when (let ((status (aref (isa.mips::mips-cop0 cpu) 12)))
          (or (/= (logand status 6) 0) (= (logand status #x18) 0))))
(define-guest-address-map isa.mips::vr4300 isa.mips::vr4300-pc-target :address 1
  :ranges ((0 #x7FFFFFFF (wrap 32 va)) (#xFFFFFFFF80000000 #xFFFFFFFFFFFFFFFF (wrap 32 va))))
(progn
  (multiple-value-bind (plans refusals) (guest-plans 'isa.mips::vr4300 (isel-host :i386))
    (print-auto-pair "vr4300 -> i386 (i486)" 'isa.mips::vr4300 plans refusals)
    (format t "with a plan:~{ ~(~A~)~}~%" (mapcar #'first plans))))
