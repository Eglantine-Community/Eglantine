;;;; branchskip.lisp - a host's own skip and compare-and-branch forms read as control forms (branchsel.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; No host of the tree has a skip yet (the UNIVAC 1219's layer comes with G1), so the host here is made
;;;; for the test: SKH, 16-bit registers, one address unit an instruction, a relative target from the next
;;;; pc (the 1219's DEFCONTROL), with an add, two skips, a compare-and-branch, an inverted skip and a jump.
;;;; HOST-CONTROL-FORMS reads each from its semantics: a skip as (:skip TEST K), a compare-and-branch as
;;;; (:branch TEST TARGET), the add and the unconditional jump as none. Then COVER-NEXT-PC with
;;;; *NEXT-PC-CONTROL-COVER*, the interface a host layer will fill: nil keeps the plan it had; a cover
;;;; cheaper than it is taken, a dearer one is not, a tie keeps the earlier.

(defpackage :isa.skh (:use :cl :core))
(in-package :isa.skh)

(defstruct (skh (:conc-name skh-))
  (gpr (make-array 8 :element-type '(unsigned-byte 16) :initial-element 0)
   :type (simple-array (unsigned-byte 16) (8)))
  (pc 0 :type (unsigned-byte 16))
  (npc 1 :type (unsigned-byte 16)))
(defisa skh :width 16 :endian :big :state skh)
(defregs skh (gpr :count 8 :width 16 :role :gpr))
(defcontrol skh :pc (skh-pc cpu) :npc (skh-npc cpu) :addr-width 16 :insn-bytes 1 :rel-base :npc)

(definsn skh add "0001 rd:3 ra:3 rb:3 ..." (set-reg gpr rd (wrap 16 (+ (reg gpr ra) (reg gpr rb)))))
;; skip the next instruction when ra is 0, when ra < rb; skip unless ra is 0
(definsn skh skz "0010 ra:3 ........." (when (= (reg gpr ra) 0) (branch-to (+ (link-address) 1))))
(definsn skh skltu "0011 ra:3 rb:3 ......" (when (< (reg gpr ra) (reg gpr rb)) (branch-to (+ (link-address) 1))))
(definsn skh sknz "0110 ra:3 ........." (if (= (reg gpr ra) 0) nil (branch-to (+ (link-address) 1))))
;; compare and branch, and a jump
(definsn skh beq "0100 ra:3 rb:3 off:6" (when (= (reg gpr ra) (reg gpr rb)) (branch-to (pc-rel (sext 6 off)))))
(definsn skh jmp "0101 off:12" (branch-to (pc-rel (sext 12 off))))

(in-package :isel)

(let ((*print-pretty* nil))
  (format t "skh's control forms:~%")
  (dolist (f (host-control-forms 'isa.skh::skh))
    (format t "  ~(~S~)~%" f))
  ;; the interface: a next pc (if TEST a b) whose cover cost 16
  (let ((target '(:slot npc 16)) (e '(if (= (:reg ra) 0) 7 9)) (*next-pc-spellings* nil))
    (flet ((try (label hook)
             (let ((*next-pc-control-cover* hook))
               (multiple-value-bind (c p) (cover-next-pc 16 :select e :i64 (make-hash-table :test 'equal) target)
                 (format t "~A: cost ~D, plan ~(~S~)~%" label c p)))))
      (try "no control cover" nil)
      (try "a control cover of 3" (lambda (x k) (declare (ignore x k)) (values 3 :skip)))
      (try "a control cover of 20" (lambda (x k) (declare (ignore x k)) (values 20 :skip)))
      (try "a control cover of 16" (lambda (x k) (declare (ignore x k)) (values 16 :skip)))
      (try "a control cover of none" (lambda (x k) (declare (ignore x k)) nil))
      ;; a write that is not the next pc never asks it
      (let ((*next-pc-control-cover* (lambda (x k) (declare (ignore x k)) (values 3 :skip))))
        (multiple-value-bind (c p) (cover-next-pc 16 :select e :i64 nil '(:reg rd))
          (format t "a register write: cost ~D, plan ~(~S~)~%" c p))))))
