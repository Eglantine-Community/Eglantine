;;;; cbcx86.lisp - the C bitcode -> x86-64: the auto pair, every instruction searched, sampled and proved (autopair.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The pair the maintainer chose on #214 for the bitcode tools/xcc lowers C
;;;; to (src/isa/cbc): cbc as a guest of the recompiler. Its plans are the
;;;; auto pair's: no list, each variant checked on samples and proved by SAT,
;;;; what has no plan runs in the interpreter, called from its block, with
;;;; its reason. The floating instructions carry the bitcode's NaN rule
;;;; (src/isa/cbc/float.lisp), which the plans must give: x86's own, so a
;;;; plan needs no fix-up for it. A division by zero is a trap condition the
;;;; plans test (guest-cbc.lisp, *TRAP-GUESTS*).
;;;;
;;;; hcall is the call effect its DEFCALL declares (cbc-hcall, src/isa/cbc/sys.lisp): the JIT calls the
;;;; same function the interpreter calls, which answers -ENOSYS with no host function (src/sys/cbc refuses
;;;; an image with a host table before it runs); an ahead-of-time object writes the host call itself
;;;; (src/rec/aot.lisp, REC-AOT-OWN-P, before any plan).

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(cbc-x86-tilings prove-cbc-x86 print-cbc-x86 print-cbc-x86-proofs))

  (defun cbc-x86-tilings ()
    "the recompiler's plans: the auto pair's (CBCX86-PLANS, below)"
    (cbcx86-plans))

  (defun prove-cbc-x86 (&optional (tilings (cbc-x86-tilings)))
    (prove-guest-tilings 'isa.cbc::cbc (isel-host :x86) tilings))

  (defun print-cbc-x86 (&optional (samples 0))
    (print-guest-tilings 'isa.cbc::cbc (isel-host :x86) (cbc-x86-tilings) :samples samples))

  (defun print-cbc-x86-proofs ()
    (print-guest-proofs "cbc -> x86-64" 'isa.cbc::cbc (isel-host :x86) (cbc-x86-tilings))))

;; the recompiler's plans with no list; a kit searches them ahead (cmake/pairplans.cmake)
(define-auto-pair "cbcx86" :guest isa.cbc::cbc :host :x86 :var *cbcx86-auto*)
