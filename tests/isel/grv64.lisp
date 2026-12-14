;;;; grv64.lisp - 64-bit integer and IEEE binary64 float kinds in grv (src/isel/grv.lisp, grvexp.lisp, grvrun.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Checks:
;;;;   1. Exact constant folding (GRV-FOLD64) of all i64 and f64 kinds against hand-computed IEEE 754 binary64
;;;;      and 64-bit integer bit patterns.
;;;;   2. 64-bit algebraic rules (identities and nested pack64/sext64/zext64 rules).
;;;;   3. The binary64 expansions in grvexp.lisp (fmad64, fsub64, fne64, fmin64, fmax64) against GRV-FOLD64 on
;;;;      IEEE 754 binary64 special operands (zeros, subnormals, extremes, infinities, qNaN, sNaN) and random pairs.
;;;;   4. Eight-lane execution in grvrun (GRVRUN-WAVE): 64-bit integer and f64 arithmetic carried across γ and θ,
;;;;      and compute memory load, store, atomic-add, atomic-and and atomic-or.

(in-package :isel)

(defun g64-say (what v)
  (declare (type string what) (type u32 v))
  (host-write-string what)
  (host-write-udec v)
  (host-newline))

(defmacro g64-case (name expr want)
  `(let ((x ,expr))
     (declare (type u32 x))
     (g64-say ,(format nil "~A: " name)
              (if (and (grv-const-p x) (= (grv-imm64-of x) ,want)) 1 0))))

(defun g64-test-fold ()
  (grv-reset)
  ;; i64 conversions and packing
  (g64-case "sext64(-1)" (grv "sext64" (grv "const" :imm #xFFFFFFFF)) #xFFFFFFFFFFFFFFFF)
  (g64-case "zext64(-1)" (grv "zext64" (grv "const" :imm #xFFFFFFFF)) #x00000000FFFFFFFF)
  (g64-case "pack64(lo, hi)" (grv "pack64" (grv "const" :imm #x12345678) (grv "const" :imm #x9ABCDEF0)) #x9ABCDEF012345678)
  (g64-case "trunc64" (grv "trunc64" (grv-const64 #x9ABCDEF012345678)) #x12345678)
  (g64-case "hi64" (grv "hi64" (grv-const64 #x9ABCDEF012345678)) #x9ABCDEF0)
  ;; i64 arithmetic, shifts, compares
  (g64-case "add64 carry" (grv "add64" (grv-const64 #xFFFFFFFF) (grv-const64 1)) #x100000000)
  (g64-case "sub64 borrow" (grv "sub64" (grv-const64 0) (grv-const64 1)) #xFFFFFFFFFFFFFFFF)
  (g64-case "mul64 wide" (grv "mul64" (grv-const64 #x100000001) (grv-const64 #x100000001)) #x0000000200000001)
  (g64-case "shl64 by 32" (grv "shl64" (grv-const64 #x1234) (grv "const" :imm 32)) #x0000123400000000)
  (g64-case "shr64 by 32" (grv "shr64" (grv-const64 #xFFFFFFFF00000000) (grv "const" :imm 32)) #xFFFFFFFF)
  (g64-case "asr64 by 32" (grv "asr64" (grv-const64 #xFFFFFFFF00000000) (grv "const" :imm 32)) #xFFFFFFFFFFFFFFFF)
  (g64-case "udiv64" (grv "udiv64" (grv-const64 #x100000000) (grv-const64 3)) #x55555555)
  (g64-case "sdiv64 neg" (grv "sdiv64" (grv-const64 #xFFFFFFFFFFFFFFF6) (grv-const64 3)) #xFFFFFFFFFFFFFFFD)
  (g64-case "slt64(-1 < 1)" (grv "slt64" (grv-const64 #xFFFFFFFFFFFFFFFF) (grv-const64 1)) 1)
  (g64-case "ult64(-1 < 1)" (grv "ult64" (grv-const64 #xFFFFFFFFFFFFFFFF) (grv-const64 1)) 0)
  ;; f64 arithmetic (IEEE 754 binary64 bit patterns)
  (g64-case "fadd64(1, 2) = 3" (grv "fadd64" (grv-const64 #x3FF0000000000000) (grv-const64 #x4000000000000000)) #x4008000000000000)
  (g64-case "fsub64(3, 1.5) = 1.5" (grv "fsub64" (grv-const64 #x4008000000000000) (grv-const64 #x3FF8000000000000)) #x3FF8000000000000)
  (g64-case "fmul64(1.5, 2) = 3" (grv "fmul64" (grv-const64 #x3FF8000000000000) (grv-const64 #x4000000000000000)) #x4008000000000000)
  ;; (1 + 2^-27)^2 - (1 + 2^-26): 0 when product rounds first (fmad64), 2^-54 fused (ffma64)
  (g64-case "fmad64 two roundings = 0"
            (grv "fmad64" (grv-const64 #x3FF0000002000000) (grv-const64 #x3FF0000002000000) (grv-const64 #xBFF0000004000000))
            0)
  (g64-case "ffma64 one rounding = 2^-54"
            (grv "ffma64" (grv-const64 #x3FF0000002000000) (grv-const64 #x3FF0000002000000) (grv-const64 #xBFF0000004000000))
            #x3C90000000000000)
  (g64-case "fdiv64(1, 4) = 0.25" (grv "fdiv64" (grv-const64 #x3FF0000000000000) (grv-const64 #x4010000000000000)) #x3FD0000000000000)
  (g64-case "fsqrt64(4) = 2" (grv "fsqrt64" (grv-const64 #x4010000000000000)) #x4000000000000000)
  (g64-case "ffloor64(-1.5) = -2" (grv "ffloor64" (grv-const64 #xBFF8000000000000)) #xC000000000000000)
  (g64-case "ftrunc64(-1.5) = -1" (grv "ftrunc64" (grv-const64 #xBFF8000000000000)) #xBFF0000000000000)
  (g64-case "fround64(2.5) = 2" (grv "fround64" (grv-const64 #x4004000000000000)) #x4000000000000000)
  (g64-case "fmin64(NaN, 2) = 2" (grv "fmin64" (grv-const64 #x7FF8000000000000) (grv-const64 #x4000000000000000)) #x4000000000000000)
  (g64-case "fmax64(1, 2) = 2" (grv "fmax64" (grv-const64 #x3FF0000000000000) (grv-const64 #x4000000000000000)) #x4000000000000000)
  (g64-case "flt64(NaN, 1) = 0" (grv "flt64" (grv-const64 #x7FF8000000000000) (grv-const64 #x3FF0000000000000)) 0)
  (g64-case "feq64(-0, +0) = 1" (grv "feq64" (grv-const64 #x8000000000000000) (grv-const64 0)) 1)
  (g64-case "fne64(NaN, 1) = 0" (grv "fne64" (grv-const64 #x7FF8000000000000) (grv-const64 #x3FF0000000000000)) 0)
  ;; conversions (including GS depth range 0..2^32-1)
  (g64-case "f2d(1.5f)" (grv "f2d" (grv "const" :imm #x3FC00000)) #x3FF8000000000000)
  (g64-case "d2f(1.5d)" (grv "d2f" (grv-const64 #x3FF8000000000000)) #x3FC00000)
  (g64-case "i2d(-1)" (grv "i2d" (grv "const" :imm #xFFFFFFFF)) #xBFF0000000000000)
  (g64-case "u2d(2^32-1)" (grv "u2d" (grv "const" :imm #xFFFFFFFF)) #x41EFFFFFFFE00000)
  (g64-case "i64-to-d(2^32-1)" (grv "i64-to-d" (grv-const64 #xFFFFFFFF)) #x41EFFFFFFFE00000)
  (g64-case "d2i64(2^32-1)" (grv "d2i64" (grv-const64 #x41EFFFFFFFE00000)) #xFFFFFFFF)
  (g64-case "d2i64(-1.5)" (grv "d2i64" (grv-const64 #xBFF8000000000000)) #xFFFFFFFFFFFFFFFF)
  (g64-case "d2i(-1.5)" (grv "d2i" (grv-const64 #xBFF8000000000000)) #xFFFFFFFF)
  (g64-case "i64-to-f(2^32)" (grv "i64-to-f" (grv-const64 #x100000000)) #x4F800000)
  (g64-case "f2i64(-2.0f)" (grv "f2i64" (grv "const" :imm #xC0000000)) #xFFFFFFFFFFFFFFFE)
  nil)

(defun g64-test-rules ()
  (grv-reset)
  (let* ((a (grv "param" :imm 0)) (b (grv "param" :imm 1))
         (x (grv "sext64" a)) (y (grv "zext64" b)) (p (grv "pack64" a b))
         (z (grv-const64 0)) (o (grv-const64 1)) (ones (grv-const64 #xFFFFFFFFFFFFFFFF)))
    (declare (type u32 a b x y p z o ones))
    (g64-say "rules64: add64(x,0)=x, mul64(x,1)=x, and64(x,~0)=x: "
             (if (and (= (grv "add64" x z) x) (= (grv "mul64" x o) x) (= (grv "and64" x ones) x)) 1 0))
    (g64-say "rules64: mul64(x,0)=0, and64(x,0)=0: "
             (if (and (= (grv "mul64" x z) z) (= (grv "and64" x z) z)) 1 0))
    (g64-say "rules64: trunc64(sext64(a))=a, trunc64(zext64(b))=b: "
             (if (and (= (grv "trunc64" x) a) (= (grv "trunc64" y) b)) 1 0))
    (g64-say "rules64: trunc64(pack64(a,b))=a, hi64(pack64(a,b))=b, hi64(zext64(b))=0: "
             (if (and (= (grv "trunc64" p) a) (= (grv "hi64" p) b)
                      (grv-const-p (grv "hi64" y)) (= (grv-imm-of (grv "hi64" y)) 0))
                 1 0)))
  nil)

;;; ---- f64 expansions against GRV-FOLD64

(declaim (type (simple-array u64 (16)) *g64-special*)
         (type u64 *g64-seed*))
(defparameter *g64-special*
  (make-array 16 :element-type 'u64
              :initial-contents '(0 #x8000000000000000 1 #x8000000000000001 #x000FFFFFFFFFFFFF #x0010000000000000
                                  #x3FF0000000000000 #xBFF0000000000000 #x3FF8000000000000 #x4000000000000000
                                  #x7FEFFFFFFFFFFFFF #xFFEFFFFFFFFFFFFF #x7FF0000000000000 #xFFF0000000000000
                                  #x7FF8000000000000 #x7FF0000000000001)))
(defparameter *g64-seed* #x9E3779B97F4A7C15)

(defun g64-rnd ()
  (setq *g64-seed* (wrap 64 (+ (* *g64-seed* 6364136223846793005) 1442695040888963407)))
  *g64-seed*)

(defun g64-exp-check (name kind n)
  (declare (type string name) (type u32 kind n))
  (let ((cases 0) (bad 0))
    (declare (type u32 cases bad))
    (flet ((one (a b c)
             (declare (type u64 a b c))
             (when (> *grv-n* 50000) (grv-reset))
             (let* ((x (grv-expand kind (grv-const64 a) (grv-const64 b) (grv-const64 c)))
                    (want (grv-fold64 kind a b c)))
               (declare (type u32 x) (type u64 want))
               (setq cases (+ cases 1))
               (unless (and (= *grv-fold-ok* 1) (grv-const-p x) (= (grv-imm64-of x) want))
                 (setq bad (+ bad 1))))))
      (dotimes (i 16)
        (dotimes (j 16)
          (one (aref *g64-special* i) (aref *g64-special* j) (if (= n 3) (aref *g64-special* (mod (+ i j) 16)) 0))))
      (dotimes (i 100) (one (g64-rnd) (g64-rnd) (if (= n 3) (g64-rnd) 0))))
    (host-write-string "exp64 ") (host-write-string name)
    (host-write-string ": cases ") (host-write-udec cases)
    (host-write-string ", differ ") (host-write-udec bad)
    (host-newline)))

(defun g64-test-exp ()
  (grv-reset)
  (g64-exp-check "fmad64" (grv-kind "fmad64") 3)
  (g64-exp-check "fsub64" (grv-kind "fsub64") 2)
  (g64-exp-check "fne64" (grv-kind "fne64") 2)
  (g64-exp-check "fmin64" (grv-kind "fmin64") 2)
  (g64-exp-check "fmax64" (grv-kind "fmax64") 2)
  nil)

;;; ---- 64-bit & compute memory run on grvrun

(declaim (type (simple-array u32 (8192)) *g64-frame*)
         (type (simple-array u32 (4096)) *g64-banks*)
         (type (simple-array u32 (64)) *g64-mem*))
(defvar *g64-frame* (make-array 8192 :element-type 'u32 :initial-element 0))
(defvar *g64-banks* (make-array 4096 :element-type 'u32 :initial-element 0))
(defvar *g64-mem* (make-array 64 :element-type 'u32 :initial-element 0))

(defun grvrun-load (binding addr)
  (declare (type u32 binding addr) (ignorable binding))
  (aref *g64-mem* (logand (ash addr -2) 63)))

(defun grvrun-store (binding addr val)
  (declare (type u32 binding addr val) (ignorable binding))
  (setf (aref *g64-mem* (logand (ash addr -2) 63)) val)
  nil)

(defun grvrun-atomic (op binding addr val)
  (declare (type u32 op binding addr val) (ignorable binding))
  (let* ((idx (logand (ash addr -2) 63)) (old (aref *g64-mem* idx))
         (nv (cond ((= op 0) (wrap 32 (+ old val)))
                   ((= op 1) (logand old val))
                   (t (logior old val)))))
    (declare (type u32 idx old nv))
    (setf (aref *g64-mem* idx) nv)
    old))

(defun g64-test-run ()
  ;; Compute graph: lane l computes z(l) = floor(z0 + (l * (z1 - z0)) / 7) in f64 (GS depth style),
  ;; stores z(l) to word l, and atomically ANDs/ORs bit l into word 16, and atomic-adds l+1 into word 17.
  (grv-reset)
  (let* ((s0 (grv "state0" :imm 0))
         (l (grv "local-id" :imm 0))
         (z0 (grv "i64-to-d" (grv "zext64" (grv "param" :imm 0))))
         (z1 (grv "i64-to-d" (grv "zext64" (grv "param" :imm 1))))
         (dl (grv "i64-to-d" (grv "zext64" l)))
         (dn (grv "i64-to-d" (grv-const64 7)))
         (zf (grv "fadd64" z0 (grv "fdiv64" (grv "fmul64" dl (grv "fsub64" z1 z0)) dn)))
         (zi (grv "trunc64" (grv "d2i64" (grv "ffloor64" zf))))
         (s1 (grv "store" s0 (grv "shl" l (grv "const" :imm 2)) zi :imm 0))
         ;; atomic AND clears bits 8..15 of word 16, atomic OR sets bit l
         (a1 (progn (grv-stage 0 s1) (grv-atomic-and 0 1 (grv "const" :imm 64) (grv "const" :imm #xFFFF00FF))))
         (a2 (progn (grv-stage 0 (grv-out a1 1 +grv-state+))
                    (grv-atomic-or 0 1 (grv "const" :imm 64) (grv "shl" (grv "const" :imm 1) l))))
         ;; atomic ADD sums l+1 across all 8 lanes into word 17 -> 36
         (a3 (progn (grv-stage 0 (grv-out a2 1 +grv-state+))
                    (grv-atomic-add 0 1 (grv "const" :imm 68) (grv "add" l (grv "const" :imm 1))))))
    (declare (type u32 s0 l z0 z1 dl dn zf zi s1 a1 a2 a3))
    (grv-root (grv-out a3 1 +grv-state+))
    (grvrun-prepare)
    (dotimes (i 64) (setf (aref *g64-mem* i) 0))
    (setf (aref *g64-mem* 16) #xABCDFF00)
    (setf (aref *g64-frame* +gf-ctl+) 255
          (aref *g64-frame* +gf-param+) #x00001000
          (aref *g64-frame* (+ +gf-param+ 1)) #xF0001000)
    (let ((why (grvrun-wave *g64-frame* *g64-banks* 0 0 0 0)) (ok 1))
      (declare (type u32 why ok))
      (dotimes (lane 8)
        (let* ((d0 (float #x00001000 1.0d0)) (d1 (float #xF0001000 1.0d0))
               (want (wrap 32 (floor (+ d0 (/ (* (float lane 1.0d0) (- d1 d0)) 7.0d0))))))
          (declare (type u32 want))
          (unless (= (aref *g64-mem* lane) want) (setq ok 0))))
      (g64-say "run64: why " why)
      (g64-say "run64: 8 lanes f64 depth exact: " ok)
      (g64-say "run64: atomic-and/or word 16 exact: " (if (= (aref *g64-mem* 16) #xABCD00FF) 1 0))
      (g64-say "run64: atomic-add word 17 = 36: " (if (= (aref *g64-mem* 17) 36) 1 0))))
  nil)

(defun g64-test-divrem64 ()
  (let ((vals (make-array 12 :element-type 'u64 :initial-contents
                          (list 0 1 2 7 #x7FFFFFFF #x80000000
                                #x100000007 #x123456789ABCDEF0
                                #x8000000000000000 #x8000000000000001
                                #xFFFFFFFFFFFFFFFE #xFFFFFFFFFFFFFFFF)))
        (divs (make-array 10 :element-type 'u64 :initial-contents
                          (list 1 2 3 8 #x80000000 #x100000007
                                #x4000000000000000 #x8000000000000000
                                #xFFFFFFFFFFFFFFFD #xFFFFFFFFFFFFFFFF))))
    (dolist (pair (list (cons "udiv64" (grv-kind "udiv64"))
                        (cons "urem64" (grv-kind "urem64"))
                        (cons "sdiv64" (grv-kind "sdiv64"))
                        (cons "srem64" (grv-kind "srem64"))))
      (let ((name (car pair)) (k (cdr pair)) (cases 0) (bad 0))
        (declare (type u32 k cases bad))
        (flet ((chk (a b)
                 (declare (type u64 a b))
                 (let ((want (grv-fold64 k a b 0)))
                   (declare (type u64 want))
                   (when (= *grv-fold-ok* 1)
                     (when (> *grv-n* 50000) (grv-reset))
                     (let ((x (grv-expand k (grv-const64 a) (grv-const64 b) 0)))
                       (declare (type u32 x))
                       (setq cases (+ cases 1))
                       (unless (and (grv-const-p x) (= (grv-imm64-of x) want))
                         (setq bad (+ bad 1))))))))
          (grv-reset)
          (dotimes (i 12)
            (dotimes (j 10)
              (chk (aref vals i) (aref divs j))))
          (dotimes (i 80)
            (let ((a (g64-rnd)) (b (g64-rnd)))
              (declare (type u64 a b))
              (when (/= b 0) (chk a b)))))
        (host-write-string "exp64 ") (host-write-string name)
        (host-write-string ": cases ") (host-write-udec cases)
        (host-write-string ", differ ") (host-write-udec bad)
        (host-newline))))
  ;; Verify non-constant runtime expansion + constant pow2 fast paths in grvrun across 8 lanes
  (let ((aa (make-array 8 :element-type 'u64 :initial-contents
                        (list 0 17 #x123456789ABCDEF0 #xFFFFFFFFFFFFFFFF
                              #x8000000000000005 #x7FFFFFFFFFFFFFFF
                              #x0000000500000003 #xFFFF000012345678)))
        (bb (make-array 8 :element-type 'u64 :initial-contents
                        (list 3 5 #x100000007 7
                              #xFFFFFFFFFFFFFFFB #x80000000
                              9 #x0001000000000003)))
        (ok 1))
    (declare (type u32 ok))
    (dolist (spec (list (list "udiv64" (grv-kind "udiv64") nil)
                        (list "urem64" (grv-kind "urem64") nil)
                        (list "sdiv64" (grv-kind "sdiv64") nil)
                        (list "srem64" (grv-kind "srem64") nil)
                        (list "udiv64" (grv-kind "udiv64") 8)
                        (list "urem64" (grv-kind "urem64") 8)
                        (list "sdiv64" (grv-kind "sdiv64") 8)
                        (list "srem64" (grv-kind "srem64") 8)
                        (list "udiv64" (grv-kind "udiv64") #x4000000000000000)
                        (list "sdiv64" (grv-kind "sdiv64") #x4000000000000000)))
      (let* ((name (first spec))
             (k (second spec))
             (cdiv (third spec)))
        (declare (type u32 k) (ignorable name))
        (grv-reset)
        (dotimes (l 8)
          (let ((a (aref aa l))
                (b (if cdiv cdiv (aref bb l))))
            (declare (type u64 a b))
            (setf (aref *g64-mem* l) (logand a #xFFFFFFFF)
                  (aref *g64-mem* (+ l 8)) (logand (ash a -32) #xFFFFFFFF)
                  (aref *g64-mem* (+ l 16)) (logand b #xFFFFFFFF)
                  (aref *g64-mem* (+ l 24)) (logand (ash b -32) #xFFFFFFFF))))
        (let* ((s0 (grv "state0" :imm 0))
               (lid (grv "local-id" :imm 0))
               (b0 (grv "shl" lid (grv "const" :imm 2)))
               (al (grv "load" s0 b0 :imm 0))
               (ah (grv "load" s0 (grv "add" b0 (grv "const" :imm 32)) :imm 0))
               (bl (grv "load" s0 (grv "add" b0 (grv "const" :imm 64)) :imm 0))
               (bh (grv "load" s0 (grv "add" b0 (grv "const" :imm 96)) :imm 0))
               (a64 (grv "pack64" al ah))
               (b64 (if cdiv (grv-const64 cdiv) (grv "pack64" bl bh)))
               (res (grv-expand k a64 b64 0))
               (s1 (grv "store" s0 b0 (grv "trunc64" res) :imm 0))
               (s2 (grv "store" s1 (grv "add" b0 (grv "const" :imm 32)) (grv "hi64" res) :imm 0)))
          (declare (type u32 s0 lid b0 al ah bl bh a64 b64 res s1 s2))
          (grv-root s2)
          (grv-dead)
          (grvrun-prepare)
          (fill *g64-frame* 0)
          (setf (aref *g64-frame* +gf-ctl+) 255)
          (unless (= (grvrun-wave *g64-frame* *g64-banks* 0 0 0 0) 0) (setq ok 0))
          (dotimes (l 8)
            (let* ((a (aref aa l))
                   (b (if cdiv cdiv (aref bb l)))
                   (want (grv-fold64 k a b 0))
                   (got (logior (aref *g64-mem* l) (ash (aref *g64-mem* (+ l 8)) 32))))
              (declare (type u64 a b want got))
              (unless (and (= *grv-fold-ok* 1) (= got want))
                (setq ok 0)))))))
    (g64-say "exp64 divrem64 grvrun runtime + pow2 fast paths: " ok))
  nil)

(g64-test-fold)
(g64-test-rules)
(g64-test-exp)
(g64-test-run)
(g64-test-divrem64)
