;;;; sigmatch.lisp - the signature matcher's tree against the naive scan, on a synthetic segment.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Twelve patterns of 32-bit words (shared prefixes, wildcards, a capture that must be equal in two words,
;;;; one a prefix of another) are planted in a segment of 4096 random words, each a few times, with near
;;;; misses (one cared-for bit flipped, the capture unequal). The tree's scan (src/core/sigmatch.lisp), at
;;;; every position and with its shifts, and the naive scan (every pattern at every position) must give the same
;;;; hits, in the same order; each scan's words read are counted.

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *smt-seed* 12345)
  (defun smt-rand ()
    (setq *smt-seed* (ldb (byte 32 0) (+ (* *smt-seed* 1664525) 1013904223)))
    *smt-seed*)
  (defparameter *smt-pats*
    (list (list (sigmatch-hex "27BDFF??") (sigmatch-hex "AFBF00??") (sigmatch-hex "0C??????") '(0 0) (list #x8FBF0000 #xFFFF0000))
          (list (sigmatch-hex "27BDFF??") (sigmatch-hex "AFBF00??") (sigmatch-hex "0C??????") (list #x00000000 #xFFFFFFFF))
          (list (sigmatch-hex "27BDFF??") (sigmatch-hex "AFB000??") (sigmatch-hex "00808025"))
          (list (sigmatch-hex "40024800") (sigmatch-hex "03E00008") (sigmatch-hex "00000000"))
          (list (sigmatch-hex "40026000") (sigmatch-hex "03E00008") (sigmatch-hex "00000000"))
          (list (sigmatch-hex "40026000") (sigmatch-hex "03E00008"))
          ;; a capture: the register of word 0 (bits 16-20) equal to the one of word 2 (bits 21-25)
          (list (list #x3C000000 #xFFE00000 '((r 16 5))) '(0 0) (list #x8C000000 #xFC000000 '((r 21 5))))
          (list (sigmatch-hex "18A0????") (sigmatch-hex "240B2000") (sigmatch-hex "00A0??2B"))
          (list (sigmatch-hex "????????") (sigmatch-hex "03E00008") (sigmatch-hex "24020001"))
          (list (sigmatch-hex "1000????") (sigmatch-hex "00000000") (sigmatch-hex "1000????") (sigmatch-hex "00000000"))
          (list (sigmatch-hex "8C82????") (sigmatch-hex "8C83????") (sigmatch-hex "00431021") (sigmatch-hex "03E00008"))
          (list (sigmatch-hex "8C82????") (sigmatch-hex "8C83????") (sigmatch-hex "00431023") (sigmatch-hex "03E00008"))))

  (defun smt-instance (p)
    "words that match P: each cared-for bit as the pattern says, the rest random; a capture's fields equal"
    (let ((ws (mapcar (lambda (w) (logior (first w) (logand (smt-rand) (logand #xFFFFFFFF (lognot (second w)))))) p))
          (v (logand (smt-rand) 31)))
      (loop for w in p for k from 0
            do (dolist (c (third w))
                 (setf (nth k ws) (dpb v (byte (third c) (second c)) (nth k ws)))))
      ws))

  (defun smt-segment ()
    (let ((seg (loop repeat 4096 collect (smt-rand))))
      (dotimes (i 60)
        (let* ((p (nth (mod (smt-rand) (length *smt-pats*)) *smt-pats*))
               (at (mod (smt-rand) (- 4096 8)))
               (ws (smt-instance p)))
          ;; every third planting a near miss: one cared-for bit flipped
          (when (= (mod i 3) 2)
            (let* ((k (position-if (lambda (w) (/= (second w) 0)) p))
                   (m (second (nth k p))) (b (loop for b from 0 below 32 when (logbitp b m) return b)))
              (setf (nth k ws) (logxor (nth k ws) (ash 1 b)))))
          (loop for w in ws for k from 0 do (setf (nth (+ at k) seg) w))))
      seg)))

(defmacro smt-define ()
  `(progn
     (declaim (type (simple-array (unsigned-byte 32) (4096)) *smt-seg*))
     (defparameter *smt-seg* (make-array 4096 :element-type '(unsigned-byte 32) :initial-contents ',(smt-segment)))
     (defsigmatch smt smt-rd 4 256 ,@*smt-pats*)))

(declaim (type u64 *smt-reads*))
(defparameter *smt-reads* 0 "the words the scans read")
(defmacro smt-rd (a) `(progn (setq *smt-reads* (+ *smt-reads* 1)) (aref *smt-seg* (floor ,a 4))))

(smt-define)

(defun smt-run ()
  (let ((pats (make-array 256 :element-type '(unsigned-byte 32) :initial-element 0))
        (addrs (make-array 256 :element-type '(unsigned-byte 64) :initial-element 0))
        (n 0))
    (declare (type (unsigned-byte 32) n))
    (let ((tree (sigmatch-tree *smt-pats* (loop for i below (length *smt-pats*) collect i) nil)))
      (multiple-value-bind (shifts cap) (sigmatch-shifts *smt-pats* tree)
        (format t "sigmatch: the root reads word ~D under ~8,'0X; the shifts: ~{~A~^, ~}~%" (second tree) (third tree)
                (append (mapcar (lambda (e) (format nil "~8,'0X by ~D" (car e) (cdr e))) shifts)
                        (list (format nil "any other key by ~D" cap))))))
    (setq *smt-reads* 0 n (smt-scan 0 16384 1))
    (dotimes (i n) (setf (aref pats i) (aref *smt-hit-pat* i) (aref addrs i) (aref *smt-hit-addr* i)))
    (format t "sigmatch: naive ~D hits, ~D words read for 4096 positions~%" n *smt-reads*)
    (dolist (mode '(2 0))
      (setq *smt-reads* 0)
      (let ((m (smt-scan 0 16384 mode)) (same 1))
        (declare (type (unsigned-byte 32) m same))
        (unless (= m n) (setq same 0))
        (dotimes (i (min n m))
          (unless (and (= (aref pats i) (aref *smt-hit-pat* i)) (= (aref addrs i) (aref *smt-hit-addr* i)))
            (setq same 0)))
        (format t "sigmatch: ~A ~D hits, ~D words read, ~A~%"
                (if (= mode 2) "tree at every position" "tree and shifts") m *smt-reads*
                (if (= same 1) "the same" "DIFFERENT"))))
    (dotimes (i n)
      (format t "  pattern ~D at ~X~%" (aref *smt-hit-pat* i) (aref *smt-hit-addr* i)))))

(smt-run)
