;;;; sem.lisp - the iAPX 432's data operators and branches: each a row of the table and its body.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (defop NAME CLASS OPCODE KIND BODY): OPCODE nil when the class has one
;;;; operator. KIND says which operands the body reads and writes:
;;;;   :w1     writes operand 1             :sav  operand 1 <- the stack top, not popped
;;;;   :r1w2   x = operand 1 -> operand 2    :r1   x = operand 1, nothing written
;;;;   :r12w3  x, y = operands 1, 2 -> operand 3
;;;;   :r123w3 x, y, z = operands 1, 2, 3 -> operand 3 (INS: operand 3 read, then written)
;;;;   :br     a branch: the target is in (gdp-target cpu)
;;;; Operand 2 minus operand 1, operand 2 divided by operand 1 ([I432-GDP] 10).
;;;; A result out of range raises the fault and stores nothing (10-15, 10-20,
;;;; 10-26, 10-32, 10-39). TRUE is stored as 1 (7-1: "xxxxxxx1"; the x bits 0
;;;; are our choice); a boolean operand is TRUE when its bit 0 is 1.
;;;;
;;;; Not described (each a fault :refused, README.md): the reals (:real), the
;;;; object operators (:object-model), INDEX ORDINAL (:object-model: its result
;;;; is an access selector), and each code that this table has not.

(in-package :isa.i432)

(defmacro defop (name class opcode kind &body body)
  `(progn
     (eval-when (:compile-toplevel :load-toplevel :execute)
       (setf *i432-ops* (append (remove ',name *i432-ops* :key #'first) (list '(,name ,class ,opcode ,kind)))))
     (defun ,(intern (concatenate 'string "I432-OP/" (symbol-name name)) :isa.i432) (cpu x y z)
       (declare (type gdp cpu) (type (unsigned-byte 64) x y z) (ignorable cpu x y z))
       (with-isa (i432) (the (unsigned-byte 64) (wrap 64 (progn ,@body)))))))

;;; the bit fields ([I432-GDP] 8-4): a bit-field specifier's low byte is the first bit, its high byte
;;; the width less one, each read in its low 4 (short ordinal) or 5 (ordinal) bits; a field past the
;;; most significant bit wraps to bit 0
(defun i432-extract (v bfs n)
  (declare (type (unsigned-byte 64) v bfs) (type (unsigned-byte 8) n))
  (let* ((start (logand bfs (- n 1))) (w (+ 1 (logand (ash bfs -8) (- n 1))))
         (rot (logior (ash v (- start)) (ash v (- n start)))))
    (declare (type (unsigned-byte 64) rot))
    (the (unsigned-byte 64) (logand rot (- (ash 1 w) 1)))))

(defun i432-insert (dest v bfs n)
  (declare (type (unsigned-byte 64) dest v bfs) (type (unsigned-byte 8) n))
  (let ((start (logand bfs (- n 1))) (w (+ 1 (logand (ash bfs -8) (- n 1)))) (r dest))
    (declare (type (unsigned-byte 64) r))
    (dotimes (i w)
      (setq r (dpb (bit-at v i) (byte 1 (mod (+ start i) n)) r)))
    r))

(defun i432-sig (v n)
  "the number of the most significant set bit of V, N when V is 0"
  (declare (type (unsigned-byte 64) v) (type (unsigned-byte 8) n))
  (let ((r n))
    (declare (type (unsigned-byte 8) r))
    (dotimes (i n) (when (= (bit-at v i) 1) (setq r i)))
    r))

;;; the faults: each returns 0, its result not stored
(defmacro fail (kind len) `(progn (raise ,kind :address ,len) 0))
(defmacro in-range (v lo hi len) `(let ((v ,v)) (if (or (< v ,lo) (> v ,hi)) (fail :overflow ,len) v)))
(defmacro bool (test) `(if ,test 1 0))
(defmacro i-s16 (v) `(sext 16 (wrap 16 ,v)))
(defmacro i-s32 (v) `(sext 32 (wrap 32 ,v)))
(defmacro nonzero (d len &body body) `(if (= ,d 0) (fail :divide-zero ,len) (progn ,@body)))

;;; ---- character (b) --------------------------------------------------------------------------
(defop mov-c "011110" "00" :r1w2 x)
(defop zro-c "010110" "0" :w1 0)
(defop one-c "010110" "01" :w1 1)
(defop sav-c "010110" "11" :sav x)
(defop and-c "011101" "000" :r12w3 (logand x y))
(defop ior-c "011101" "100" :r12w3 (logior x y))
(defop xor-c "011101" "010" :r12w3 (logxor x y))
(defop eqv-c "011101" "110" :r12w3 (wrap 8 (lognot (logxor x y))))
(defop not-c "011110" "10" :r1w2 (wrap 8 (lognot x)))
(defop add-c "011101" "001" :r12w3 (in-range (+ x y) 0 255 1))
(defop sub-c "011101" "101" :r12w3 (in-range (- (wrap 8 y) (wrap 8 x)) 0 255 1))
(defop inc-c "011110" "001" :r1w2 (in-range (+ x 1) 0 255 1))
(defop dec-c "011110" "101" :r1w2 (in-range (- (wrap 8 x) 1) 0 255 1))
(defop eql-c "011101" "0011" :r12w3 (bool (= x y)))
(defop neq-c "011101" "1011" :r12w3 (bool (/= x y)))
(defop eqz-c "011110" "011" :r1w2 (bool (= x 0)))
(defop nez-c "011110" "111" :r1w2 (bool (/= x 0)))
(defop lss-c "011101" "0111" :r12w3 (bool (< x y)))
(defop leq-c "011101" "1111" :r12w3 (bool (<= x y)))
(defop cvt-c-so "111110" nil :r1w2 x)
(defop cvt-c-i "000001" nil :r1w2 x)

;;; ---- short ordinal (db), and the short-integer operators of the same codes -------------------
(defop mov-so "0100" "0000" :r1w2 x)
(defop zro-so "0000" "0000" :w1 0)
(defop one-so "0000" "0100" :w1 1)
(defop sav-so "0000" "1100" :sav x)
(defop and-so "0010" "0000" :r12w3 (logand x y))
(defop ior-so "0010" "1000" :r12w3 (logior x y))
(defop xor-so "0010" "0100" :r12w3 (logxor x y))
(defop eqv-so "0010" "1100" :r12w3 (wrap 16 (lognot (logxor x y))))
(defop not-so "0100" "1000" :r1w2 (wrap 16 (lognot x)))
(defop ext-so "0010" "0010" :r12w3 (i432-extract y x 16))
(defop ins-so "0010" "1010" :r123w3 (i432-insert z y x 16))
(defop sig-so "0100" "0100" :r1w2 (i432-sig x 16))
(defop add-so "0010" "0110" :r12w3 (in-range (+ x y) 0 65535 2))
(defop sub-so "0010" "1110" :r12w3 (in-range (- (wrap 16 y) (wrap 16 x)) 0 65535 2))
(defop inc-so "0100" "1100" :r1w2 (in-range (+ x 1) 0 65535 2))
(defop dec-so "0100" "0010" :r1w2 (in-range (- (wrap 16 x) 1) 0 65535 2))
(defop mul-so "0010" "0001" :r12w3 (in-range (* x y) 0 65535 2))
(defop div-so "0010" "1001" :r12w3 (nonzero x 2 (floor y x)))
(defop rem-so "0010" "0101" :r12w3 (nonzero x 2 (mod y x)))
(defop eql-so "111101" "000" :r12w3 (bool (= x y)))
(defop neq-so "111101" "100" :r12w3 (bool (/= x y)))
(defop eqz-so "100001" "00" :r1w2 (bool (= x 0)))
(defop nez-so "100001" "10" :r1w2 (bool (/= x 0)))
(defop lss-so "111101" "010" :r12w3 (bool (< x y)))
(defop leq-so "111101" "110" :r12w3 (bool (<= x y)))
(defop cvt-so-i "010001" "00" :r1w2 x)

;;; ---- short integer (db) ----------------------------------------------------------------------
(defop add-si "0010" "1101" :r12w3 (wrap 16 (in-range (+ (i-s16 x) (i-s16 y)) -32768 32767 2)))
(defop sub-si "0010" "0011" :r12w3 (wrap 16 (in-range (- (i-s16 y) (i-s16 x)) -32768 32767 2)))
(defop inc-si "0100" "1010" :r1w2 (wrap 16 (in-range (+ (i-s16 x) 1) -32768 32767 2)))
(defop dec-si "0100" "0110" :r1w2 (wrap 16 (in-range (- (i-s16 x) 1) -32768 32767 2)))
(defop neg-si "0100" "1110" :r1w2 (wrap 16 (in-range (- (i-s16 x)) -32768 32767 2)))
(defop mul-si "0010" "01011" :r12w3 (wrap 16 (in-range (* (i-s16 x) (i-s16 y)) -32768 32767 2)))
(defop div-si "0010" "11011" :r12w3
  (nonzero x 2 (wrap 16 (in-range (truncate (i-s16 y) (i-s16 x)) -32768 32767 2))))
(defop rem-si "0010" "00111" :r12w3 (nonzero x 2 (wrap 16 (rem (i-s16 y) (i-s16 x)))))
(defop lss-si "111101" "001" :r12w3 (bool (< (i-s16 x) (i-s16 y))))
(defop leq-si "111101" "101" :r12w3 (bool (<= (i-s16 x) (i-s16 y))))
(defop pos-si "100001" "01" :r1w2 (bool (> (i-s16 x) 0)))
(defop ntv-si "100001" "011" :r1w2 (bool (< (i-s16 x) 0)))
(defop mir-si "110011" nil :r12w3
  (let ((v (i-s16 y)))
    (cond ((< v (i-s16 (bit-field x 0 16))) (fail :underflow 2))
          ((> v (i-s16 (bit-field x 16 16))) (fail :overflow 2))
          (t (wrap 16 v)))))
(defop cvt-si-i "010001" "010" :r1w2 (wrap 32 (i-s16 x)))

;;; ---- ordinal (w) -----------------------------------------------------------------------------
(defop mov-o "1100" "000" :r1w2 x)
(defop zro-o "110110" "00" :w1 0)
(defop one-o "110110" "010" :w1 1)
(defop sav-o "110110" "110" :sav x)
(defop and-o "1010" "000" :r12w3 (logand x y))
(defop ior-o "1010" "0100" :r12w3 (logior x y))
(defop xor-o "1010" "1100" :r12w3 (logxor x y))
(defop eqv-o "1010" "0010" :r12w3 (wrap 32 (lognot (logxor x y))))
(defop not-o "1100" "100" :r1w2 (wrap 32 (lognot x)))
(defop ext-o "100011" "00" :r12w3 (i432-extract y x 32))
(defop ins-o "100011" "10" :r123w3 (i432-insert z y x 32))
(defop sig-o "101001" "00" :r1w2 (i432-sig x 32))
(defop add-o "1010" "1010" :r12w3 (in-range (+ x y) 0 #xFFFFFFFF 4))
(defop sub-o "1010" "0110" :r12w3 (in-range (- (wrap 32 y) (wrap 32 x)) 0 #xFFFFFFFF 4))
(defop inc-o "1100" "010" :r1w2 (in-range (+ x 1) 0 #xFFFFFFFF 4))
(defop dec-o "1100" "0110" :r1w2 (in-range (- (wrap 32 x) 1) 0 #xFFFFFFFF 4))
(defop mul-o "1010" "1110" :r12w3 (in-range (* x y) 0 #xFFFFFFFF 4))
(defop div-o "1010" "0001" :r12w3 (nonzero x 4 (floor y x)))
(defop rem-o "1010" "1001" :r12w3 (nonzero x 4 (mod y x)))
(defop idx-o "1010" "0101" :r12w3 (fail :refused #b1010))
(defop eql-o "001011" "000" :r12w3 (bool (= x y)))
(defop neq-o "001011" "100" :r12w3 (bool (/= x y)))
(defop eqz-o "001001" "000" :r1w2 (bool (= x 0)))
(defop nez-o "001001" "100" :r1w2 (bool (/= x 0)))
(defop lss-o "001011" "010" :r12w3 (bool (< x y)))
(defop leq-o "001011" "110" :r12w3 (bool (<= x y)))
;; CVT O I and CVT I O, ID 88: an ordinal of 2^31 or more is no integer, a negative integer no ordinal
(defop cvt-o-i "1100" "1110" :r1w2 (if (= (bit-at x 31) 1) (fail :overflow 4) x))

;;; ---- integer (w) -----------------------------------------------------------------------------
(defop add-i "1010" "1101" :r12w3 (wrap 32 (in-range (+ (i-s32 x) (i-s32 y)) -2147483648 2147483647 4)))
(defop sub-i "1010" "0011" :r12w3 (wrap 32 (in-range (- (i-s32 y) (i-s32 x)) -2147483648 2147483647 4)))
(defop inc-i "1100" "0001" :r1w2 (wrap 32 (in-range (+ (i-s32 x) 1) -2147483648 2147483647 4)))
(defop dec-i "1100" "1001" :r1w2 (wrap 32 (in-range (- (i-s32 x) 1) -2147483648 2147483647 4)))
(defop neg-i "1100" "0101" :r1w2 (wrap 32 (in-range (- (i-s32 x)) -2147483648 2147483647 4)))
(defop mul-i "1010" "1011" :r12w3 (wrap 32 (in-range (* (i-s32 x) (i-s32 y)) -2147483648 2147483647 4)))
(defop div-i "1010" "0111" :r12w3
  (nonzero x 4 (wrap 32 (in-range (truncate (i-s32 y) (i-s32 x)) -2147483648 2147483647 4))))
(defop rem-i "1010" "1111" :r12w3 (nonzero x 4 (wrap 32 (rem (i-s32 y) (i-s32 x)))))
(defop lss-i "001011" "001" :r12w3 (bool (< (i-s32 x) (i-s32 y))))
(defop leq-i "001011" "101" :r12w3 (bool (<= (i-s32 x) (i-s32 y))))
(defop pos-i "001001" "010" :r1w2 (bool (> (i-s32 x) 0)))
(defop ntv-i "001001" "110" :r1w2 (bool (< (i-s32 x) 0)))
(defop mir-i "111011" nil :r12w3
  (let ((v (i-s32 y)))
    (cond ((< v (i-s32 (bit-field x 0 32))) (fail :underflow 4))
          ((> v (i-s32 (bit-field x 32 32))) (fail :overflow 4))
          (t (wrap 32 v)))))
(defop cvt-i-c "001001" "001" :r1w2 (in-range (i-s32 x) 0 255 1))
(defop cvt-i-so "101001" "10" :r1w2 (in-range (i-s32 x) 0 65535 2))
(defop cvt-i-si "101001" "01" :r1w2 (wrap 16 (in-range (i-s32 x) -32768 32767 2)))

;;; ---- the branches ([I432-GDP] 10-65) -----------------------------------------------------------
(defop br "100110" nil :br (branch-to (gdp-target cpu)) 0)
(defop br-t "1000" "0" :br1 (when (= (bit-at x 0) 1) (branch-to (gdp-target cpu))) 0)
(defop br-f "1000" "1" :br1 (when (= (bit-at x 0) 0) (branch-to (gdp-target cpu))) 0)
(defop br-ind "0000" "0010" :r1 (branch-to x) 0)
(defop brk "111111" nil :none (fail :breakpoint 0))
