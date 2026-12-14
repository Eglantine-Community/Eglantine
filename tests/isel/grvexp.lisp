;;;; grvexp.lisp - grv's expansions (src/isel/grvexp.lisp) against GRV-FOLD of their kinds: IEEE's special operands and random ones.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; An expansion made of constants folds to a constant: each is made on every pair of 26 special
;;;; operands (zeros, subnormals, the normal extremes, one, halves, infinities, quiet and signaling NaNs,
;;;; values near a rounding boundary), then on random pairs (all 32 bits random, and random significands
;;;; of exponents near each other: quotients near 1, results near the subnormal range and the overflow),
;;;; and its constant compared with GRV-FOLD of the kind on the same operands. The integer expansions (division,
;;;; popcnt, clz) on edge values and random ones, where the kind is defined. h2f on every 16-bit pattern, f2h at
;;;; halves and the midpoints between them.

(in-package :isel)

(declaim (type (simple-array u32 (26)) *gx-special*))
(defparameter *gx-special*
  (make-array 26 :element-type 'u32
                 :initial-contents '(0 #x80000000 1 #x80000001 #x007FFFFF #x00800000 #x00400000 #x3F800000 #xBF800000
                                     #x3FC00000 #x40000000 #x40400000 #x3F7FFFFF #x7F7FFFFF #xFF7FFFFF #x7F800000
                                     #xFF800000 #x7FC00000 #x7F800001 #xFFC12345 #x437F0000 #x477FFF00 #x4B000000
                                     #x3F000000 #x0DA24260 #x72A3D70A)))

(defvar *gx-seed* 12345)
(defparameter *gx-n* 200 "random cases of each family")
(defun gx-rnd ()
  (setq *gx-seed* (wrap 32 (+ (* *gx-seed* 1664525) 1013904223)))
  *gx-seed*)

(defun gx-value (x)
  "node X's constant, or FFFFFFFFh and a note when it is not one"
  (declare (type u32 x))
  (if (grv-const-p x) (grv-imm-of x) #xFFFFFFFF))

(defun gx-one (kind a b c n)
  "1 when KIND's expansion on A (B C) is its fold"
  (declare (type u32 kind a b c n))
  ;; the arena emptied when it fills (grv-reset clears the whole table: not every case)
  (when (> *grv-n* 60000) (grv-reset))
  (let* ((ca (grv "const" :imm a)) (cb (grv "const" :imm b)) (cc (grv "const" :imm c))
         (x (grv-expand kind ca cb cc)) (want (grv-fold kind a b c)))
    (declare (type u32 ca cb cc x) (type u64 want))
    (if (and (grv-const-p x) (= (wrap 32 want) (grv-imm-of x)))
        1
        (progn
          (host-write-string "  differs: ")
          (host-write-hex a 8)
          (when (>= n 2) (host-write-string " ") (host-write-hex b 8))
          (when (= n 3) (host-write-string " ") (host-write-hex c 8))
          (host-write-string " got ")
          (if (grv-const-p x) (host-write-hex (grv-imm-of x) 8) (host-write-string "no constant"))
          (host-write-string " want ")
          (host-write-hex (wrap 32 want) 8)
          (host-newline)
          0))))

(defun gx-near (e)
  "a random float of biased exponent E +- 3 (clamped to 0 .. 254), random sign and significand"
  (declare (type u32 e))
  (let* ((r (gx-rnd)) (ee (min 254 (max 0 (+ e (mod (ash r -28) 7) -3)))))
    (declare (type u32 r ee))
    (logior (logand r #x807FFFFF) (ash ee 23))))

(defun gx-kind (name kind n)
  "KIND's expansion on the specials and random operands: one line"
  (declare (type string name) (type u32 kind n))
  (let ((cases 0) (bad 0))
    (declare (type u32 cases bad))
    (flet ((one (a b)
             (declare (type u32 a b))
             (setq cases (+ cases 1))
             (when (= (gx-one kind a b (if (= n 3) (gx-rnd) 0) n) 0) (setq bad (+ bad 1)))))
      (dotimes (i 26)
        (if (>= n 2)
            (dotimes (j 26) (one (aref *gx-special* i) (aref *gx-special* j)))
            (one (aref *gx-special* i) 0)))
      (dotimes (i *gx-n*) (one (gx-rnd) (gx-rnd)))
      ;; exponents near each other (quotients near 1, rounding at every bit), and far apart (results
      ;; subnormal, and past the largest)
      (dotimes (i *gx-n*)
        (let ((e (mod (gx-rnd) 255)))
          (declare (type u32 e))
          (one (gx-near e) (gx-near e))))
      (dotimes (i *gx-n*) (one (gx-near (mod (gx-rnd) 60)) (gx-near (+ 120 (mod (gx-rnd) 60)))))
      (dotimes (i *gx-n*) (one (gx-near (+ 190 (mod (gx-rnd) 64))) (gx-near (mod (gx-rnd) 70)))))
    (host-write-string name)
    (host-write-string ": cases ")
    (host-write-udec cases)
    (host-write-string ", differ ")
    (host-write-udec bad)
    (host-newline)))

(defun gx-int-kind (name kind n)
  "KIND's integer expansion on edge and random operands where the kind is defined: one line"
  (declare (type string name) (type u32 kind n))
  (let ((cases 0) (bad 0)
        (edge '(0 1 2 3 5 7 31 32 33 255 256 65535 65536 #x7FFFFFFF #x80000000 #x80000001 #xFFFFFFFE #xFFFFFFFF
                #x12345678 #x9ABCDEF0 #x55555555 #xAAAAAAAA)))
    (declare (type u32 cases bad))
    (flet ((one (a b)
             (declare (type u32 a b))
             ;; only where the meaning is defined (GRV-FOLD's 0): a division by 0 has no value to match
             (when (/= (grv-fold kind a b 0) 0)
               (setq cases (+ cases 1))
               (when (= (gx-one kind a b 0 n) 0) (setq bad (+ bad 1))))))
      (dolist (a edge) (if (= n 2) (dolist (b edge) (one a b)) (one a 0)))
      (dotimes (i (* 4 *gx-n*)) (one (gx-rnd) (if (= n 2) (logior 1 (ash (gx-rnd) (- (mod (gx-rnd) 32)))) 0))))
    (host-write-string name)
    (host-write-string ": cases ")
    (host-write-udec cases)
    (host-write-string ", differ ")
    (host-write-udec bad)
    (host-newline)))

(defun gx-test ()
  (grv-reset)
  (gx-int-kind "udiv" (grv-kind "udiv") 2)
  (gx-int-kind "urem" (grv-kind "urem") 2)
  (gx-int-kind "sdiv" (grv-kind "sdiv") 2)
  (gx-int-kind "srem" (grv-kind "srem") 2)
  (gx-int-kind "popcnt" (grv-kind "popcnt") 1)
  (gx-int-kind "clz" (grv-kind "clz") 1)
  (gx-kind "fmad" (grv-kind "fmad") 3)
  (gx-kind "fsub" (grv-kind "fsub") 2)
  (gx-kind "fmin2" (grv-kind "fmin2") 2)
  (gx-kind "fmax2" (grv-kind "fmax2") 2)
  (gx-kind "fmin" (grv-kind "fmin") 2)
  (gx-kind "fmax" (grv-kind "fmax") 2)
  (gx-kind "fne" (grv-kind "fne") 2)
  (gx-kind "ffract" (grv-kind "ffract") 1)
  (gx-kind "fquant16" (grv-kind "fquant16") 1)
  (gx-kind "f2h" (grv-kind "f2h") 1)
  ;; h2f on every 16-bit pattern; f2h on every 16th half's value and the midpoints to the next half, one ulp either
  ;; side and on it (the ties)
  (let ((bad 0) (hbad 0))
    (declare (type u32 bad hbad))
    (dotimes (i 65536)
      (setq hbad (+ hbad (- 1 (gx-one (grv-kind "h2f") i 0 0 1))))
      (when (and (= (logand i 15) 3) (< (logand i #x7FFF) #x7BFF))
        (let* ((lo (ldb (byte 32 0) (grv-fold (grv-kind "h2f") i 0 0)))
               (hi (ldb (byte 32 0) (grv-fold (grv-kind "h2f") (+ i 1) 0 0)))
               (mid (ldb (byte 32 0) (fmul :f32 :rne (fadd :f32 :rne lo hi) #x3F000000))))
          (declare (type u32 lo hi mid))
          (dolist (f (list lo mid (- mid 1) (+ mid 1)))
            (setq bad (+ bad (- 1 (gx-one (grv-kind "f2h") f 0 0 1))))))))
    (host-write-string "h2f of every 16-bit pattern: differ ") (host-write-udec hbad) (host-newline)
    (host-write-string "f2h at every 16th half and its midpoints: differ ") (host-write-udec bad) (host-newline))
  (gx-kind "fdiv" (grv-kind "fdiv") 2)
  (gx-kind "frcp" (grv-kind "frcp") 1)
  (gx-kind "funpack-unorm8" (grv-kind "funpack-unorm8") 1)
  (gx-kind "fpack-unorm8" (grv-kind "fpack-unorm8") 1)
  ;; every 16-bit integer over 65535 and 32767 (BC4's and BC5's float outputs)
  (let ((bad 0))
    (declare (type u32 bad))
    (dotimes (i 65536)
      (when (= (logand i 63) 7)
      (setq bad (+ bad (- 1 (gx-one (grv-kind "fdiv") (int-to-f :f32 :rne i) #x477FFF00 0 2))))
      (setq bad (+ bad (- 1 (gx-one (grv-kind "fdiv") (int-to-f :f32 :rne (- i 32768)) #x46FFFE00 0 2))))))
    (host-write-string "fdiv of every 64th 16-bit integer by 65535 and 32767: differ ")
    (host-write-udec bad)
    (host-newline))
  ;; Power-of-2 fast-path expansion on non-constant param and self-identities
  (grv-reset)
  (let* ((p (grv "param" :imm 0))
         (u8 (grv-expand (grv-kind "udiv") p (grv "const" :imm 8) 0))
         (r16 (grv-expand (grv-kind "urem") p (grv "const" :imm 16) 0))
         (s4 (grv-expand (grv-kind "sdiv") p (grv "const" :imm 4) 0))
         (sr4 (grv-expand (grv-kind "srem") p (grv "const" :imm 4) 0))
         (mn (grv-expand (grv-kind "fmin2") p p 0))
         (mx (grv-expand (grv-kind "fmax2") p p 0))
         (ne0 (grv-expand (grv-kind "fne") p p 0))
         (fast-ok (if (and (= (aref *grv-kind* u8) (grv-kind "shr"))
                           (= (aref *grv-kind* r16) (grv-kind "and"))
                           (= (aref *grv-kind* s4) (grv-kind "asr"))
                           (= (aref *grv-kind* sr4) (grv-kind "sub"))
                           (= mn p) (= mx p)
                           (grv-const-p ne0) (= (grv-imm-of ne0) 0)
                           (< *grv-n* 30))
                      1 0)))
    (declare (type u32 p u8 r16 s4 sr4 mn mx ne0 fast-ok))
    (host-write-string "fast-path non-const pow2 and self-identities: ")
    (host-write-udec fast-ok)
    (host-newline))
  nil)

(gx-test)
