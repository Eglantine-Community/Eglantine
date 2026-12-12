;;;; glue386.lisp - the recompiler's glue goals on IA-32 (src/isel/glue.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(glue-table "IA-32" (isel-host :i386) 32)
;; the forms src/rec/emitx86.lisp takes from the table on IA-32 (REC-GLUE): no cover reaches [base + d],
;; so each is the one tile whose body is the goal, its address placed in the memory operand
(let ((*print-pretty* nil) (host (isel-host :i386)))
  (dolist (g '((:load 32) (:load 16) (:load 8) (:store 32) (:store 16) (:store 8) (:move 32)))
    (let ((op (second (proved-glue-form (first g) host 32 :width (second g)))))
      (format t "  IA-32 rec-glue ~(~A~) ~D: ~(~A~)~%" (first g) (second g) (if (consp op) (second op) op)))))
