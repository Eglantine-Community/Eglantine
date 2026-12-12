;;;; rdnum.lisp - the reader's numbers: integers to 512 bits, decimal floats rounded exactly
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; btil reads an integer into its 512-bit integers (tools/btil/src/ival.c) and a float with strtof or
;;;; strtod, which round the decimal value to the nearest float, ties to even (C99 7.20.1.3, with IEEE
;;;; 754's round to nearest). Here both are exact arithmetic on unsigned numbers of 32-bit limbs, in a
;;;; few scratch numbers: a float D * 10^E is the integer quotient of NUM * 2^-e by DEN (NUM and DEN
;;;; integers), with e chosen so that the quotient has the float's precision, and the remainder rounds
;;;; it [IEEE754] 4.3.1.

(in-package :ctil)

(defconstant +bn-limbs+ 128
  "limbs of a scratch number: 4096 bits. A float of more digits than its rounding fits in them (above
   1000) is refused: +rd-full+, +rd-cap-float+")
(defconstant +bn-num+ 0)
(defconstant +bn-den+ 1)
(defconstant +bn-n2+ 2 "the dividend, then the remainder")
(defconstant +bn-d2+ 3)
(defconstant +bn-t+ 4)
(defconstant +bn-count+ 5)
(defconstant +bn-all+ 640 "the limbs of all the scratch numbers: +bn-count+ * +bn-limbs+")

(defstore bns *bns*
  (full)
  (len +bn-count+)                                  ; limbs in use, the top one not zero
  (limb +bn-all+))

(defmacro bns (slot &optional (index nil index-p))
  (let ((reader (intern (format nil "BNS-~A" slot) :ctil)))
    (if index-p `(aref (,reader *bns*) ,index) `(,reader *bns*))))

(defun bn-limb (x i)
  "limb I of scratch number X, 0 above its length"
  (declare (type u32 x i))
  (if (< i (bns len x)) (bns limb (+ (* x +bn-limbs+) i)) 0))

(defun bn-trim (x)
  "X's length without its top zero limbs"
  (declare (type u32 x))
  (let ((n (bns len x)))
    (declare (type u32 n))
    (loop while (and (> n 0) (= (bns limb (+ (* x +bn-limbs+) (- n 1))) 0))
          do (setq n (- n 1)))
    (setf (bns len x) n)
    0))

(defun bn-set (x v)
  "X = V, a 32-bit number"
  (declare (type u32 x v))
  (setf (bns limb (* x +bn-limbs+)) v (bns len x) 1)
  (bn-trim x))

(defun bn-copy (dst src)
  (declare (type u32 dst src))
  (dotimes (i (bns len src))
    (setf (bns limb (+ (* dst +bn-limbs+) i)) (bns limb (+ (* src +bn-limbs+) i))))
  (setf (bns len dst) (bns len src))
  0)

(defun bn-mul-add (x m a)
  "X = X * M + A, M and A 32-bit numbers; FULL when X has no room"
  (declare (type u32 x m a))
  (let ((carry a) (n (bns len x)))
    (declare (type u64 carry) (type u32 n))
    (dotimes (i n)
      (let ((p (+ (* (bns limb (+ (* x +bn-limbs+) i)) m) carry)))
        (declare (type u64 p))
        (setf (bns limb (+ (* x +bn-limbs+) i)) (logand p #xFFFFFFFF)
              carry (ash p -32))))
    (when (> carry 0)
      (cond ((>= n +bn-limbs+) (setf (bns full) 1))
            (t (setf (bns limb (+ (* x +bn-limbs+) n)) carry (bns len x) (+ n 1)))))
    0))

(defun bn-bitlen (x)
  "the bits of X: 0 for 0"
  (declare (type u32 x))
  (let ((n (bns len x)))
    (declare (type u32 n))
    (if (= n 0)
        0
        (let ((top (bns limb (+ (* x +bn-limbs+) (- n 1)))) (k 0))
          (declare (type u32 top k))
          (loop while (> top 0) do (setq top (ash top -1) k (+ k 1)))
          (+ (* 32 (- n 1)) k)))))

(defun bn-shl (dst src k)
  "DST = SRC * 2^K, DST not SRC; FULL when DST has no room"
  (declare (type u32 dst src k))
  (let* ((words (ash k -5)) (bits (logand k 31)) (n (bns len src)) (m (+ n words 1)))
    (declare (type u32 words bits n m))
    (cond ((> m +bn-limbs+) (setf (bns full) 1 (bns len dst) 0))
          (t (dotimes (i m) (setf (bns limb (+ (* dst +bn-limbs+) i)) 0))
             (dotimes (i n)
               (let ((v (ash (bn-limb src i) bits)))
                 (declare (type u64 v))
                 (setf (bns limb (+ (* dst +bn-limbs+) i words))
                       (logior (bns limb (+ (* dst +bn-limbs+) i words)) (logand v #xFFFFFFFF))
                       (bns limb (+ (* dst +bn-limbs+) i words 1)) (ash v -32))))
             (setf (bns len dst) m)
             (bn-trim dst)))
    0))

(defun bn-shr1 (x)
  "X = X / 2, rounded down"
  (declare (type u32 x))
  (dotimes (i (bns len x))
    (setf (bns limb (+ (* x +bn-limbs+) i))
          (logior (ash (bn-limb x i) -1) (logand (ash (bn-limb x (+ i 1)) 31) #xFFFFFFFF))))
  (bn-trim x))

(defun bn-cmp (x y)
  "-1, 0 or 1 as X is below, equal to or above Y"
  (declare (type u32 x y))
  (let ((nx (bns len x)) (ny (bns len y)) (r 0))
    (declare (type u32 nx ny) (type s32 r))
    (cond ((< nx ny) (setq r -1))
          ((> nx ny) (setq r 1))
          (t (let ((i nx))
               (declare (type u32 i))
               (loop while (and (> i 0) (= r 0))
                     do (setq i (- i 1))
                        (let ((a (bn-limb x i)) (b (bn-limb y i)))
                          (declare (type u32 a b))
                          (cond ((< a b) (setq r -1)) ((> a b) (setq r 1))))))))
    r))

(defun bn-sub (x y)
  "X = X - Y, Y not above X"
  (declare (type u32 x y))
  (let ((borrow 0))
    (declare (type u32 borrow))
    (dotimes (i (bns len x))
      (let ((d (- (bn-limb x i) (bn-limb y i) borrow)))
        (declare (type s64 d))
        (cond ((< d 0) (setf (bns limb (+ (* x +bn-limbs+) i)) (+ d #x100000000) borrow 1))
              (t (setf (bns limb (+ (* x +bn-limbs+) i)) d borrow 0)))))
    (bn-trim x)))

(defun bn-divide ()
  "N2 = N2 mod D2, and the quotient, below 2^62 here (a float's precision and 2 bits)"
  (let ((q 0) (s (- (bn-bitlen +bn-n2+) (bn-bitlen +bn-d2+))))
    (declare (type u64 q) (type s32 s))
    (when (>= s 0)
      (bn-shl +bn-t+ +bn-d2+ s)
      (loop while (>= s 0)
            do (setq q (* q 2))
               (when (>= (bn-cmp +bn-n2+ +bn-t+) 0)
                 (bn-sub +bn-n2+ +bn-t+)
                 (setq q (+ q 1)))
               (bn-shr1 +bn-t+)
               (setq s (- s 1))))
    q))

;;; ---- integers -------------------------------------------------------------------------------

(defun rd-digit (c)
  "the value of digit C in radix 36, 99 when C is no digit"
  (declare (type s32 c))
  (cond ((and (>= c 48) (<= c 57)) (- c 48))
        ((and (>= c 65) (<= c 90)) (+ (- c 65) 10))
        ((and (>= c 97) (<= c 122)) (+ (- c 97) 10))
        (t 99)))

(defun rd-parse-int (start end radix line)
  "the integer the pool's bytes START to END write in RADIX (btil's parse_int): its object, or -1 when
   they are not an integer, or -2 when it has more than 511 bits"
  (declare (type u32 start end radix line))
  (let ((i start) (n end) (neg 0) (r 0))
    (declare (type u32 i n neg) (type s32 r))
    (when (and (< i n) (or (= (rds pool i) 43) (= (rds pool i) 45)))
      (setq neg (if (= (rds pool i) 45) 1 0) i (+ i 1)))
    ;; a trailing decimal point: an integer
    (when (and (< i n) (= (rds pool (- n 1)) 46) (= radix 10))
      (setq n (- n 1)))
    (cond ((>= i n) (setq r -1))
          (t (bn-set +bn-num+ 0)
             (setf (bns full) 0)
             ;; every byte a digit first: a long float is no integer that is too large
             (let ((ovf 0))
               (declare (type u32 ovf))
               (loop while (and (< i n) (= r 0))
                     do (let ((d (rd-digit (rds pool i))))
                          (declare (type u32 d))
                          (cond ((>= d radix) (setq r -1))
                                ((= ovf 0)
                                 (bn-mul-add +bn-num+ radix d)
                                 (when (or (= (bns full) 1) (> (bn-bitlen +bn-num+) 511)) (setq ovf 1)))))
                        (setq i (+ i 1)))
               (when (and (= r 0) (= ovf 1)) (setq r -2)))))
    (if (/= r 0) r (rd-int-object neg line))))

(defun rd-int-object (neg line)
  "the object of the integer NUM, negated when NEG is 1: +f-int+ when it fits 64 bits, else +f-big+"
  (declare (type u32 neg line))
  (let ((bits (bn-bitlen +bn-num+)))
    (declare (type u32 bits))
    (cond ((or (< bits 64) (and (= bits 64) (= neg 1) (= (bn-limb +bn-num+ 0) 0)
                                (= (bn-limb +bn-num+ 1) #x80000000)))
           ;; within a signed 64-bit word: -2^63 is the one with 64 bits
           (let* ((mag (logior (bn-limb +bn-num+ 0) (ash (bn-limb +bn-num+ 1) 32)))
                  (o (rd-new +f-int+ 0 0 line)))
             (declare (type u64 mag) (type u32 o))
             (setf (rds iv o) (if (= neg 1) (- 0 mag) mag))
             o))
          (t (let ((at (rds nlimb)) (borrow neg))
               (declare (type u32 at borrow))
               (cond ((> (+ at +rd-big+) +rd-limbs+) (rd-fail +rd-full+ +rd-cap-limbs+))
                     (t ;; 512-bit two's complement: the limbs inverted and 1 added, for a negative one
                        (dotimes (i +rd-big+)
                          (let ((v (if (= neg 1)
                                       (+ (logxor (bn-limb +bn-num+ i) #xFFFFFFFF) borrow)
                                       (bn-limb +bn-num+ i))))
                            (declare (type u64 v))
                            (setf (rds limb (+ at i)) (logand v #xFFFFFFFF)
                                  borrow (if (> v #xFFFFFFFF) 1 0))))
                        (setf (rds nlimb) (+ at +rd-big+))
                        (rd-new +f-big+ at +rd-big+ line))))))))

;;; ---- floats ---------------------------------------------------------------------------------

(defun rd-round-float (neg exp10 double)
  "the IEEE bits of NUM * 10^EXP10 rounded to the nearest float, ties to even: a single float (24
   bits of precision) or, when DOUBLE is 1, a double (53); its sign NEG"
  (declare (type u32 neg double) (type s32 exp10))
  (let* ((p (if (= double 1) 53 24))
         (emin (if (= double 1) -1074 -149))     ; the exponent of the least subnormal
         (bias (if (= double 1) 1023 127))
         (emax (if (= double 1) 2047 255))       ; the biased exponent of infinity
         (sign (if (= neg 1) (if (= double 1) #x8000000000000000 #x80000000) 0))
         (bits sign))
    (declare (type u32 p bias emax) (type s32 emin) (type u64 sign bits))
    (setf (bns full) 0)
    (cond
      ((= (bns len +bn-num+) 0))                  ; zero, with its sign
      ;; far above the range: infinity. NUM is at least 2^(bits-1), above 10^((bits-1)*3/10)
      ((> (+ exp10 (floor (* (- (bn-bitlen +bn-num+) 1) 3) 10)) 400)
       (setq bits (logior sign (ash emax (- p 1)))))
      ;; far below the least subnormal: zero. NUM is below 2^(32*limbs), below 10^(10*limbs)
      ((< (+ exp10 (* 10 (bns len +bn-num+))) -400))
      (t
       ;; NUM * 10^max(E,0) over DEN = 10^max(-E,0)
       (dotimes (i (if (> exp10 0) exp10 0)) (bn-mul-add +bn-num+ 10 0))
       (bn-set +bn-den+ 1)
       (dotimes (i (if (< exp10 0) (- 0 exp10) 0)) (bn-mul-add +bn-den+ 10 0))
       (let ((e (- (bn-bitlen +bn-num+) (bn-bitlen +bn-den+) p)) (q 0) (more 1))
         (declare (type s32 e) (type u64 q) (type u32 more))
         (when (< e emin) (setq e emin))
         ;; Q = floor(NUM * 2^-e / DEN) below 2^p; the estimate of e is low by 1 at most
         (loop while (= more 1)
               do (cond ((<= e 0) (bn-shl +bn-n2+ +bn-num+ (- 0 e)) (bn-copy +bn-d2+ +bn-den+))
                        (t (bn-copy +bn-n2+ +bn-num+) (bn-shl +bn-d2+ +bn-den+ e)))
                  (setq q (bn-divide))
                  (if (>= q (ash 1 p)) (setq e (+ e 1)) (setq more 0)))
         ;; the remainder rounds: twice it against the divisor
         (bn-shl +bn-t+ +bn-n2+ 1)
         (let ((c (bn-cmp +bn-t+ +bn-d2+)))
           (declare (type s32 c))
           (when (or (> c 0) (and (= c 0) (= (logand q 1) 1)))
             (setq q (+ q 1))))
         (when (= q (ash 1 p)) (setq q (ash 1 (- p 1)) e (+ e 1)))
         (cond ((< q (ash 1 (- p 1)))             ; subnormal, at the least exponent
                (setq bits (logior sign q)))
               (t (let ((biased (+ e (- p 1) bias)))
                    (declare (type s32 biased))
                    (setq bits (if (>= biased emax)
                                   (logior sign (ash emax (- p 1)))
                                   (logior sign (ash biased (- p 1)) (- q (ash 1 (- p 1))))))))))))
    bits))

(defun rd-parse-float (start end line)
  "the float the pool's bytes START to END write (btil's parse_float): [sign] digits [. digits]
   [marker [sign] digits], a digit somewhere and a fraction digit or an exponent; markers E, S and F
   give a single float, D and L a double. Its object, or -1 when they are not a float"
  (declare (type u32 start end line))
  (let ((i start) (neg 0) (digits 0) (frac 0) (dot 0) (expo 0) (eneg 0) (e 0) (double 0) (ok 1))
    (declare (type u32 i neg digits frac dot expo eneg double ok) (type s32 e))
    (bn-set +bn-num+ 0)
    (setf (bns full) 0)
    (when (and (< i end) (or (= (rds pool i) 43) (= (rds pool i) 45)))
      (setq neg (if (= (rds pool i) 45) 1 0) i (+ i 1)))
    (loop while (and (< i end) (>= (rds pool i) 48) (<= (rds pool i) 57))
          do (bn-mul-add +bn-num+ 10 (- (rds pool i) 48)) (setq digits (+ digits 1) i (+ i 1)))
    (when (and (< i end) (= (rds pool i) 46))
      (setq i (+ i 1))
      (loop while (and (< i end) (>= (rds pool i) 48) (<= (rds pool i) 57))
            do (bn-mul-add +bn-num+ 10 (- (rds pool i) 48)) (setq frac (+ frac 1) i (+ i 1)))
      (setq digits (+ digits frac) dot (if (> frac 0) 1 0)))
    (when (= digits 0) (setq ok 0))
    (when (and (= ok 1) (< i end)
               (let ((c (rds pool i))) (or (= c 69) (= c 83) (= c 70) (= c 68) (= c 76))))
      (setq double (if (or (= (rds pool i) 68) (= (rds pool i) 76)) 1 0) i (+ i 1))
      (when (and (< i end) (or (= (rds pool i) 43) (= (rds pool i) 45)))
        (setq eneg (if (= (rds pool i) 45) 1 0) i (+ i 1)))
      (if (or (>= i end) (< (rds pool i) 48) (> (rds pool i) 57))
          (setq ok 0)
          (loop while (and (< i end) (>= (rds pool i) 48) (<= (rds pool i) 57))
                do (when (< e 100000) (setq e (+ (* e 10) (- (rds pool i) 48))))
                   (setq i (+ i 1))))
      (setq expo 1))
    (when (or (/= i end) (and (= dot 0) (= expo 0))) (setq ok 0))
    (cond ((= ok 0) -1)
          ((= (bns full) 1) (rd-fail +rd-full+ +rd-cap-float+) -1)
          (t (let ((bits (rd-round-float neg (- (if (= eneg 1) (- 0 e) e) frac) double)))
               (declare (type u64 bits))
               (cond ((= (bns full) 1) (rd-fail +rd-full+ +rd-cap-float+) -1)
                     (t (let ((o (rd-new +f-float+ 0 0 line)))
                          (declare (type u32 o))
                          (setf (rds iv o) (if (>= bits #x8000000000000000) (- bits #x10000000000000000) bits)
                                (rds mark o) double)
                          o))))))))
