;;;; field.lisp - the Saturn's field selection, and its nibble-serial arithmetic in hexadecimal and decimal.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [SASM] 2.3 and 6.3, the field selection of a working register:
;;;;
;;;;   code  field  nibbles                code  field  nibbles
;;;;    0     P     P                        4     S     15
;;;;    1     WP    P through 0              5     M     14 to 3
;;;;    2     XS    2                        6     B     1 to 0
;;;;    3     X     2 to 0                   7     W     15 to 0
;;;;                                         8     A     4 to 0 (code F in an "f" opcode)
;;;;
;;;; The "a" form of a code is 0-7, the "b" form 8-F (the same fields), the
;;;; "f" form 0-7 or F for A; 8 to E in an "f" form is no field ([SASM]
;;;; 6.3 gives none), an illegal instruction here.
;;;;
;;;; Arithmetic. [SASM] 2.7: SETHEX makes "all register arithmetic ...
;;;; hexadecimal", SETDEC makes "most register arithmetic ... decimal";
;;;; P=P+1, P=P-1, C+P+1, D0=D0+ n, D0=D0- n, D1=D1+ n, D1=D1- n and
;;;; r=r+CON, r=r-CON are always hexadecimal. 2.6: the Carry "is set if the
;;;; calculation overflows or borrows; otherwise it is cleared". A field is
;;;; added nibble by nibble from its lowest, each with the carry of the one
;;;; below, in base 16 or 10. A decimal digit of 10 to 15 (not a BCD digit)
;;;; is added as its value: a sum of base or more takes base off and carries
;;;; 1, and the nibble is the low 4 bits of what is left, as [MAME-SAT]'s
;;;; saturn_add does *(the 1LR2's result for a non-BCD digit is not in
;;;; [SASM]: model-choice of [MAME-SAT])*.

(in-package :isa.saturn)

(defconstant +f-p+ 0)
(defconstant +f-wp+ 1)
(defconstant +f-a+ 8)

(defun sat-fstart (cpu f)
  "the lowest nibble of field F (0-8) of a working register"
  (declare (type saturn cpu) (type (unsigned-byte 8) f))
  (the (unsigned-byte 8)
       (case f (0 (saturn-pr cpu)) (1 0) (2 2) (3 0) (4 15) (5 3) (6 0) (7 0) (t 0))))

(defun sat-flen (cpu f)
  "the nibbles of field F (0-8)"
  (declare (type saturn cpu) (type (unsigned-byte 8) f))
  (the (unsigned-byte 8)
       (case f (0 1) (1 (+ (saturn-pr cpu) 1)) (2 1) (3 3) (4 1) (5 12) (6 2) (7 16) (t 5))))

(defmacro nib (x i) `(bit-field ,x (* 4 ,i) 4))
(defmacro set-nib (x i v) `(dpb ,v (byte 4 (* 4 ,i)) ,x))

(defun sat-fget (x st ln)
  "the field of LN nibbles from nibble ST of X, as a number"
  (declare (type (unsigned-byte 64) x) (type (unsigned-byte 8) st ln))
  (the (unsigned-byte 64) (bit-field x (* 4 st) (* 4 ln))))

(defun sat-fput (x st ln v)
  "X with the field of LN nibbles from nibble ST replaced by V's low nibbles"
  (declare (type (unsigned-byte 64) x v) (type (unsigned-byte 8) st ln))
  (the (unsigned-byte 64) (dpb v (byte (* 4 ln) (* 4 st)) x)))

(defun sat-base (cpu)
  (declare (type saturn cpu))
  (the (unsigned-byte 8) (if (= (saturn-dec cpu) 1) 10 16)))

(defun sat-add (cpu x y st ln cin base)
  "X + Y + CIN in the field (ST, LN), nibble by nibble in BASE: the result's register value; the carry
   out to Carry"
  (declare (type saturn cpu) (type (unsigned-byte 64) x y) (type (unsigned-byte 8) st ln cin base))
  (let ((r x) (c cin))
    (declare (type (unsigned-byte 64) r) (type (unsigned-byte 8) c))
    (dotimes (k ln)
      (let ((s (+ (nib x (+ st k)) (nib y (+ st k)) c)))
        (declare (type (unsigned-byte 8) s))
        (if (>= s base)
            (setq s (- s base) c 1)
            (setq c 0))
        (setq r (set-nib r (+ st k) (wrap 4 s)))))
    (with-saturn (set-reg carry c))
    r))

(defun sat-sub (cpu x y st ln bin base)
  "X - Y - BIN in the field (ST, LN), nibble by nibble in BASE: the result's register value; the borrow
   out to Carry"
  (declare (type saturn cpu) (type (unsigned-byte 64) x y) (type (unsigned-byte 8) st ln bin base))
  (let ((r x) (c bin))
    (declare (type (unsigned-byte 64) r) (type (unsigned-byte 8) c))
    (dotimes (k ln)
      (let ((s (- (nib x (+ st k)) (nib y (+ st k)) c)))
        (declare (type (signed-byte 16) s))
        (if (< s 0)
            (setq s (+ s base) c 1)
            (setq c 0))
        (setq r (set-nib r (+ st k) (wrap 4 s)))))
    (with-saturn (set-reg carry c))
    r))

(defun sat-not (cpu x st ln base)
  "the 1's or 9's complement of the field: each nibble base-1 less itself; Carry cleared ([SASM] 6.11.10)"
  (declare (type saturn cpu) (type (unsigned-byte 64) x) (type (unsigned-byte 8) st ln base))
  (let ((r x))
    (declare (type (unsigned-byte 64) r))
    (dotimes (k ln)
      (setq r (set-nib r (+ st k) (wrap 4 (- (- base 1) (nib x (+ st k)))))))
    (with-saturn (set-reg carry 0))
    r))

(defun sat-sticky (cpu lost)
  "a right shift lost the bits LOST: SB set when they are not 0 ([SASM] 2.6, 6.11.9); SB is never cleared here"
  (declare (type saturn cpu) (type (unsigned-byte 64) lost))
  (unless (= lost 0)
    (with-saturn (set-reg hst (logior (reg hst) +hst-sb+))))
  nil)

(defun sat-shift (cpu x st ln how)
  "the field shifted: HOW 0 left one nibble, 1 right one nibble, 2 right one bit (SB from what is lost)"
  (declare (type saturn cpu) (type (unsigned-byte 64) x) (type (unsigned-byte 8) st ln how))
  (let ((v (sat-fget x st ln)) (w (* 4 ln)))
    (declare (type (unsigned-byte 64) v) (type (unsigned-byte 8) w))
    (case how
      (0 (sat-fput x st ln (wrap w (ash v 4))))
      (1 (sat-sticky cpu (wrap 4 v)) (sat-fput x st ln (ash v -4)))
      (t (sat-sticky cpu (wrap 1 v)) (sat-fput x st ln (ash v -1))))))

(defun sat-test (op x y)
  "the test OP of two field values: 0 =, 1 #, 2 <, 3 >, 4 <=, 5 >= (unsigned: [SASM] 6.8)"
  (declare (type (unsigned-byte 8) op) (type (unsigned-byte 64) x y))
  (the (unsigned-byte 1)
       (b2i (case op (0 (= x y)) (1 (/= x y)) (2 (< x y)) (3 (> x y)) (4 (<= x y)) (t (>= x y))))))
