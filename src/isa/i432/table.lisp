;;;; table.lisp - the iAPX 432's encodings as data: the classes, the formats, the operators, each a prefix code.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [I432-GDP] 11 (and 7, Table 7-1). Each field is a prefix code: "one valid
;;;; encoding is never the same as the beginning of another" (7-2). A code
;;;; is written as the manual prints it, the most significant bit first; the
;;;; first bit read is its last character. Each table is checked at
;;;; transpile time: a code that is the beginning of another is an error.
;;;;
;;;; The tables are written by hand. The only source is a scan, and its
;;;; text layer is OCR with errors in the codes (README.md). Where chapter 11's
;;;; Opcode Encoding Summary and chapter 10's operator pages differ, chapter 10
;;;; is used when chapter 11's code collides with another code of its class:
;;;; DEC O (0110, not 1110), NEG I (0101, not 1101). CVT O I and CVT I O are one
;;;; operator (chapter 10 gives both the ID 88).
;;;;
;;;; Operand lengths in bytes: b 1, db 2, w 4, dw 8, ew 10.

(in-package :isa.i432)

(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; (code order (lengths) kind): kind :branch for the classes whose instructions have a branch reference
  (defparameter *i432-classes*
    '(("000110" 0 ()) ("100110" 0 () :branch) ("111111" 0 ())
      ("1000" 1 (1) :branch) ("010110" 1 (1)) ("0000" 1 (2)) ("110110" 1 (4)) ("001110" 1 (8)) ("101110" 1 (10))
      ("011110" 2 (1 1)) ("111110" 2 (1 2)) ("000001" 2 (1 4)) ("100001" 2 (2 1)) ("0100" 2 (2 2)) ("010001" 2 (2 4))
      ("001001" 2 (4 1)) ("101001" 2 (4 2)) ("1100" 2 (4 4)) ("011001" 2 (4 10)) ("111001" 2 (8 1))
      ("000101" 2 (8 8)) ("100101" 2 (8 10)) ("010101" 2 (10 1)) ("110101" 2 (10 4)) ("001101" 2 (10 8))
      ("101101" 2 (10 10))
      ("011101" 3 (1 1 1)) ("111101" 3 (2 2 1)) ("0010" 3 (2 2 2)) ("000011" 3 (2 2 4)) ("100011" 3 (2 4 4))
      ("010011" 3 (2 4 8)) ("110011" 3 (4 2 2)) ("001011" 3 (4 4 1)) ("110001" 3 (4 4 2)) ("1010" 3 (4 4 4))
      ("101011" 3 (4 4 10)) ("011011" 3 (4 10 10)) ("111011" 3 (8 4 4)) ("000111" 3 (8 8 1)) ("100111" 3 (8 8 10))
      ("010111" 3 (8 10 10)) ("110111" 3 (10 4 10)) ("001111" 3 (10 8 10)) ("101111" 3 (10 10 1))
      ("011111" 3 (10 10 10))))

  ;; (code (operand places) swap): a place 0 is the stack, k the k-th explicit data reference;
  ;; swap 1 for "stk2 stk1", operand 1 the next-to-top ([I432-GDP] Table 7-1)
  (defparameter *i432-formats*
    '((1 ("0" (1) 0) ("1" (0) 0))
      (2 ("00" (1 2) 0) ("10" (1 1) 0) ("01" (1 0) 0) ("011" (0 1) 0) ("111" (0 0) 0))
      (3 ("0000" (1 2 3) 0) ("1000" (1 2 2) 0) ("0100" (1 2 1) 0) ("1100" (1 2 0) 0) ("0010" (1 0 2) 0)
         ("1110" (0 1 2) 0) ("1010" (1 0 1) 0) ("0001" (0 1 1) 0) ("0110" (1 0 0) 0) ("1001" (0 1 0) 0)
         ("0111" (0 0 1) 0) ("0101" (0 0 1) 1) ("1011" (0 0 0) 0) ("1101" (0 0 0) 1) ("0011" (2 1 3) 0)
         ("1111" (2 1 0) 0))))

  (defvar *i432-ops* nil "(name class opcode kind) of each DEFOP, in definition order")

  (defun i432-class (code) (or (assoc code *i432-classes* :test #'string=) (error "no class ~A" code)))
  (defun i432-class-index (code) (position code *i432-classes* :key #'first :test #'string=))

  (defun i432-check-prefix (codes what)
    "an error when a code of CODES is the beginning of another (the first bit read is the last character)"
    (loop for (a . rest) on codes
          do (loop for b in rest
                   do (let ((n (min (length a) (length b))))
                        (when (string= (subseq a (- (length a) n)) (subseq b (- (length b) n)))
                          (error "iAPX 432 ~A: the codes ~A and ~A collide" what a b))))))

  (i432-check-prefix (mapcar #'first *i432-classes*) "classes")
  (dolist (f *i432-formats*) (i432-check-prefix (mapcar #'first (rest f)) "formats"))

  (defun i432-code-value (code)
    "CODE as the value of its bits, the first bit read the least significant"
    (parse-integer code :radix 2))

  (defun i432-tree (codes read leaf default &optional (depth 0))
    "the form that reads one bit at a time (READ, a form) and reaches (LEAF code) for each code of CODES,
     DEFAULT where no code begins with the bits read"
    (let ((done (find-if (lambda (c) (= (length c) depth)) codes)))
      (cond (done (funcall leaf done))
            ((null codes) default)
            (t (flet ((with-bit (b) (remove-if-not (lambda (c) (char= (char c (- (length c) 1 depth)) b)) codes)))
                 `(if (= ,read 0)
                      ,(i432-tree (with-bit #\0) read leaf default (+ depth 1))
                      ,(i432-tree (with-bit #\1) read leaf default (+ depth 1)))))))))
