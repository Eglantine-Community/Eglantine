;;;; table.lisp - the tables of the Malbolge specification, as data: the decode table, the encryption table, the crazy op.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [MBSPEC] "Commands" gives three tables, and [MBREF] has the same ones
;;;; (xlat1, xlat2, and the op table o[9][9] of di-trits). Both are public
;;;; domain ("Malbolge is officially public domain"; "I hereby place it in
;;;; the public domain"). Malbolge Unshackled keeps them ([UNSHK]: the same
;;;; encryption string, the same op table on trits, the same codes 4 5 23 39
;;;; 40 62 68 81). Everything below is computed from these three tables at
;;;; transpile time; tests/isa/malbolge/sem.lisp checks the results against
;;;; the numbers of [ESO-MB].

(in-package :isa.malbolge)

(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; [MBSPEC] "Commands", the first table: the value at C, less 33, plus C, modulo 94, is an index into
  ;; it, and the character there names the operation
  (defparameter +malbolge-decode+
    "+b(29e*j1VMEKLyC})8&m#~W>qxdRp0wkrUo[D7,XTcA\"lI.v%{gJh4G\\-=O@5`_3i<?Z';FNQuY]szf$!BS/|t:Pn6^Ha")

  ;; [MBSPEC] "Commands", the second table: "After the instruction is executed, 33 is subtracted from the
  ;; instruction at C, and the result is used as an index in the table below. The new character is then
  ;; placed at C"
  (defparameter +malbolge-encrypt+
    "5z]&gqtyfr$(we4{WP)H-Zn,[%\\3dL+Q;>U!pJS72FhOA1CB6v^=I_0/8|jsb9m<.TVac`uY*MK'X~xDl}REokN:#?G\"i@")

  ;; [MBSPEC] "p": the op on trits, a row for each trit of [D], a column for each trit of A
  ;;            | A trit:
  ;;    ________|_0__1__2_
  ;;          0 | 1  0  0
  ;;      *D  1 | 1  0  2
  ;;     trit 2 | 2  2  1
  (defparameter +malbolge-crazy+ '((1 0 0) (1 0 2) (2 2 1)))

  ;; the eight operations, by the letters of [MBSPEC]; every other code is a no-operation ("If the result
  ;; is not one of the characters listed below, it is treated as a nop")
  (defparameter *malbolge-ops* '((#\j . :j) (#\i . :i) (#\* . :rot) (#\p . :crz) (#\< . :out) (#\/ . :in)
                                 (#\v . :halt) (#\o . :nop)))

  (defun malbolge-op-letters () (mapcar #'car *malbolge-ops*))

  (defun malbolge-op-code (op)
    "the code (value + class of C) mod 94 of OP (a keyword of *MALBOLGE-OPS*, or its letter): its letter's
     place in the decode table, plus 33, mod 94"
    (let* ((letter (if (characterp op) op (car (rassoc op *malbolge-ops*))))
           (k (position letter +malbolge-decode+)))
      (unless (and letter k) (error "malbolge: no operation ~S" op))
      (mod (+ k 33) 94)))

  (defun malbolge-crazy-packed ()
    "the crazy op's nine trits, two bits each, trit ([D] = y, A = x) at bits 2(3y + x)"
    (let ((r 0))
      (loop for row in +malbolge-crazy+ for y from 0
            do (loop for v in row for x from 0
                     do (setq r (logior r (ash v (* 2 (+ (* 3 y) x)))))))
      r))

  (defun malbolge-encrypt-codes ()
    (map 'list #'char-code +malbolge-encrypt+)))

;; the encryption table at run time: the new value of a cell whose value is X is (aref ... (- x 33))
(declaim (type (simple-array (unsigned-byte 8) (94)) *malbolge-encrypt*))
(defparameter *malbolge-encrypt*
  (make-array 94 :element-type '(unsigned-byte 8) :initial-contents (malbolge-encrypt-codes)))

;; the crazy op of one trit of A (x) and one trit of [D] (y)
(defmacro crazy-trit (x y)
  `(ldb (byte 2 (* 2 (+ (* 3 ,y) ,x))) ,(malbolge-crazy-packed)))

;; is CODE (0 .. 93) one of the eight operations? (the loader's check, [MBSPEC] "Commands")
(defmacro op-code-p (code)
  `(case ,code (,(mapcar #'malbolge-op-code (malbolge-op-letters)) t) (t nil)))
