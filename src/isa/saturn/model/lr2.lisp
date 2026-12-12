;;;; lr2.lisp - the Saturn model lr2: the 1LR2 and the HP 48's CPU, levels 0, 1 and 2.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [SASM] chapter 6: "Instructions available only in the 1LR2 are referred
;;;; to as level 2"; chapter 9: those instructions are "found in the HP 28
;;;; and HP 48 but not the HP 71".

(in-package :isa.saturn)

(define-saturn-model lr2 :features (:l1 :l2)
  :doc "the 1LR2 (HP 28S, HP 48): every instruction of [SASM]")
