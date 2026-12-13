;;;; enc.lisp - the UNIVAC 1219 host role: a run-time encoder for each instruction, from the same encodings, and the emitter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (M-enc/NAME [field]) for each instruction of model M -> its 18-bit
;;;; word: the field y, u or k (none for the codes that ignore k), or
;;;; +ENC-REFUSED+ when the field does not fit its place (never a masked
;;;; value, docs/isa.md "Emitter"). (u1219-emit cpu a word) stores a word
;;;; that an encoder gave at address A -> 1, or 0 and nothing stored for
;;;; +ENC-REFUSED+. IN, OUT and EXF are three words: the emitter of the
;;;; caller stores the two buffer control words after them.

(in-package :isa.u1219)

(defconstant +enc-refused+ #xFFFFFFFF)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun u1219-encoder-name (m insn-name)
    (u1219-sym m (concatenate 'string "ENC/" (symbol-name insn-name)))))

(defmacro define-u1219-encoders ()
  `(progn
     ,@(loop for m in (u1219-models)
             for isa = (u1219-model-isa m)
             append (loop for i in (isa-insn-list isa)
                          collect `(defun ,(u1219-encoder-name isa (insn-name i)) ,(mapcar #'first (insn-fields i))
                                     (declare ,@(mapcar (lambda (f) `(type (unsigned-byte 32) ,(first f))) (insn-fields i)))
                                     (the (unsigned-byte 32)
                                          (if (or nil ,@(mapcar (lambda (f) `(> ,(first f) ,(1- (ash 1 (third f)))))
                                                                (insn-fields i)))
                                              +enc-refused+
                                              (logior ,(insn-match i)
                                                      ,@(mapcar (lambda (f) `(ash ,(first f) ,(second f)))
                                                                (insn-fields i))))))))))

(define-u1219-encoders)

(defun u1219-emit (cpu a word)
  (declare (type u1219 cpu) (type (unsigned-byte 32) a word))
  (if (= word +enc-refused+)
      (the (unsigned-byte 8) 0)
      (progn (u1219-set-word cpu a word) (the (unsigned-byte 8) 1))))
