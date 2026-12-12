;;;; loopopts.lisp - loop unswitching, loop fission for bulk host_mem_get, and 64-bit compare widening
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Tests all three DOTIMES rewrites in tools/btil/src/lower.c:
;;   1. loop_unswitch_rewrite: hoists pure, trap-free, loop-invariant IF/WHEN/UNLESS out of DOTIMES
;;      (including nested inside LET, struct-slot conditions, result forms, and unlocking bulk copies),
;;      and refuses conditions whose variable, slot, or loop index varies inside the body.
;;   2. loop_fission_rewrite: splits dual-sink contiguous guest-memory byte reads into provably disjoint
;;      byte arrays (struct slots, distinct globals) so the first loop triggers host_mem_get bulk copy,
;;      and refuses same-array or parameter-aliased sinks.
;;   3. loop_widen_rewrite: widens contiguous byte-array vs guest-memory early-exit comparisons to
;;      64-bit word loads (%be-word64 vs host-mem-read64) with byte tail and short/wrap fallback, and
;;      refuses index-returning, strided, or mutating loops.
(in-package :core)

(defstruct (lo-box (:conc-name lo-box-))
  (flag 0 :type (unsigned-byte 8))
  (a (make-array 128 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (128)))
  (b (make-array 256 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (256))))

(defvar *lo-box* (make-lo-box))
(declaim (type lo-box *lo-box*))
(defvar *lo-ref-a* (make-array 128 :element-type '(unsigned-byte 8) :initial-element 0))
(declaim (type (simple-array (unsigned-byte 8) (128)) *lo-ref-a*))
(defvar *lo-ref-b* (make-array 256 :element-type '(unsigned-byte 8) :initial-element 0))
(declaim (type (simple-array (unsigned-byte 8) (256)) *lo-ref-b*))
(defvar *lo-g1* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(declaim (type (simple-array (unsigned-byte 8) (64)) *lo-g1*))
(defvar *lo-g2* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(declaim (type (simple-array (unsigned-byte 8) (64)) *lo-g2*))
(defvar *lo-alias* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(declaim (type (simple-array (unsigned-byte 8) (64)) *lo-alias*))
(defvar *lo-plain* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(declaim (type (simple-array (unsigned-byte 8) (64)) *lo-plain*))
(defvar *lo-count* 0)
(declaim (type (unsigned-byte 32) *lo-count*))

;;; ---- 1. Loop unswitching -----------------------------------------------------------------

(defun lo-unswitch-if (n mode)
  "positive: invariant IF on lexical MODE"
  (declare (type (unsigned-byte 32) n mode))
  (let ((acc 0))
    (declare (type (unsigned-byte 32) acc))
    (dotimes (i n acc)
      (if (= mode 1)
          (setq acc (wrap 32 (+ acc i 3)))
          (setq acc (wrap 32 (+ acc (* i 2))))))))

(defun lo-unswitch-if-ref (n mode)
  "unoptimised reference: dummy setq keeps MODE variant"
  (declare (type (unsigned-byte 32) n mode))
  (let ((acc 0) (m mode))
    (declare (type (unsigned-byte 32) acc m))
    (dotimes (i n acc)
      (if (= m 1)
          (setq acc (wrap 32 (+ acc i 3)))
          (setq acc (wrap 32 (+ acc (* i 2)))))
      (setq m m))))

(defun lo-unswitch-nested (h w)
  "positive: invariant WHEN inside LET, matching a display-row scan shape"
  (declare (type (unsigned-byte 32) h w))
  (let ((acc 0))
    (declare (type (unsigned-byte 32) acc))
    (dotimes (y h acc)
      (let ((row (wrap 32 (* y 16))))
        (setq acc (wrap 32 (+ acc row)))
        (when (logbitp 0 w)
          (setq acc (wrap 32 (+ acc w 1))))))))

(defun lo-unswitch-nested-ref (h w)
  (declare (type (unsigned-byte 32) h w))
  (let ((acc 0) (ww w))
    (declare (type (unsigned-byte 32) acc ww))
    (dotimes (y h acc)
      (let ((row (wrap 32 (* y 16))))
        (setq acc (wrap 32 (+ acc row)))
        (when (logbitp 0 ww)
          (setq acc (wrap 32 (+ acc ww 1)))))
      (setq ww ww))))

(defun lo-unswitch-slot (box n)
  "positive: invariant struct slot read inside loop"
  (declare (type lo-box box) (type (unsigned-byte 32) n))
  (let ((acc 0))
    (declare (type (unsigned-byte 32) acc))
    (dotimes (i n (+ acc 100))
      (unless (= (lo-box-flag box) 0)
        (setq acc (wrap 32 (+ acc i 1)))))))

(defun lo-unswitch-copy (dir ea n)
  "positive: unswitching IF around byte copy unlocks bulk host_mem_get / host_mem_put"
  (declare (type (unsigned-byte 8) dir) (type (unsigned-byte 32) ea n))
  (dotimes (i n)
    (if (= dir 1)
        (setf (aref *lo-plain* i) (mem-read 8 (+ ea i)))
        (mem-write 8 (+ ea i) (aref *lo-plain* i))))
  nil)

(defun lo-no-unswitch-variant-var (n start)
  "negative: FLIP is mutated inside the loop -> must not unswitch"
  (declare (type (unsigned-byte 32) n start))
  (let ((acc 0) (flip start))
    (declare (type (unsigned-byte 32) acc flip))
    (dotimes (i n acc)
      (when (= flip 1)
        (setq acc (wrap 32 (+ acc i 1))))
      (setq flip (logxor flip 1)))))

(defun lo-no-unswitch-variant-slot (box n)
  "negative: LO-BOX-FLAG is mutated inside the loop -> must not unswitch"
  (declare (type lo-box box) (type (unsigned-byte 32) n))
  (let ((acc 0))
    (declare (type (unsigned-byte 32) acc))
    (dotimes (i n acc)
      (when (= (lo-box-flag box) 0)
        (setq acc (wrap 32 (+ acc i 1))))
      (setf (lo-box-flag box) (logxor (lo-box-flag box) 1)))))

;;; ---- 2. Loop fission for bulk host_mem_get fusion ----------------------------------------

(defun lo-fiss-slots (box ea off)
  "positive: dual-sink read into distinct struct slots (plain + wrapped)"
  (declare (type lo-box box) (type (unsigned-byte 32) ea off))
  (dotimes (i 128)
    (let ((b (mem-read 8 (+ ea i))))
      (setf (aref (lo-box-a box) i) b
            (aref (lo-box-b box) (logand (+ off i) 255)) b)))
  nil)

(defun lo-fiss-slots-ref (ea off)
  "unoptimised reference: extra dummy mutation prevents fission"
  (declare (type (unsigned-byte 32) ea off))
  (let ((dummy 0))
    (declare (type (unsigned-byte 32) dummy))
    (dotimes (i 128)
      (let ((b (mem-read 8 (+ ea i))))
        (setf (aref *lo-ref-a* i) b
              (aref *lo-ref-b* (logand (+ off i) 255)) b)
        (setq dummy (wrap 32 (+ dummy b))))))
  nil)

(defun lo-fiss-globals (ea o1 o2 n)
  "positive: dual-sink read into distinct global byte arrays"
  (declare (type (unsigned-byte 32) ea o1 o2 n))
  (dotimes (i n)
    (let ((b (mem-read 8 (+ ea i))))
      (setf (aref *lo-g1* (+ o1 i)) b
            (aref *lo-g2* (+ o2 i)) b)))
  nil)

(defun lo-no-fiss-same-array (ea o1 o2 n)
  "negative: same global array with overlapping offsets -> must not split"
  (declare (type (unsigned-byte 32) ea o1 o2 n))
  (dotimes (i n)
    (let ((b (mem-read 8 (+ ea i))))
      (setf (aref *lo-alias* (+ o1 i)) b
            (aref *lo-alias* (+ o2 i)) b)))
  nil)

(defun lo-no-fiss-params (dst1 dst2 ea o1 o2 n)
  "negative: two array parameters may alias -> must not split"
  (declare (type (simple-array (unsigned-byte 8) (64)) dst1 dst2)
           (type (unsigned-byte 32) ea o1 o2 n))
  (dotimes (i n)
    (let ((b (mem-read 8 (+ ea i))))
      (setf (aref dst1 (+ o1 i)) b
            (aref dst2 (+ o2 i)) b)))
  nil)

;;; ---- 3. Loop widening (byte compare -> 64-bit word) --------------------------------------

(defun lo-widen-128 (box ea)
  "positive: 128-byte compare matching an SPU reservation check"
  (declare (type lo-box box) (type (unsigned-byte 32) ea))
  (dotimes (i 128 t)
    (unless (= (aref (lo-box-a box) i) (mem-read 8 (+ ea i)))
      (return nil))))

(defun lo-widen-tail (ea off n)
  "positive: runtime N with main 64-bit word loop + byte tail, reversed operands"
  (declare (type (unsigned-byte 32) ea off n))
  (dotimes (i n t)
    (when (/= (mem-read 8 (+ ea i)) (aref *lo-g1* (+ off i)))
      (return nil))))

(defun lo-widen-wrapped (box ea off n)
  "positive: wrapped byte array compare, fast path when unwrapped + fallback when wrapping"
  (declare (type lo-box box) (type (unsigned-byte 32) ea off n))
  (dotimes (i n t)
    (unless (= (aref (lo-box-b box) (logand (+ off i) 255)) (mem-read 8 (+ ea i)))
      (return nil))))

(defun lo-no-widen-index (ea n)
  "negative: returns mismatch index I -> must not widen"
  (declare (type (unsigned-byte 32) ea n))
  (dotimes (i n 999)
    (unless (= (aref *lo-g1* i) (mem-read 8 (+ ea i)))
      (return i))))

(defun lo-no-widen-strided (ea)
  "negative: non-contiguous stride 2 -> must not widen"
  (declare (type (unsigned-byte 32) ea))
  (dotimes (i 16 t)
    (unless (= (aref *lo-g1* i) (mem-read 8 (+ ea (* i 2))))
      (return nil))))

(defun lo-no-widen-mutating (ea)
  "negative: mutating counter inside loop -> must not widen"
  (declare (type (unsigned-byte 32) ea))
  (dotimes (i 16 t)
    (setq *lo-count* (wrap 32 (+ *lo-count* 1)))
    (unless (= (aref *lo-g1* i) (mem-read 8 (+ ea i)))
      (return nil))))

;;; ---- helpers and test driver -------------------------------------------------------------

(defun lo-arr-sum128 (a)
  (declare (type (simple-array (unsigned-byte 8) (128)) a))
  (let ((s 0))
    (declare (type (unsigned-byte 32) s))
    (dotimes (i 128 s) (setq s (wrap 32 (+ (* s 31) (aref a i)))))))

(defun lo-arr-sum256 (a)
  (declare (type (simple-array (unsigned-byte 8) (256)) a))
  (let ((s 0))
    (declare (type (unsigned-byte 32) s))
    (dotimes (i 256 s) (setq s (wrap 32 (+ (* s 31) (aref a i)))))))

(defun lo-arr-sum64 (a n)
  (declare (type (simple-array (unsigned-byte 8) (64)) a) (type (unsigned-byte 32) n))
  (let ((s 0))
    (declare (type (unsigned-byte 32) s))
    (dotimes (i n s) (setq s (wrap 32 (+ (* s 31) (aref a i)))))))

(defun lo-say (what v)
  (declare (type (unsigned-byte 32) v))
  (host-write-string what) (host-write-udec v) (host-newline))

(define-entry main "main" ()
  ;; populate guest memory at #x4000 (256 bytes) and #xFFFFFFFC (wrap-around)
  (dotimes (i 256) (mem-write 8 (+ #x4000 i) (wrap 8 (+ (* i 17) 5))))
  (dotimes (i 16) (mem-write 8 (+ #xFFFFFFF8 i) (wrap 8 (+ (* i 23) 9))))
  ;; 1. Unswitching equivalence and soundness
  (let ((ok 0) (bad 0))
    (declare (type (unsigned-byte 32) ok bad))
    (dotimes (n 18)
      (dotimes (m 2)
        (if (= (lo-unswitch-if n m) (lo-unswitch-if-ref n m))
            (setq ok (+ ok 1))
            (setq bad (+ bad 1)))))
    (dotimes (h 6)
      (dotimes (w 4)
        (if (= (lo-unswitch-nested h w) (lo-unswitch-nested-ref h w))
            (setq ok (+ ok 1))
            (setq bad (+ bad 1)))))
    (lo-say "unswitch eq ok=" ok)
    (lo-say "unswitch eq bad=" bad))
  (setf (lo-box-flag *lo-box*) 0)
  (lo-say "unswitch slot flag=0: " (lo-unswitch-slot *lo-box* 10))
  (setf (lo-box-flag *lo-box*) 1)
  (lo-say "unswitch slot flag=1: " (lo-unswitch-slot *lo-box* 10))
  (lo-say "unswitch slot n=0: " (lo-unswitch-slot *lo-box* 0))
  ;; unswitch unlocks bulk copy get + put (runtime dir so ctil does not specialise dir away)
  (dotimes (step 2)
    (let ((dir (wrap 8 (- 1 step)))
          (ea (if (= step 0) #x4000 #x5000)))
      (lo-unswitch-copy dir ea 32)))
  (let ((same 1))
    (declare (type (unsigned-byte 8) same))
    (dotimes (i 32)
      (unless (= (mem-read 8 (+ #x4000 i)) (mem-read 8 (+ #x5000 i))) (setq same 0)))
    (lo-say "unswitch copy roundtrip: " same))
  ;; negative: variant local & variant slot must alternate every iteration
  (lo-say "variant var (10,1): " (lo-no-unswitch-variant-var 10 1))
  (lo-say "variant var (10,0): " (lo-no-unswitch-variant-var 10 0))
  (setf (lo-box-flag *lo-box*) 0)
  (lo-say "variant slot (10,0): " (lo-no-unswitch-variant-slot *lo-box* 10))
  ;; 2. Loop fission equivalence and soundness
  (let ((ok 0) (bad 0))
    (declare (type (unsigned-byte 32) ok bad))
    ;; normal offset, wrapping offset, and guest EA wrapping
    (lo-fiss-slots *lo-box* #x4000 16)
    (lo-fiss-slots-ref #x4000 16)
    (if (and (= (lo-arr-sum128 (lo-box-a *lo-box*)) (lo-arr-sum128 *lo-ref-a*))
             (= (lo-arr-sum256 (lo-box-b *lo-box*)) (lo-arr-sum256 *lo-ref-b*)))
        (setq ok (+ ok 1)) (setq bad (+ bad 1)))
    (lo-fiss-slots *lo-box* #x4020 200)
    (lo-fiss-slots-ref #x4020 200)
    (if (and (= (lo-arr-sum128 (lo-box-a *lo-box*)) (lo-arr-sum128 *lo-ref-a*))
             (= (lo-arr-sum256 (lo-box-b *lo-box*)) (lo-arr-sum256 *lo-ref-b*)))
        (setq ok (+ ok 1)) (setq bad (+ bad 1)))
    (lo-fiss-slots *lo-box* #xFFFFFFF8 32)
    (lo-fiss-slots-ref #xFFFFFFF8 32)
    (if (and (= (lo-arr-sum128 (lo-box-a *lo-box*)) (lo-arr-sum128 *lo-ref-a*))
             (= (lo-arr-sum256 (lo-box-b *lo-box*)) (lo-arr-sum256 *lo-ref-b*)))
        (setq ok (+ ok 1)) (setq bad (+ bad 1)))
    (lo-say "fission slots ok=" ok)
    (lo-say "fission slots bad=" bad))
  (lo-fiss-globals #x4000 5 11 37)
  (lo-say "fission globals eq=" (if (= (lo-arr-sum64 *lo-g1* 64) 0) 0
                                    (let ((same 1))
                                      (declare (type (unsigned-byte 8) same))
                                      (dotimes (i 37)
                                        (unless (and (= (aref *lo-g1* (+ 5 i)) (mem-read 8 (+ #x4000 i)))
                                                     (= (aref *lo-g2* (+ 11 i)) (mem-read 8 (+ #x4000 i))))
                                          (setq same 0)))
                                      same)))
  ;; negative: overlapping same-array and aliased-parameter writes must NOT corrupt bytes 1..15
  (dotimes (i 64) (setf (aref *lo-alias* i) 0))
  (lo-no-fiss-same-array #x4000 0 1 16)
  (lo-say "no-fiss same-array sum=" (lo-arr-sum64 *lo-alias* 18))
  (dotimes (i 64) (setf (aref *lo-alias* i) 0))
  (lo-no-fiss-params *lo-alias* *lo-alias* #x4000 0 1 16)
  (lo-say "no-fiss params sum=" (lo-arr-sum64 *lo-alias* 18))
  ;; 3. Loop widening equivalence and soundness
  (lo-fiss-slots *lo-box* #x4000 16)
  (let ((ok 0) (bad 0))
    (declare (type (unsigned-byte 32) ok bad))
    ;; full match
    (if (lo-widen-128 *lo-box* #x4000) (setq ok (+ ok 1)) (setq bad (+ bad 1)))
    ;; mismatch at single byte in every word boundary / end
    (dotimes (pos 128)
      (when (or (= pos 0) (= pos 1) (= pos 7) (= pos 8) (= pos 15) (= pos 63) (= pos 64) (= pos 126) (= pos 127))
        (let ((orig (aref (lo-box-a *lo-box*) pos)))
          (setf (aref (lo-box-a *lo-box*) pos) (logxor orig 1))
          (if (not (lo-widen-128 *lo-box* #x4000)) (setq ok (+ ok 1)) (setq bad (+ bad 1)))
          (setf (aref (lo-box-a *lo-box*) pos) orig))))
    ;; wrap-around EA
    (lo-fiss-slots *lo-box* #xFFFFFFFC 0)
    (if (lo-widen-128 *lo-box* #xFFFFFFFC) (setq ok (+ ok 1)) (setq bad (+ bad 1)))
    (setf (aref (lo-box-a *lo-box*) 5) (logxor (aref (lo-box-a *lo-box*) 5) #xFF))
    (if (not (lo-widen-128 *lo-box* #xFFFFFFFC)) (setq ok (+ ok 1)) (setq bad (+ bad 1)))
    ;; runtime N (word + byte tail + short < 8)
    (dotimes (i 64) (setf (aref *lo-g1* i) (mem-read 8 (+ #x4000 i))))
    (dotimes (n 32)
      (if (lo-widen-tail #x4003 3 n) (setq ok (+ ok 1)) (setq bad (+ bad 1)))
      (when (> n 0)
        (let* ((last (- n 1)) (orig (aref *lo-g1* (+ 3 last))))
          (setf (aref *lo-g1* (+ 3 last)) (logxor orig 1))
          (if (not (lo-widen-tail #x4003 3 n)) (setq ok (+ ok 1)) (setq bad (+ bad 1)))
          (setf (aref *lo-g1* (+ 3 last)) orig))))
    ;; wrapped byte array (unwrapped + wrapping)
    (lo-fiss-slots *lo-box* #x4000 16)
    (if (lo-widen-wrapped *lo-box* #x4000 16 20) (setq ok (+ ok 1)) (setq bad (+ bad 1)))
    (lo-fiss-slots *lo-box* #x4000 248)
    (if (lo-widen-wrapped *lo-box* #x4000 248 20) (setq ok (+ ok 1)) (setq bad (+ bad 1)))
    (setf (aref (lo-box-b *lo-box*) 2) (logxor (aref (lo-box-b *lo-box*) 2) 1))
    (if (not (lo-widen-wrapped *lo-box* #x4000 248 20)) (setq ok (+ ok 1)) (setq bad (+ bad 1)))
    (lo-say "widen ok=" ok)
    (lo-say "widen bad=" bad))
  ;; negative: index-returning, strided, and mutating compares must stay exact
  (dotimes (i 16) (setf (aref *lo-g1* i) (mem-read 8 (+ #x4000 i))))
  (setf (aref *lo-g1* 5) (logxor (aref *lo-g1* 5) 1))
  (lo-say "no-widen index=" (lo-no-widen-index #x4000 16))
  (setf (aref *lo-g1* 5) (mem-read 8 #x4005))
  (lo-say "no-widen index-match=" (lo-no-widen-index #x4000 16))
  (dotimes (i 16) (setf (aref *lo-g1* i) (mem-read 8 (+ #x4000 (* i 2)))))
  (lo-say "no-widen strided=" (if (lo-no-widen-strided #x4000) 1 0))
  (dotimes (i 16) (setf (aref *lo-g1* i) (mem-read 8 (+ #x4000 i))))
  (setf (aref *lo-g1* 3) (logxor (aref *lo-g1* 3) 1))
  (setq *lo-count* 0)
  (lo-no-widen-mutating #x4000)
  (lo-say "no-widen mutating count=" *lo-count*)
  0)
