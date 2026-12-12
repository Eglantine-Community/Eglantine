;;;; enc.lisp - the Saturn host role's encoders: an instruction's nibbles at run time, from the same encodings.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (M-enc/NAME field ...) for each instruction of model M, the fields in
;;;; the encoding's order (MSB first), -> the 32-bit word of its first 8
;;;; nibbles, the first nibble lowest (gen/opcodes.lisp). An encoder refuses
;;;; a field that the encoding cannot hold: it gives +ENC-REFUSED+, which is
;;;; no instruction's word, and never masks a value into its field
;;;; (docs/isa.md, "Emitter"). (saturn-emit cpu a word n) stores the first N
;;;; nibbles of WORD from nibble address A and gives the next address; for a
;;;; refused word it stores nothing and gives A. LC and LA take their data
;;;; nibbles after the code: the caller stores them (SATURN-SET-NIB).

(in-package :isa.saturn)

(defconstant +enc-refused+ #xFFFFFFFFF)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun saturn-encoder-name (model insn-name)
    "the encoder of INSN-NAME in MODEL (a keyword): MODEL-ENC/INSN-NAME"
    (intern (concatenate 'string (symbol-name model) "-ENC/" (symbol-name insn-name)) :isa.saturn)))

(defmacro define-saturn-encoders ()
  `(progn
     ,@(loop for m in (saturn-models)
             append (loop for i in (isa-insn-list (saturn-model-isa m))
                          collect `(defun ,(saturn-encoder-name m (insn-name i)) ,(mapcar #'first (insn-fields i))
                                     (declare ,@(mapcar (lambda (f) `(type (unsigned-byte 32) ,(first f)))
                                                        (insn-fields i)))
                                     (the (unsigned-byte 64)
                                          (if (or nil ,@(mapcar (lambda (f) `(> ,(first f) ,(1- (ash 1 (third f)))))
                                                                (insn-fields i)))
                                              +enc-refused+
                                              (logior ,(insn-match i)
                                                      ,@(mapcar (lambda (f) `(ash ,(first f) ,(second f)))
                                                                (insn-fields i))))))))))

(define-saturn-encoders)

(defun saturn-emit (cpu a word n)
  "the first N nibbles of WORD from nibble address A; -> the next address, or A for a refused word"
  (declare (type saturn cpu) (type (unsigned-byte 32) a) (type (unsigned-byte 64) word) (type (unsigned-byte 8) n))
  (if (= word +enc-refused+)
      a
      (progn
        (dotimes (k n) (saturn-set-nib cpu (+ a k) (wrap 4 (ash word (- (* 4 k))))))
        (the (unsigned-byte 32) (+ a n)))))
