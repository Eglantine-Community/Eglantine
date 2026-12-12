;;;; glue.lisp - the recompiler's glue goals on x86-64, A64, RV64, PPC64 and the CDC 6600 (src/isel/glue.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each host's table: the plan of each goal on the host's own tiles and its proof, or why it has none
;;;; (IA-32's is glue386.lisp: its forms and x86-64's are not loaded together). On x86-64, each goal
;;;; whose plan is one form is set beside the form src/rec/emitx86.lisp writes for it, with the bytes of
;;;; the plan's form (GLUE-X86-BYTES): the golden file's bytes were checked with llvm-mc.

(in-package :isel)

(defparameter *glue-x86-emitter*
  '((:load . isa.x86::mov.r64.r/m64) (:load32 . isa.x86::mov.r32.r/m32)
    (:store . isa.x86::mov.r/m64.r64) (:store32 . isa.x86::mov.r/m32.r32)
    (:const . isa.x86::mov.r64.imm64) (:add-imm . isa.x86::add.r/m64.imm32)
    (:v128-load . isa.x86::movdqu.xmm.xmm/m128) (:v128-store . isa.x86::movdqu.xmm/m128.xmm))
  "the form emitx86.lisp (rec-load-gpr, rec-store-gpr, vec.lisp's SSE moves) writes for a goal")

(defun glue-x86-form (plan)
  "the x86 form of a plan of one tile, and whether its operand is memory; nil for another plan"
  (when (and (consp plan) (eq (car plan) :op) (every (lambda (c) (eq (car c) :leaf)) (cddddr plan)))
    (let ((op (second plan)))
      (cond ((symbolp op) (values op nil))
            ((and (consp op) (member (car op) '(:mem :smem))) (values (second op) t))
            (t nil)))))

(defun glue-x86-bytes (form mem regs imm)
  "FORM's bytes: its register operand RCX (or XMM1), its memory operand [RBX + 1234h], a second register
   operand (REGS 2) RBX, its immediate (IMM: it has one) 12345678h"
  (let* ((buf (make-array 32 :element-type '(unsigned-byte 8) :initial-element 0))
         (ix (isa.x86::x86f-index (isa.x86:x86-form-named form)))
         (i (if imm #x12345678 0))
         (n (cond (mem (isa.x86:x86-emit-mem buf 0 ix 1 3 16 1 #x1234 0 i))
                  ((= regs 1) (isa.x86:x86-emit buf 0 ix 0 1 0 i))
                  (t (isa.x86:x86-emit buf 0 ix 3 1 0 i)))))
    (format nil "~{~2,'0X~^ ~}" (coerce (subseq buf 0 n) 'list))))

(defun glue-x86-check ()
  (let ((h (isel-host :x86)) (*print-pretty* nil))
    (dolist (e *glue-x86-emitter*)
      (let ((g (assoc (car e) *glue-goals*)))
        (multiple-value-bind (c p) (glue-cover g 64 h)
          (declare (ignore c))
          (multiple-value-bind (form mem) (glue-x86-form p)
            (cond (form
                   (format t "  emitx86 ~(~A~): ~(~A~), the plan's ~(~A~): ~A; ~A~%" (car e) (cdr e) form
                           (if (eq form (cdr e)) "same" "differs")
                           (glue-x86-bytes form mem (count-if (lambda (k) (member k '(:i64 :v128))) (fourth p))
                                           ;; a memory form's immediate operand is its displacement
                                           (and (not mem) (some #'consp (fourth p))))))
                  ((null p)
                   (format t "  emitx86 ~(~A~): ~(~A~), no plan~%" (car e) (cdr e)))
                  ((and (consp p) (eq (car p) :leaf))
                   (format t "  emitx86 ~(~A~): ~(~A~), the plan a leaf (the host's leaf rule)~%" (car e) (cdr e)))
                  (t (format t "  emitx86 ~(~A~): ~(~A~), the plan more than one form~%" (car e) (cdr e))))))))))

(defun glue-rec-forms (title host w)
  "the form of each goal src/rec/emitx86.lisp takes from the table (REC-GLUE), proved (PROVED-GLUE-FORM)"
  (let ((*print-pretty* nil))
    (dolist (g '((:load 64) (:load 32) (:load 16) (:load 8) (:store 64) (:store 32) (:store 16) (:store 8) (:move 64)))
      (let* ((width (min (second g) w))
             (op (second (proved-glue-form (first g) host w :width width))))
        (format t "  ~A rec-glue ~(~A~) ~D: ~(~A~)~%" title (first g) width (if (consp op) (second op) op))))))

(glue-table "x86-64" (isel-host :x86) 64)
(glue-x86-check)
(glue-rec-forms "x86-64" (isel-host :x86) 64)
(glue-table "A64" (isel-host :a64) 64)
(glue-table "RV64" (insn-host 'isa.rv64::rv64) 64)
(glue-table "PPC64" (isel-host :ppc) 64)
(glue-table "CDC 6600" (c60-host 'isa.cdc60::cdc6600) 60)
