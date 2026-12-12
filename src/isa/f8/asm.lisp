;;;; asm.lisp - an F8 assembler at transpile time, for the tests: rows of ops.lisp with operands and labels to bytes.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (f8-assemble ORIGIN ITEMS) -> the bytes, a list, and the labels, an alist. An item is a label (a
;;;; keyword) or (NAME OPERAND...): NAME a row of ops.lisp (LI, LR-A-R, BT ...),
;;;; the operands in the order of its :asm fields. An operand is an integer
;;;; or a label. A label as the operand of a branch gives the displacement from
;;;; the displacement byte ([F8GP77] 6.7), as the address of DCI, PI or JMP
;;;; the address. (:byte V ...) puts bytes. The words come from the encodings
;;;; (core's ISA-ENCODE): nothing here repeats a code.

(in-package :isa.f8)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun f8-asm-fields (isa name)
    "the operand fields of NAME, in :asm order"
    (remove-if-not #'symbolp (insn-asm (find-insn isa name))))

  (defun f8-assemble (origin items)
    "the bytes of ITEMS placed at ORIGIN"
    (let ((isa (f8-model-isa (first (f8-models)))) (labels nil))
      ;; pass 1: the labels
      (let ((pc origin))
        (dolist (it items)
          (cond ((keywordp it) (push (cons it pc) labels))
                ((eq (car it) :byte) (incf pc (length (cdr it))))
                (t (incf pc (f8-op-bytes (f8-op (car it))))))))
      ;; pass 2: the bytes
      (let ((pc origin) (out nil))
        (dolist (it items)
          (cond ((keywordp it) nil)
                ((eq (car it) :byte) (dolist (b (cdr it)) (push (ldb (byte 8 0) b) out) (incf pc)))
                (t (let* ((name (car it)) (n (f8-op-bytes (f8-op name)))
                          (fields (f8-asm-fields isa name))
                          (plist nil))
                     (unless (= (length fields) (length (cdr it)))
                       (error "f8-assemble: ~S takes ~D operands" it (length fields)))
                     (loop for f in fields for v in (cdr it)
                           do (let ((x (if (keywordp v)
                                           (or (cdr (assoc v labels)) (error "f8-assemble: no label ~S" v))
                                           v)))
                                (when (string= (symbol-name f) "DISP")
                                  (setq x (- x (+ pc 1)))
                                  (unless (<= -128 x 127) (error "f8-assemble: ~S: branch too far" it)))
                                (setq plist (list* (intern (symbol-name f) :keyword) (ldb (byte 16 0) x) plist))))
                     (let ((word (apply #'isa-encode isa name plist)))
                       (dotimes (i n) (push (ldb (byte 8 (- 16 (* 8 i))) word) out)))
                     (incf pc n)))))
        (values (nreverse out) labels)))))
