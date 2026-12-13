;;;; asm.lisp - a compile-time assembler of the UNIVAC 1219 from its encodings, and the loader of a memory image.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (u1219-assemble program origin) -> the image, ((address . word) ...)
;;;; in address order, and the labels, ((label . address) ...). PROGRAM is
;;;; a list of:
;;;;
;;;;   label                 a symbol: the address of the next word
;;;;   (mnemonic [operand])  an instruction of ops.lisp; its one field (y,
;;;;                         u or k) the operand, 0 when it is left out
;;;;   (:word v)             an 18-bit word
;;;;   (:text "STRING")      one word for each character, its ASCII code
;;;;   (:even)               a word of 0 when the address is odd (the
;;;;                         double words of ADDA and SUBA)
;;;;   (:org address)        the next word at ADDRESS
;;;;
;;;; An operand is an integer, a label, or (+ label n) and (- label n). As
;;;; [U1219-SE] assembler.rs does, y takes the low 12 bits of an address
;;;; (the bank comes from P or the SR) and k the low 6; u takes a negative
;;;; integer as its 12-bit one's complement (-2 is 7775). IN, OUT and EXF
;;;; take their two buffer control words as the next two (:word ...).
;;;; Compile-time code (full CL).
;;;;
;;;; (u1219-load cpu image) writes an image to memory now (a test, or
;;;; transpile time); (u1219-load-image cpu form) is the run-time loader:
;;;; FORM's image, made when the macro expands, as stores of each word.

(in-package :isa.u1219)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun u1219-asm-insn (mnemonic)
    (let ((isa (u1219-model-isa (first (u1219-models)))))
      (or (find mnemonic (isa-insn-list isa) :key (lambda (i) (symbol-name (insn-name i))) :test #'string-equal)
          (error "u1219-assemble: no instruction ~A" mnemonic))))

  (defun u1219-asm-value (v labels)
    (cond ((integerp v) v)
          ((and v (symbolp v))
           (if labels
               (or (cdr (assoc v labels)) (error "u1219-assemble: no label ~S" v))
               0))
          ((and (consp v) (member (first v) '(+ -)))
           (funcall (first v) (u1219-asm-value (second v) labels) (third v)))
          (t (error "u1219-assemble: ~S is no operand" v))))

  (defun u1219-asm-field (v width shape)
    "V in a field of WIDTH bits: a negative u as its one's complement"
    (if (and (eq shape :u) (< v 0))
        (if (< (- v) (ash 1 (1- width)))
            (logxor (- v) (1- (ash 1 width)))
            (error "u1219-assemble: ~D does not fit u" v))
        (logand v (1- (ash 1 width)))))

  (defun u1219-assemble (program origin)
    (labels ((pass (labels)
               (let ((addr origin) (words nil) (out nil))
                 (flet ((put (w) (push (cons addr (logand w #o777777)) words) (setq addr (logand (1+ addr) #xFFFF))))
                   (dolist (x program)
                     (cond ((and x (symbolp x)) (push (cons x addr) out))
                           ((eq (first x) :org) (setq addr (second x)))
                           ((eq (first x) :even) (when (oddp addr) (put 0)))
                           ((eq (first x) :word)
                            (let ((v (u1219-asm-value (second x) labels)))
                              (put (if (< v 0) (logxor (- v) #o777777) v))))
                           ((eq (first x) :text) (loop for c across (second x) do (put (char-code c))))
                           (t
                            (let* ((i (u1219-asm-insn (symbol-name (first x))))
                                   (fields (insn-fields i))
                                   (shape (u1219-shape (insn-name i))))
                              (when (> (length (rest x)) (length fields))
                                (error "u1219-assemble: ~A takes ~D operand~:P" (first x) (length fields)))
                              (put (apply #'isa-encode (insn-isa i) (insn-name i)
                                          (loop for f in fields for v in (append (rest x) '(0 0))
                                                append (list (intern (symbol-name (first f)) :keyword)
                                                             (u1219-asm-field (u1219-asm-value v labels)
                                                                              (third f) shape))))))))))
                 (values (sort (nreverse words) #'< :key #'car) out))))
      (multiple-value-bind (w labels) (pass nil)
        (declare (ignore w))
        (pass (or labels '((%none . 0)))))))

  (defun u1219-load (cpu image)
    "IMAGE's words, ((address . word) ...), to memory"
    (dolist (aw image) (u1219-set-word cpu (car aw) (cdr aw)))
    image))

(defmacro u1219-load-image (cpu form)
  "the stores of the image that FORM gives when this expands"
  `(progn ,@(mapcar (lambda (aw) `(u1219-set-word ,cpu ,(car aw) ,(cdr aw))) (eval form)) nil))
