;;;; asm.lisp - normalized Malbolge to Malbolge: the source character of each operation at its address.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; "Normalized Malbolge" ([ESO-MB], "Cat": a term of Andrew Cooke) writes
;;;; a program as its operations' letters j i * p < / v o. The source has, at
;;;; address i, the graphic character x whose code (x + i) mod 94 is the
;;;; letter's (table.lisp): x = 33 + ((code - i - 33) mod 94). The class of a
;;;; natural address is the address mod 282, and 282 = 3 x 94, so the rule is
;;;; the same on both models. At transpile time only: a test assembles its
;;;; programs with it.

(in-package :isa.malbolge)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun malbolge-assemble (letters)
    "the source of LETTERS (a string of j i * p < / v o; whitespace skipped), as a string"
    (let ((out (make-string-output-stream)) (i 0))
      (loop for ch across letters
            unless (member ch '(#\Space #\Tab #\Newline #\Return))
              do (let ((code (malbolge-op-code ch)))
                   (write-char (code-char (+ 33 (mod (- code i 33) 94))) out)
                   (incf i)))
      (get-output-stream-string out))))
