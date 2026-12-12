;;;; lk7.lisp - the Saturn model lk7: the later HP-71B, the HP-18C and the HP-28C, levels 0 and 1.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [SASM] chapter 6: "Instructions available in the 1LK7 and 1LR2 but not
;;;; the 1LF2 are referred to as level 1 instructions": PC=(A) and RSI.

(in-package :isa.saturn)

(define-saturn-model lk7 :features (:l1)
  :doc "the 1LK7 (later HP-71B, HP-18C, HP-28C): levels 0 and 1 of [SASM]")
