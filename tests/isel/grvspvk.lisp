;;;; grvspvk.lisp - the grv graphs tests/isel/grvspv.lisp and grvspvl.lisp compile with the SPIR-V back end (src/isel/grvspv.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each graph is a compute graph of +GST-N+ invocations (work groups of 64: *GRV-GROUP-LOG2* 6). Invocation
;;;; w's block is the 256 words at byte 1024 w of binding 0, gpurun.c's storage buffer: words 0 .. 127 its
;;;; inputs, 128 .. 255 its results (slots 32 .. 63); *GST-MASK* the result slots a graph writes. Static Lisp:
;;;; grvspvl.lisp runs them lowered to C.
;;;;
;;;;   0 int     integers, bools, selects (fused to min and max), the expanded clz
;;;;   1 gamma   γ: values and a store in one arm, a γ on the first's outputs
;;;;   2 theta   θ: a loop of the lane's own length with a γ in it, a uniform loop on a parameter
;;;;   3 mem     parameters, ids, one binding's order (a load, a store to its word, a load again)
;;;;   4 atomic  atomics and a barrier, each on the invocation's own words
;;;;   5 float   the exact model's float forms and expansions

(in-package :isel)

(setq *grv-group-log2* 6)

(defconstant +gst-n+ 128 "invocations a graph")
(declaim (type u32 *gst-mask*))
(defparameter *gst-mask* 0 "the result slots (bit k: slot 32 + k) a graph writes")

;;; ---- the graphs' parts

(defmacro gg (name &rest ops) `(grv ,name ,@ops))
(defmacro gk (n) `(grv "const" :imm ,n))

(defun gst-w ()
  "the invocation's global id: group 64 + local"
  (gg "add" (gg "shl" (gg "group-id" :imm 0) (gk 6)) (gg "local-id" :imm 0)))

(defun gst-in (s w i)
  "input word I of invocation W, at state S"
  (declare (type u32 s w i))
  (gg "load" s (gg "add" (gg "shl" w (gk 10)) (gk (* 4 i))) :imm 0))

(defun gst-out (s w j v)
  "result word J (0 .. 127) of invocation W := V after state S -> the next state"
  (declare (type u32 s w j v))
  (setq *gst-mask* (logior *gst-mask* (ash 1 (ash j -2))))
  (gg "store" s (gg "add" (gg "shl" w (gk 10)) (gk (+ 512 (* 4 j)))) v :imm 0))

(defun gst-outs (s w vals n)
  "result words 0 .. N - 1 := VALS (*GRV-STAGE*'s first N after S's join) -> the state"
  (declare (type u32 s w n) (type (simple-array u32 (64)) vals))
  (let ((st s))
    (declare (type u32 st))
    (dotimes (j n) (setq st (gst-out st w j (aref vals j))))
    st))

(defvar *gst-vals* (make-array 64 :element-type 'u32 :initial-element 0))
(declaim (type (simple-array u32 (64)) *gst-vals*))

(defun gst-join (s ins n)
  "S joined with the N loads in INS (a store after them)"
  (declare (type u32 s n) (type (simple-array u32 (64)) ins))
  (grv-stage 0 s)
  (dotimes (k n) (grv-stage (+ k 1) (aref ins k)))
  (grv-join (+ n 1)))

(defvar *gst-ins* (make-array 64 :element-type 'u32 :initial-element 0))
(declaim (type (simple-array u32 (64)) *gst-ins*))

(defun gst-inputs (s w n)
  "input words 0 .. N - 1 of W loaded into *GST-INS*"
  (declare (type u32 s w n))
  (dotimes (i n) (setf (aref *gst-ins* i) (gst-in s w i)))
  nil)

(defun gst-finish (s w n)
  "*GST-VALS*' first N stored after the inputs read; the last state a root"
  (declare (type u32 s w n))
  (grv-root (gst-outs (gst-join s *gst-ins* 8) w *gst-vals* n))
  nil)

;;; ---- graph 0: integers, bools, selects (fused to min and max), the expanded clz

(defun gst-graph-int ()
  (grv-reset)
  (let* ((s (gg "state0" :imm 0)) (w (gst-w)))
    (declare (type u32 s w))
    (gst-inputs s w 8)
    (let* ((a (aref *gst-ins* 0)) (b (aref *gst-ins* 1)) (c (aref *gst-ins* 2))
           (sh (gg "and" b (gk 31))) (d (gg "or" (gg "and" b (gk #xFFFFFFEF)) (gk 2))) (v *gst-vals*))
      (declare (type u32 a b c sh d))
      (setf (aref v 0) (gg "add" a b) (aref v 1) (gg "sub" a b) (aref v 2) (gg "mul" a b)
            (aref v 3) (gg "xor" (gg "and" a b) (gg "or" a c)) (aref v 4) (gg "not" a)
            (aref v 5) (gg "shl" a sh) (aref v 6) (gg "shr" a sh) (aref v 7) (gg "asr" a sh)
            (aref v 8) (gg "udiv" a d) (aref v 9) (gg "urem" a d) (aref v 10) (gg "sdiv" a d) (aref v 11) (gg "srem" a d)
            (aref v 12) (gg "select" (gg "ult" a b) a b) (aref v 13) (gg "select" (gg "slt" a c) c a)
            (aref v 14) (gg "popcnt" a) (aref v 15) (gg "clz" (gg "shr" a sh))
            (aref v 16) (gg "select" (gg "band" (gg "ule" a b) (gg "bnot" (gg "eq" b c))) (gk 1) (gk 0))
            (aref v 17) (gg "select" (gg "bor" (gg "sle" b a) (gg "bxor" (gg "ne" a c) (gg "ult" c b))) a c)
            (aref v 18) (gg "mul" (gg "add" a (gk #x9E3779B9)) (gg "sub" c b)))
      (gst-finish s w 19))))

;;; ---- graph 1: γ, values and a store in one arm

(defun gst-graph-gamma ()
  (grv-reset)
  (let* ((s (gg "state0" :imm 0)) (w (gst-w)))
    (declare (type u32 s w))
    (gst-inputs s w 8)
    (let* ((a (aref *gst-ins* 0)) (b (aref *gst-ins* 1)) (c (aref *gst-ins* 2))
           (s1 (gst-join s *gst-ins* 8))
           (p (gg "ne" (gg "and" a (gk 1)) (gk 0)))
           (rt (grv-region-open)))
      (declare (type u32 a b c s1 p rt))
      (grv-stage 0 (gg "add" a b))
      (grv-stage 1 (gg "mul" a (gk 3)))
      (grv-stage 2 (gst-out s1 w 2 (gg "xor" c (gk #x5A5A5A5A))))
      (grv-region-close rt 3)
      (let ((re (grv-region-open)))
        (declare (type u32 re))
        (grv-stage 0 (gg "sub" a b))
        (grv-stage 1 (gg "xor" a c))
        (grv-stage 2 s1)
        (grv-region-close re 3)
        (let* ((g (grv-gamma p rt re)) (x (grv-out g 0 +grv-u32+)) (y (grv-out g 1 +grv-u32+))
               (s2 (grv-out g 2 +grv-state+)))
          (declare (type u32 g x y s2))
          ;; a γ of a γ: on the first's output
          (let* ((q (gg "ult" x y)) (r2 (grv-region-open)))
            (declare (type u32 q r2))
            (grv-stage 0 (gg "shl" x (gk 1)))
            (grv-region-close r2 1)
            (let ((r3 (grv-region-open)))
              (declare (type u32 r3))
              (grv-stage 0 (gg "shr" y (gk 1)))
              (grv-region-close r3 1)
              (let ((z (grv-out (grv-gamma q r2 r3) 0 +grv-u32+)))
                (declare (type u32 z))
                (grv-root (gst-out (gst-out (gst-out s2 w 0 x) w 1 y) w 3 z))))))))))

;;; ---- graph 2: θ, a loop of the lane's own length with a γ in it, and a uniform one

(defun gst-graph-theta ()
  (grv-reset)
  (let* ((s (gg "state0" :imm 0)) (w (gst-w)))
    (declare (type u32 s w))
    (gst-inputs s w 8)
    (let* ((a (aref *gst-ins* 0)) (b (aref *gst-ins* 1)) (c (aref *gst-ins* 2))
           (s1 (gst-join s *gst-ins* 8))
           (n (gg "and" a (gk 15)))
           (l (grv-theta-open 2))
           (i (grv-arg l 0 +grv-u32+)) (acc (grv-arg l 1 +grv-u32+))
           (acc1 (gg "add" acc (gg "mul" i b)))
           ;; on an odd turn, acc ^= c
           (p (gg "ne" (gg "and" i (gk 1)) (gk 0)))
           (rt (grv-region-open)))
      (declare (type u32 a b c s1 n l i acc acc1 p rt))
      (grv-stage 0 (gg "xor" acc1 c))
      (grv-region-close rt 1)
      (let ((re (grv-region-open)))
        (declare (type u32 re))
        (grv-stage 0 acc1)
        (grv-region-close re 1)
        (let* ((acc2 (grv-out (grv-gamma p rt re) 0 +grv-u32+)) (i1 (gg "add" i (gk 1))))
          (declare (type u32 acc2 i1))
          (grv-stage 0 i1)
          (grv-stage 1 acc2)
          (grv-stage 2 (gg "ult" i1 n))
          (grv-region-close l 3)
          (grv-stage 0 (gk 0))
          (grv-stage 1 (gk 0))
          (let* ((th (grv-theta l 2)) (iout (grv-out th 0 +grv-u32+)) (sout (grv-out th 1 +grv-u32+))
                 ;; the uniform loop: parameter 1's low 3 bits + 1 turns of a multiply
                 (m (gg "add" (gg "and" (gg "param" :imm 1) (gk 7)) (gk 1)))
                 (l2 (grv-theta-open 2))
                 (j (grv-arg l2 0 +grv-u32+)) (h (grv-arg l2 1 +grv-u32+))
                 (j1 (gg "add" j (gk 1))))
            (declare (type u32 th iout sout m l2 j h j1))
            (grv-stage 0 j1)
            (grv-stage 1 (gg "add" (gg "mul" h (gk 31)) j))
            (grv-stage 2 (gg "ult" j1 m))
            (grv-region-close l2 3)
            (grv-stage 0 (gk 0))
            (grv-stage 1 a)
            (let ((hout (grv-out (grv-theta l2 2) 1 +grv-u32+)))
              (declare (type u32 hout))
              (grv-root (gst-out (gst-out (gst-out s1 w 0 iout) w 1 sout) w 2 hout)))))))))

;;; ---- graph 3: parameters, ids, one binding's order (a load, a store to its word, a load again)

(defun gst-graph-mem ()
  (grv-reset)
  (let* ((s (gg "state0" :imm 0)) (w (gst-w)))
    (declare (type u32 s w))
    (gst-inputs s w 8)
    (let* ((v (aref *gst-ins* 0)) (s1 (gst-join s *gst-ins* 8))
           (addr (gg "add" (gg "shl" w (gk 10)) (gk 0)))
           (s2 (gg "store" s1 addr (gg "add" v w) :imm 0))
           (v2 (gg "load" s2 addr :imm 0)))
      (declare (type u32 v s1 addr s2 v2))
      (setf (aref *gst-ins* 0) v2)
      (let ((s3 (gst-join s2 *gst-ins* 1)))
        (declare (type u32 s3))
        (grv-root (gst-out (gst-out (gst-out (gst-out (gst-out s3 w 0 (gg "xor" v2 v)) w 1 (gg "add" (gg "param" :imm 0) w))
                                             w 2 (gg "group-id" :imm 0))
                                    w 3 (gg "local-id" :imm 0))
                           w 4 (gg "param" :imm 13)))))))

;;; ---- graph 4: atomics and a barrier (each on the invocation's own words)

(defun gst-graph-atomic ()
  (grv-reset)
  (let* ((s (gg "state0" :imm 0)) (w (gst-w)) (base (gg "shl" w (gk 10))))
    (declare (type u32 s w base))
    (grv-stage 0 s)
    (let* ((a1 (grv-atomic-add 0 1 (gg "add" base (gk 12)) (gk 5)))
           (old (grv-out a1 0 +grv-u32+)))
      (declare (type u32 a1 old))
      (grv-stage 0 (grv-out a1 1 +grv-state+))
      (let* ((a2 (grv-atomic-or 0 1 (gg "add" base (gk 16)) (gg "shl" (gk 1) (gg "and" w (gk 31)))))
             (old2 (grv-out a2 0 +grv-u32+)))
        (declare (type u32 a2 old2))
        (grv-stage 0 (grv-out a2 1 +grv-state+))
        (let* ((a3 (grv-atomic-and 0 1 (gg "add" base (gk 20)) (gk #xF0F0F0F0)))
               (old3 (grv-out a3 0 +grv-u32+)))
          (declare (type u32 a3 old3))
          (grv-stage 0 (grv-out a3 1 +grv-state+))
          (let* ((bar (grv-barrier 1)) (s2 (grv-out bar 0 +grv-state+))
                 (n1 (gg "load" s2 (gg "add" base (gk 12)) :imm 0))
                 (n2 (gg "load" s2 (gg "add" base (gk 16)) :imm 0))
                 (n3 (gg "load" s2 (gg "add" base (gk 20)) :imm 0)))
            (declare (type u32 bar s2 n1 n2 n3))
            (setf (aref *gst-ins* 0) n1 (aref *gst-ins* 1) n2 (aref *gst-ins* 2) n3)
            (let ((s3 (gst-join s2 *gst-ins* 3)))
              (declare (type u32 s3))
              (setf (aref *gst-vals* 0) old (aref *gst-vals* 1) old2 (aref *gst-vals* 2) old3
                    (aref *gst-vals* 3) n1 (aref *gst-vals* 4) n2 (aref *gst-vals* 5) n3)
              (grv-root (gst-outs s3 w *gst-vals* 6)))))))))

;;; ---- graph 5: floats (the exact model's forms and expansions)

(defun gst-graph-float ()
  (grv-reset)
  (let* ((s (gg "state0" :imm 0)) (w (gst-w)))
    (declare (type u32 s w))
    (gst-inputs s w 8)
    (let ((a (aref *gst-ins* 0)) (b (aref *gst-ins* 1)) (c (aref *gst-ins* 2)) (v *gst-vals*))
      (declare (type u32 a b c))
      (setf (aref v 0) (gg "fadd" a b) (aref v 1) (gg "fsub" a b) (aref v 2) (gg "fmul" a b)
            (aref v 3) (gg "fmad" a b c) (aref v 4) (gg "ffloor" a) (aref v 5) (gg "ftrunc" a)
            (aref v 6) (gg "fround" a) (aref v 7) (gg "ffract" a) (aref v 8) (gg "fmin2" a b)
            (aref v 9) (gg "fmax2" a b) (aref v 10) (gg "fmin" a b) (aref v 11) (gg "fmax" a b)
            (aref v 12) (gg "select" (gg "flt" a b) (gk 1) (gk 0))
            (aref v 13) (gg "select" (gg "fle" a b) (gk 1) (gk 0))
            (aref v 14) (gg "select" (gg "feq" a b) (gk 1) (gk 0))
            (aref v 15) (gg "select" (gg "fne" a b) (gk 1) (gk 0))
            (aref v 16) (gg "i2f" b) (aref v 17) (gg "u2f" b) (aref v 18) (gg "f2h" a)
            (aref v 19) (gg "h2f" b) (aref v 20) (gg "fquant16" a) (aref v 21) (gg "fdiv" a b)
            (aref v 22) (gg "frcp" a) (aref v 23) (gg "fpack-unorm8" a) (aref v 24) (gg "funpack-unorm8" b)
            (aref v 25) (gg "f2i" a) (aref v 26) (gg "f2u" a) (aref v 27) (gg "fsqrt" a) (aref v 28) (gg "frsq" a))
      (gst-finish s w 29))))

(defun gst-graph (k)
  "graph K made (the list above)"
  (declare (type u32 k))
  (setq *gst-mask* 0)
  (cond ((= k 0) (gst-graph-int)) ((= k 1) (gst-graph-gamma)) ((= k 2) (gst-graph-theta))
        ((= k 3) (gst-graph-mem)) ((= k 4) (gst-graph-atomic)) (t (gst-graph-float)))
  nil)
