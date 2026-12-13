;;;; a64x86.lisp - A64 -> x86-64: wide-space / lazy-NZCV client of the generic front, every instruction (autopair.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(*a64-seeds* a64-x86-search a64-x86-tilings a64-x86-names verify-a64-x86 prove-a64-variant
            prove-a64-x86 print-a64-x86 print-a64-x86-proofs dump-a64-x86-tilings))

  ;; FPCR's modes (src/isa/a64/state.lisp): RMode (bits 23-22), FZ (24), DN (25), AHP (26) and FZ16 (19),
  ;; each planned at 0 (round to nearest even, no flush, NaNs propagated, IEEE half precision), the
  ;; value of FPCR at reset and in every program seen. An instruction that reads FPCR only through these
  ;; fields is planned with them folded (front.lisp's seeds): its variant's guard is FPCR's bits, which the
  ;; recompiled code tests, the interpreter running it in another mode (src/rec/gen.lisp, SEEDED-EMIT)
  (defparameter *a64-seeds* '((fpcr 22 2 0) (fpcr 24 1 0) (fpcr 25 1 0) (fpcr 26 1 0) (fpcr 19 1 0)))
  (pushnew (cons 'isa.a64::a64 *a64-seeds*) *guest-seeds* :key #'car)

  (defvar *a64-x86-tilings* nil
    "precomputed A64 -> x86-64 plans when generated at build time")

  (defun a64-x86-names ()
    "every A64 instruction: the recompiler searches them all (A64X86-PLANS, autopair.lisp)"
    (mapcar #'insn-name (sort (copy-list (isa-insn-list 'isa.a64::a64)) #'< :key #'insn-index)))

  (defun a64-x86-search (&optional names (strategy :cover) &key drop-flags)
    "A64 -> x86-64 variants via the generic DEFINSN front (GUEST-SEARCH)"
    (guest-search 'isa.a64::a64 (isel-host :x86)
                  :names names :strategy strategy :drop-flags drop-flags :seeds *a64-seeds*))

  (defun a64-x86-tilings ()
    "the recompiler's plans: every A64 instruction searched, sampled and proved, each alone
     (A64X86-PLANS: DEFINE-AUTO-PAIR below, from the build's plans files or the search cache); kept once
     in a run of ctil, so that a test reads the guards of the very plans the recompiler took
     (tests/rec/a64diff.lisp)"
    (or *a64-x86-tilings* (setq *a64-x86-tilings* (a64x86-plans))))

  (defun verify-a64-x86 (name variant samples)
    (verify-guest-variant 'isa.a64::a64 (isel-host :x86) name variant samples))

  (defun prove-a64-variant (name variant)
    (prove-guest-variant 'isa.a64::a64 (isel-host :x86) name variant))

  (defun prove-a64-x86 (&optional (tilings (a64-x86-tilings)))
    (prove-guest-tilings 'isa.a64::a64 (isel-host :x86) tilings))

  (defun print-a64-x86 (&optional (samples 0) names)
    (print-guest-tilings 'isa.a64::a64 (isel-host :x86)
                         (if names (a64-x86-search names) (a64-x86-tilings))
                         :samples samples))

  (defun print-a64-x86-proofs (&optional names)
    (print-guest-proofs "a64 -> x86-64" 'isa.a64::a64 (isel-host :x86)
                        (if names (a64-x86-search names) (a64-x86-tilings))))

  (defun dump-a64-x86-tilings ()
    (dump-guest-tilings 'isel::*a64-x86-tilings* (a64-x86-tilings)
                        "a64x86pl.lisp - the A64 -> x86-64 plans of this build. GENERATED.")))

;; the recompiler's plans with no list: every A64 instruction, each searched alone with a time limit,
;; its variants sampled and proved; the build searches them ahead in parts (cmake/pairplans.cmake)
(define-auto-pair "a64x86" :guest isa.a64::a64 :host :x86 :var *a64x86-auto* :parts 8)
