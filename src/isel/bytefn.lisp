;;;; bytefn.lisp - a lane's sign-bit count as a leading-zero count, and a byte function as two nibble lookups.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Host-neutral identities and fits that a host layer uses where it has no form of its own for a lane
;;;; operation (x86vec.lisp; first for A64's CNT, RBIT, CLS and CLZ on x86-64):
;;;;
;;;;  - CLS-ALTERNATIVES: (cls w x), the leading bits of x equal to its sign bit, the sign bit excluded
;;;;    (core/bits.lisp), is (clz w y) - 1 for y = x xor its sign spread over the w bits (x >> (w - 1),
;;;;    arithmetic): y's top bit is 0, and its leading zeros are the sign's run in x, the sign bit included.
;;;;    True of every w and x; spelled with the clz, the arithmetic shift, the exclusive or and the
;;;;    difference a host's lane or scalar forms have.
;;;;  - NIBBLE-SPLIT: a function f of a byte x as one lane operation OP of two 16-entry byte tables, L read at
;;;;    x's low nibble and H at its high one: f(x) = OP(L[x & 15], H[x >> 4]), OP one of the sum modulo 256,
;;;;    the or, the exclusive or, the unsigned minimum and maximum. A host with a lookup of 16 bytes by the
;;;;    low nibble of each byte (x86's PSHUFB, A64's TBL, VMX's VPERM) computes f in two lookups and OP. The
;;;;    tables come from f's 256 values: for the sum and the exclusive or L is f's row of high nibble 0 and
;;;;    H its column of low nibble 0 less L[0]; for the or (the minimum, the maximum) L[l] and H[h] are the
;;;;    and (the maximum, the minimum) of f's row l and column h, the only candidates (any other split has
;;;;    entries inside those); every one is checked on all 256 bytes. Population count is a sum, bit
;;;;    reversal an or, the leading-zero count a minimum.
;;;;  - A sign-symmetric byte function, f(x) = f(x xor 255) for each x with its top bit set (CLS), is
;;;;    f(y) for y = x xor its sign spread (top bit 0): NIBBLE-SPLIT of its high nibbles 0 .. 7 alone.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(cls-alternatives nibble-split nibble-sign-symmetric-p byte-function-pure-p byte-function-table))

  (defun cls-alternatives (expr &optional w)
    "EXPR, (cls w x) or (wrap w (cls w x)) of a W-bit lane or register (W nil: the cls's own width), as the
     clz of x with its sign spread xor'ed in, less 1 (above); nil for any other EXPR"
    (let* ((wrapped (and (consp expr) (eq (car expr) 'wrap) (= (length expr) 3) (integerp (second expr))))
           (c (if wrapped (third expr) expr))
           (n (and (consp c) (eq (car c) 'cls) (= (length c) 3) (integerp (second c)) (second c))))
      (when (and n (> n 1) (or (null w) (eql w n)) (or (not wrapped) (eql (second expr) n)))
        (let ((x (third c)))
          (list `(wrap ,n (- (clz ,n (logxor ,x (wrap ,n (ash (sext ,n ,x) ,(- 1 n))))) 1)))))))

  (defun nibble-op-apply (op a b)
    (ecase op
      (:add (logand (+ a b) 255))
      (:or (logior a b))
      (:xor (logxor a b))
      (:min (min a b))
      (:max (max a b))))

  (defun nibble-split (table &key (highs 16))
    "TABLE, the 256 bytes of a function f of a byte (a vector or list, each 0 .. 255), as (op L H): L and H
     lists of 16 bytes and OP one of :add :or :xor :min :max with f(x) = OP(L[x & 15], H[x >> 4]) for every
     x whose high nibble is below HIGHS (16: every byte; 8: those with the top bit clear, the others' H
     entries those of the high nibble 8 below); nil when no OP splits f so"
    (let ((v (if (vectorp table) table (coerce table 'vector))))
      (unless (and (= (length v) 256) (every (lambda (b) (and (integerp b) (<= 0 b 255))) v)
                   (integerp highs) (<= 1 highs 16))
        (error "nibble-split: a table of 256 bytes and 1 to 16 high nibbles, not ~D entries and ~S" (length v) highs))
      (flet ((f (l h) (svref v (+ l (* 16 h))))
             (fits (op lt ht)
               (loop for h below highs
                     always (loop for l below 16
                                  always (= (svref v (+ l (* 16 h))) (nibble-op-apply op (nth l lt) (nth h ht)))))))
        (dolist (op '(:add :xor :or :min :max) nil)
          (let* ((lt (loop for l below 16
                           collect (ecase op
                                     ((:add :xor) (f l 0))
                                     (:or (reduce #'logand (loop for h below highs collect (f l h))))
                                     (:min (reduce #'max (loop for h below highs collect (f l h))))
                                     (:max (reduce #'min (loop for h below highs collect (f l h)))))))
                 (ht (loop for h below 16
                           collect (if (>= h highs)
                                       0
                                       (ecase op
                                         (:add (logand (- (f 0 h) (first lt)) 255))
                                         (:xor (logxor (f 0 h) (first lt)))
                                         (:or (reduce #'logand (loop for l below 16 collect (f l h))))
                                         (:min (reduce #'max (loop for l below 16 collect (f l h))))
                                         (:max (reduce #'min (loop for l below 16 collect (f l h)))))))))
            (when (< highs 16)
              (setq ht (loop for h below 16 collect (nth (mod h highs) ht))))
            (when (fits op lt ht)
              (return (list op lt ht))))))))

  (defun byte-function-pure-p (expr param)
    "is EXPR an expression of the core vocabulary of PARAM and constants alone, with no state read and no
     division, that can be run on each of the 256 bytes?"
    (labels ((walk (x bound)
               (cond ((or (integerp x) (null x) (eq x t)) t)
                     ((symbolp x) (or (member x bound) (and (not (keywordp x)) (boundp x) (constantp x))))
                     ((not (consp x)) nil)
                     ((eq (car x) 'quote) t)
                     ((member (car x) '(let let*))
                      (and (listp (second x)) (= (length (cddr x)) 1)
                           (let ((cur bound))
                             (and (every (lambda (b)
                                           (and (consp b) (= (length b) 2) (symbolp (car b))
                                                (prog1 (walk (second b) (if (eq (car x) 'let*) cur bound))
                                                  (push (car b) cur))))
                                         (second x))
                                  (walk (third x) cur)))))
                     ((member (car x) '(:reg :slot :rf :fpr :mem :smem :unknown setq psetq setf
                                        / floor ceiling truncate round mod rem))
                      nil)
                     ((member (car x) *never-static*) nil)
                     ((symbolp (car x))
                      (and (or (fboundp (car x)) (macro-function (car x)))
                           (every (lambda (a) (walk a bound)) (cdr x))))
                     (t nil))))
      (walk expr (list param))))

  (defun byte-function-table (expr param)
    "the 256 values (each modulo 256) of EXPR, a function of the byte PARAM (BYTE-FUNCTION-PURE-P), for PARAM
     0 .. 255; nil when EXPR is no such function or a value is no integer"
    (when (and (symbolp param) (byte-function-pure-p expr param))
      (let ((fn (eval `(function (lambda (,param) ,expr)))))
        (loop for x below 256
              collect (let ((v (funcall fn x)))
                        (if (integerp v) (logand v 255) (return-from byte-function-table nil)))))))

  (defun nibble-sign-symmetric-p (table)
    "is the byte function whose 256 values are TABLE the same at x and at x xor 255 for each x with its top
     bit set?"
    (let ((v (if (vectorp table) table (coerce table 'vector))))
      (loop for x from 128 below 256 always (eql (svref v x) (svref v (logxor x 255)))))))
