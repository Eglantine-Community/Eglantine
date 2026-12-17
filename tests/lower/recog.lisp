;;;; recog.lisp - loops ctil recognises as independent from their accesses, and loops it does not
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;; No loop here says (declare (independent)). With --recognise, ctil proves from the code which loops
;; have iterations that touch apart elements (tools/btil/src/recog.inc) and plans those as independent
;; loops; --indep-debug says each answer (lower_recog_debug). The sums are ECL's: the recognised loops
;; compute what the ordinary loops do (lower_recog).
;;   rc-rows      row I of a 16-wide table, each element of it: static
;;   rc-chains    chain C's own 12 slots of three pools (rows C, C + 64, C + 128) and its own counters: the
;;                rows of two chains meet past 64 chains, so its count is guarded (hybrid); run with 60
;;                chains (the guard holds) and with 100 (it does not: the ordinary loop)
;;   rc-scratch   chain C's scratch row of LEN slots, LEN a counter of the store it does not write: apart
;;                while LEN is at most the row (hybrid, the bound found by the search); run with LEN 9 and 14
;;   rc-gather    each iteration reads every element and writes its own: static
;;   rc-sum       a sum into one value every iteration shares: dependent
;;   rc-shift     element I + 1 from element I: dependent
;;   rc-window    an index loaded from the table (not bounded below the row): dependent
;;   rc-reduce    a count, a bit mask and a largest value, each only accumulated into in the body: static
;;                with three reductions, each worker's parts merged after the loop; run with 250 iterations
;;                of some thousand cycles (the workers' plan) and with 3 (the ordinary loop)
;;   rc-unreduce  a sum the body also reads for an index: dependent (assigns a variable around it)
(in-package :core)

(defconstant +rc-row+ 12)
(declaim (type (simple-array (unsigned-byte 32) (4096)) *rc-tab*)
         (type (simple-array (unsigned-byte 32) (256)) *rc-out*)
         (type (simple-array (unsigned-byte 8) (4096)) *rc-ix*))
(defvar *rc-tab* (make-array 4096 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *rc-out* (make-array 256 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *rc-ix* (make-array 4096 :element-type '(unsigned-byte 8) :initial-element 0))
(declaim (type (simple-array (unsigned-byte 8) (6)) *rc-n*))
(defvar *rc-n* (make-array 6 :element-type '(unsigned-byte 8) :initial-contents '(60 100 9 14 250 3))
  "the counts, from an array: a constant argument would specialise the function to a constant count")

(defstruct (rcs (:conc-name rcs-))
  (len 0 :type (unsigned-byte 32))
  (pool (make-array 3072 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (3072)))
  (seen (make-array 256 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (256)))
  (tmp (make-array 3084 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (3084))))
(declaim (type rcs *rcs*))
(defvar *rcs* (make-rcs))

(defun rc-rows (n)
  (declare (type (unsigned-byte 8) n))
  (dotimes (i n)
    (dotimes (j 16)
      (setf (aref *rc-tab* (+ (* i 16) j)) (logand (+ (* i 31) j) #xFFFF))))
  (let ((s 0))
    (declare (type (unsigned-byte 64) s))
    (dotimes (k 4096) (setq s (logand (+ (* s 7) (aref *rc-tab* k)) #xFFFFFFFFFF)))
    s))

(defun rc-prog (p v)
  "pool row P: its 12 slots from V"
  (declare (type (unsigned-byte 16) p) (type (unsigned-byte 32) v))
  (dotimes (k +rc-row+)
    (setf (aref (rcs-pool *rcs*) (+ (* p +rc-row+) k)) (logand (+ v k) #xFFFFFFFF))))

(defun rc-work (c)
  "a hash of C in 512 rounds: an iteration of some thousand cycles"
  (declare (type (unsigned-byte 32) c))
  (let ((h (+ c 1)))
    (declare (type (unsigned-byte 32) h))
    (dotimes (r 512) (setq h (logand (+ (* h 2654435761) r) #xFFFFFFFF)))
    h))

(defun rc-chain (c)
  (declare (type (unsigned-byte 32) c))
  (rc-prog c (rc-work c))
  (rc-prog (+ c 64) (* c 5))
  (rc-prog (+ c 128) (+ (aref (rcs-pool *rcs*) (* c +rc-row+)) 1))
  (setf (aref (rcs-seen *rcs*) c) (+ c 1))
  0)

(defun rc-chains (n)
  (declare (type (unsigned-byte 8) n))
  (dotimes (c n) (rc-chain c))
  (let ((s 0))
    (declare (type (unsigned-byte 64) s))
    (dotimes (k 3072) (setq s (logand (+ (* s 5) (aref (rcs-pool *rcs*) k)) #xFFFFFFFFFF)))
    (dotimes (k 256) (setq s (logand (+ s (aref (rcs-seen *rcs*) k)) #xFFFFFFFFFF)))
    s))

(defun rc-scratch-one (c)
  (declare (type (unsigned-byte 32) c))
  (let ((t0 (* c +rc-row+)))
    (declare (type (unsigned-byte 32) t0))
    (dotimes (i (rcs-len *rcs*))
      (setf (aref (rcs-tmp *rcs*) (+ t0 i)) (logand (* (+ c 1) (+ i 7)) #xFFFF)))
    0))

(defun rc-scratch (n len)
  (declare (type (unsigned-byte 8) n) (type (unsigned-byte 4) len))
  (setf (rcs-len *rcs*) len)
  (dotimes (c n) (rc-scratch-one c))
  (let ((s 0))
    (declare (type (unsigned-byte 64) s))
    (dotimes (k 3084) (setq s (logand (+ (* s 3) (aref (rcs-tmp *rcs*) k)) #xFFFFFFFFFF)))
    s))

(defun rc-gather (n)
  (declare (type (unsigned-byte 8) n))
  (dotimes (i n)
    (let ((s 0))
      (declare (type (unsigned-byte 32) s))
      (dotimes (k 4096) (setq s (logand (+ (* s 3) (aref *rc-tab* k) i) #xFFFFFFFF)))
      (setf (aref *rc-out* i) s)))
  (let ((s 0))
    (declare (type (unsigned-byte 64) s))
    (dotimes (k 256) (setq s (logand (+ (* s 3) (aref *rc-out* k)) #xFFFFFFFFFF)))
    s))

(defvar *rc-total* 0)
(declaim (type (unsigned-byte 32) *rc-total*))

(defun rc-sum (n)
  (declare (type (unsigned-byte 8) n))
  (setq *rc-total* 0)
  (dotimes (i n) (setq *rc-total* (logand (+ *rc-total* (aref *rc-tab* i)) #xFFFFFFFF)))
  *rc-total*)

(defun rc-shift (n)
  (declare (type (unsigned-byte 8) n))
  (dotimes (i n) (setf (aref *rc-out* (+ i 1)) (logand (+ (aref *rc-out* i) 1) #xFFFFFFFF)))
  (aref *rc-out* n))

(defun rc-window (n)
  (declare (type (unsigned-byte 8) n))
  (dotimes (c n)
    (setf (aref (rcs-tmp *rcs*) (+ (* c +rc-row+) (aref *rc-ix* c))) c))
  (aref (rcs-tmp *rcs*) 0))

(defun rc-reduce (n)
  "how many rows hash above half, their hashes' bits together, the largest: three reductions"
  (declare (type (unsigned-byte 8) n))
  (let ((hits 0) (bits 0) (top 0))
    (declare (type (unsigned-byte 32) hits bits top))
    (dotimes (i n)
      (let ((h (rc-work i)))
        (declare (type (unsigned-byte 32) h))
        (when (> h #x7FFFFFFF) (incf hits))
        (setq bits (logior bits (logand h #xFF)))
        (setq top (max top h))))
    (logand (+ (* hits 1000003) (* bits 7919) top) #xFFFFFFFFFF)))

(defun rc-unreduce (n)
  (declare (type (unsigned-byte 8) n))
  (let ((s 0))
    (declare (type (unsigned-byte 8) s))
    (dotimes (i n)
      (setf (aref *rc-out* (+ s 128)) i)
      (setq s (logand (+ s 1) #x7F)))
    s))

(define-entry main "main" ()
  (host-write-string "rows ") (host-write-udec (rc-rows 200)) (host-newline)
  (host-write-string "chains ") (host-write-udec (rc-chains (aref *rc-n* 0))) (host-newline)
  (host-write-string "chains ") (host-write-udec (rc-chains (aref *rc-n* 1))) (host-newline)
  (host-write-string "scratch ") (host-write-udec (rc-scratch 200 (aref *rc-n* 2))) (host-newline)
  (host-write-string "scratch ") (host-write-udec (rc-scratch 200 (aref *rc-n* 3))) (host-newline)
  (host-write-string "gather ") (host-write-udec (rc-gather 250)) (host-newline)
  (host-write-string "sum ") (host-write-udec (rc-sum 100)) (host-newline)
  (host-write-string "shift ") (host-write-udec (rc-shift 100)) (host-newline)
  (host-write-string "window ") (host-write-udec (rc-window 30)) (host-newline)
  (host-write-string "reduce ") (host-write-udec (rc-reduce (aref *rc-n* 4))) (host-newline)
  (host-write-string "reduce ") (host-write-udec (rc-reduce (aref *rc-n* 5))) (host-newline)
  (host-write-string "unreduce ") (host-write-udec (rc-unreduce 100)) (host-newline))
