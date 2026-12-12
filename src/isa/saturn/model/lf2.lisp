;;;; lf2.lisp - the Saturn model lf2: the first HP-71B, level 0.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [SASM] chapter 6: "The 1LF2 was used in the first versions of the
;;;; HP-71B"; "Instructions available in all Saturn CPUs are referred to as
;;;; level 0 instructions".

(in-package :isa.saturn)

(define-saturn-model lf2 :features ()
  :doc "the 1LF2 (first HP-71B): level 0 of [SASM]")
