;;;; asm.lisp - an AGC assembler at transpile time, for the tests: rows of sem.lisp with operands and labels to words.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (agc-assemble ORIGIN ITEMS) -> the 15-bit words, a list, and the labels,
;;;; an alist. An item is a label (a keyword), (:word V ...), or (NAME
;;;; OPERAND...): NAME a row of sem.lisp, the operands in the order of its :asm
;;;; fields, each an integer or a label. An extracode needs its own (extend)
;;;; before it. A KP field takes K and holds K+1 ([M9] p.8). The words come
;;;; from the encodings (core's ISA-ENCODE): nothing here repeats a code.

(in-package :isa.agc)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun agc-assemble (origin items)
    "the words of ITEMS placed at ORIGIN"
    (let ((labels nil))
      (let ((pc origin))
        (dolist (it items)
          (cond ((keywordp it) (push (cons it pc) labels))
                ((eq (car it) :word) (incf pc (length (cdr it))))
                (t (incf pc)))))
      (let ((pc origin) (out nil))
        (dolist (it items)
          (cond ((keywordp it) nil)
                ((eq (car it) :word) (dolist (w (cdr it)) (push (ldb (byte 15 0) w) out) (incf pc)))
                (t (let* ((name (car it))
                          (fields (remove-if-not #'symbolp (insn-asm (find-insn 'agc name))))
                          (plist nil))
                     (unless (= (length fields) (length (cdr it)))
                       (error "agc-assemble: ~S takes ~D operands" it (length fields)))
                     (loop for f in fields for v in (cdr it)
                           do (let ((x (if (keywordp v)
                                           (or (cdr (assoc v labels)) (error "agc-assemble: no label ~S" v))
                                           v)))
                                (when (string= (symbol-name f) "KP") (setq x (+ x 1)))
                                (setq plist (list* (intern (symbol-name f) :keyword) x plist))))
                     (push (ldb (byte 15 0) (apply #'isa-encode 'agc name plist)) out)
                     (incf pc)))))
        (values (nreverse out) labels)))))
