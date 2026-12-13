;;;; branchsel.lisp - a guest's conditional branch on a host with no select: the next pc as a flag and a mask.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; RV64's JAL, JALR and six branches on the PPU's table through GUEST-PLANS (autopair.lisp): each variant
;;;; sampled and proved by SAT, as the generic front keeps it. The PPU has no select: before
;;;; branchsel.lisp's SELECT-AS-MASK, the branches had no covering (the report on RV32I on the UNIVAC 1219,
;;;; G13, where JAL alone had a plan). Each line: the instruction, then each variant's cost and the ops of its
;;;; next pc's plan.

(in-package :isel)

(defun branchsel-ops (plan)
  "the host operations of PLAN, from the root down"
  (if (and (consp plan) (eq (car plan) :op))
      (cons (second plan) (mapcan #'branchsel-ops (cddddr plan)))
      nil))

(let ((*print-pretty* nil))
  (multiple-value-bind (plans refusals)
      (guest-plans 'isa.rv64::rv64 (isel-host :ppc)
                   :names '(isa.rv64::jal isa.rv64::jalr isa.rv64::beq isa.rv64::bne isa.rv64::blt isa.rv64::bge
                            isa.rv64::bltu isa.rv64::bgeu))
    (print-auto-pair "rv64 -> ppu (no select)" 'isa.rv64::rv64 plans refusals)
    (dolist (p plans)
      (format t "~(~A~):~{ ~A~}~%" (first p)
              (mapcar (lambda (v)
                        (let ((npc (cdr (find-if (lambda (w) (and (consp (car w)) (eq (car (car w)) :slot)))
                                                 (third v)))))
                          (format nil "[cost ~D, npc ~(~S~)]" (first v) (or (branchsel-ops npc) :leaf))))
                      (cdr p))))))
