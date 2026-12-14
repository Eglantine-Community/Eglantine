;;;; ival.lisp - ctil in Lisp's 1024-bit integers (tools/ctil/src/ival.lisp) against the Lisp's own
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Random operands of every size, and the edges (0, -1, 2^31 - 1, 2^31, +-2^1023, ...): each operation's
;;;; result against the exact integer of the Lisp that runs this (ECL's are exact; btil's are 1024-bit, and
;;;; those checks stay inside 1023 bits), and OVF against "the exact result needs more than 1023 bits". It
;;;; prints the count of checks and each one that fails.

(in-package :ctil)

(defvar *ivt-seed* 12345)
(defvar *ivt-bad* 0)
(defvar *ivt-n* 0)

(defun ivt-random-bits (bits)
  "a number below 2^BITS, from a 31-bit LCG"
  (let ((v 0))
    (dotimes (i (ceiling bits 31))
      (setq *ivt-seed* (mod (+ (* *ivt-seed* 1103515245) 12345) 2147483648))
      (setq v (logior v (ash (ldb (byte (min 31 (- bits (* 31 i))) 0) *ivt-seed*) (* 31 i)))))
    v))

;;; btil's integers are 1024-bit too, so each expected value is made only where it fits 1023 bits: the
;;; operands' sizes say so before the operation. The overflows are explicit cases (*IVT-OVF*).

(defparameter *ivt-max* (+ (expt 2 1022) (1- (expt 2 1022))) "2^1023 - 1")
(defparameter *ivt-min* (- -1 *ivt-max*) "-2^1023")

(defun ivt-random (&optional (most 1022))
  "a random integer of a random size up to MOST bits, either sign"
  (let* ((bits (1+ (mod (ivt-random-bits 16) most))) (v (ivt-random-bits bits)))
    (if (= (ivt-random-bits 1) 1) (- v) v)))

(defun ivt-set (r v)
  "register R = V, through the heap: V as an object of the heap, then loaded"
  (if (and (>= v 0) (< v (expt 2 31)))
      (iv-load r (h-imm v))
      (let ((h (hp-big)))
        (dotimes (k +big-limbs+) (setf (hps limb (+ (* (h-index h) +big-limbs+) k)) (ldb (byte 32 (* 32 k)) v)))
        (iv-load r h))))

(defun ivt-get (r)
  "the integer of register R, through IV-STORE and the heap"
  (let ((h (iv-store r)))
    (if (h-imm-p h)
        (logand h #x7FFFFFFF)
        (let* ((top (big-limb h (- +big-limbs+ 1))) (v (if (>= top #x80000000) (- top #x100000000) top)))
          (loop for k from (- +big-limbs+ 2) downto 0 do (setq v (+ (* v #x100000000) (big-limb h k))))
          v))))

(defun ivt-check (what a b got ovf want)
  (incf *ivt-n*)
  (unless (and (= ovf 0) (= got want))
    (incf *ivt-bad*)
    (when (< *ivt-bad* 20)
      (format t "~A ~D ~D: got ~D ovf ~D, want ~D~%" what a b got ovf want))))

(defun ivt-small (&rest xs)
  "each of XS fits in 1022 bits"
  (every (lambda (x) (<= (integer-length x) 1022)) xs))

(defun ivt-op (what a b)
  (ivt-set 0 a)
  (ivt-set 1 b)
  (setf (ivs ovf) 0)
  (cond ((string= what "+") (when (ivt-small a b) (iv-add 2 0 1) (ivt-check what a b (ivt-get 2) (ivs ovf) (+ a b))))
        ((string= what "-") (when (ivt-small a b) (iv-sub 2 0 1) (ivt-check what a b (ivt-get 2) (ivs ovf) (- a b))))
        ((string= what "*")
         (when (<= (+ (integer-length a) (integer-length b)) 1022)
           (iv-mul 2 0 1) (ivt-check what a b (ivt-get 2) (ivs ovf) (* a b))))
        ((string= what "neg") (when (ivt-small a) (iv-neg 2 0) (ivt-check what a 0 (ivt-get 2) (ivs ovf) (- a))))
        ((string= what "cmp")
         (ivt-check what a b (iv-cmp 0 1) 0 (cond ((< a b) -1) ((> a b) 1) (t 0))))
        ((string= what "and") (iv-logop 2 0 1 0) (ivt-check what a b (ivt-get 2) 0 (logand a b)))
        ((string= what "ior") (iv-logop 2 0 1 1) (ivt-check what a b (ivt-get 2) 0 (logior a b)))
        ((string= what "xor") (iv-logop 2 0 1 2) (ivt-check what a b (ivt-get 2) 0 (logxor a b)))
        ((string= what "length") (ivt-check what a 0 (iv-length 0) 0 (integer-length a)))
        ((string= what "ash")
         (let ((n (- (mod b 1100) 550)))
           (when (<= (+ (integer-length a) (max n 0)) 1022)
             (iv-shift 2 0 n) (ivt-check what a n (ivt-get 2) (ivs ovf) (ash a n)))))
        ((or (string= what "truncate") (string= what "floor"))
         (unless (or (= b 0) (and (= a *ivt-min*) (= b -1)))
           (let ((fl (if (string= what "floor") 1 0)))
             (iv-divmod 2 3 0 1 fl)
             (multiple-value-bind (q r) (if (= fl 1) (floor a b) (truncate a b))
               (ivt-check what a b (ivt-get 2) (ivs ovf) q)
               (setf (ivs ovf) 0)
               (ivt-check (format nil "~A-rem" what) a b (ivt-get 3) 0 r)))))))

(defparameter *ivt-edges*
  (list 0 1 -1 2 (1- (expt 2 31)) (expt 2 31) (- (expt 2 31)) (1- (expt 2 32)) (expt 2 32) (expt 2 63) (- (expt 2 63))
        (1- (expt 2 64)) (expt 2 64) *ivt-max* *ivt-min* (1+ *ivt-min*) (expt 2 256) (expt 2 510) (- (expt 2 510)) (expt 2 1022) (- (expt 2 1022))))

(defun ivt-ovf (what a b)
  "an operation whose exact result needs more than 1023 bits: OVF must be set"
  (ivt-set 0 a)
  (ivt-set 1 b)
  (setf (ivs ovf) 0)
  (cond ((string= what "+") (iv-add 2 0 1))
        ((string= what "-") (iv-sub 2 0 1))
        ((string= what "*") (iv-mul 2 0 1))
        ((string= what "neg") (iv-neg 2 0))
        ((string= what "ash") (iv-shift 2 0 b))
        ((string= what "truncate") (iv-divmod 2 3 0 1 0))
        ((string= what "floor") (iv-divmod 2 3 0 1 1)))
  (incf *ivt-n*)
  (unless (= (ivs ovf) 1)
    (incf *ivt-bad*)
    (format t "~A ~D ~D: no overflow~%" what a b)))

(defparameter *ivt-ovfs*
  (list (list "+" *ivt-max* 1) (list "+" *ivt-min* -1) (list "+" *ivt-max* *ivt-max*) (list "-" *ivt-min* 1)
        (list "-" *ivt-max* -1) (list "-" 0 *ivt-min*) (list "neg" *ivt-min* 0) (list "*" (expt 2 512) (expt 2 511))
        (list "*" *ivt-min* -1) (list "*" (expt 2 600) (- (expt 2 600))) (list "*" *ivt-max* 2) (list "ash" 1 1023)
        (list "ash" -1 1024) (list "ash" (expt 2 600) 600) (list "truncate" *ivt-min* -1) (list "floor" *ivt-min* -1)))

(defun ivt-run ()
  (rd-reset)
  (dolist (o *ivt-ovfs*) (ivt-ovf (first o) (second o) (third o)))
  ;; the edges that fit: -2^1023 times 1 and -2^1023 times -1 / 2^... as products of the edge
  (ivt-op "*" *ivt-min* 1)
  (ivt-op "*" (- (expt 2 511)) (expt 2 511))
  (ivt-op "ash" -1 -1200)
  (dolist (op '("+" "-" "*" "neg" "cmp" "and" "ior" "xor" "length" "ash" "truncate" "floor"))
    (dolist (a *ivt-edges*)
      (dolist (b *ivt-edges*) (ivt-op op a b)))
    (dotimes (i 60)
      (when (= (mod i 30) 0) (rd-reset))
      (let* ((a (ivt-random)) (b (if (string= op "*") (ivt-random (max 1 (- 1022 (integer-length a)))) (ivt-random))))
        (ivt-op op a b)
        ;; small operands too: the immediates' edges
        (ivt-op op (mod a 100000) (- (mod b 1000) 500)))))
  (format t "ival: ~D checks, ~D wrong~%" *ivt-n* *ivt-bad*))

(ivt-run)
