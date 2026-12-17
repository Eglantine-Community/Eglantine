;;;; lanegather.lisp - lane maps that move whole lanes of two registers, as their bytes moved (permute.lisp,
;;;; PERM-LANE-GATHER-BYTES, PERM-LANE-GATHER-HOIST).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A64's UZP1, ZIP1 and TRN2 are lane maps over the lanes' LSB-0 indexes, each lane a lane of Vn or Vm at
;;;; an index the lane's own computes, the register chosen by a test of that index (src/isa/a64/vperm.lisp).
;;;; Their bytes moved are a byte gather of two values, which the host's gathers take; the pairwise ADDP and
;;;; SMAXP compute each lane from two such gathers (elements 2e and 2e + 1 of Vm:Vn), a lane map of them.
;;;; For each element size, Q 1 and Q 0 (a 64-bit form: the lanes past its half read past the registers,
;;;; 0):
;;;;  1. the map's bytes (each byte's source register and byte) and the x86-64 plan proved against the map;
;;;;  2. the pairwise maps as lane maps of two gathers, their x86-64 plans proved;
;;;;  3. a lane read at an index a register gives, and three registers, have no such spelling; a map whose
;;;;     gathers move no lane (the identity, a splat: MUL, MLS by element) is not hoisted.

(in-package :isel)

(defun lg-iota (w) (let ((n (floor 128 w))) (loop for k below n sum (ash k (* w k)))))

(defun lg-read (w n off)
  "element 2e + OFF of Vm:Vn, N elements a register (A64's CONCAT-EL)"
  `(let ((k (+ (* 2 l) ,off)) (n ,n)) (if (< k n) (lane-le ,w (:reg 1) k) (lane-le ,w (:reg 2) (- k n)))))

(defun lg-map (w q body)
  (let ((m `(vmap ,w (lambda (l) (wrap ,w ,body)) ,(lg-iota w))))
    (if (= q 0) `(wrap 64 ,m) m)))

(defun lg-shapes (w q)
  (let ((n (* (+ q 1) (floor 64 w))))
    (list (list "uzp1" (lg-map w q (lg-read w n 0)))
          (list "zip1" (lg-map w q `(let ((k (+ (ash l -1) 0))) (if (= (logand l 1) 0) (lane-le ,w (:reg 1) k) (lane-le ,w (:reg 2) k)))))
          (list "trn2" (lg-map w q `(let ((k (+ (- l (logand l 1)) 1))) (if (= (logand l 1) 0) (lane-le ,w (:reg 1) k) (lane-le ,w (:reg 2) k)))))
          (list "addp" (lg-map w q `(let ((x ,(lg-read w n 0)) (y ,(lg-read w n 1))) (+ x y))))
          (list "smaxp" (lg-map w q `(let ((x ,(lg-read w n 0)) (y ,(lg-read w n 1))) (max (sext ,w x) (sext ,w y))))))))

(defun lg-inner (e) (if (and (consp e) (eq (car e) 'wrap) (eql (second e) 64)) (third e) e))

(defun lg-cover (name e)
  "E covered on x86-64 (its forms counted), the plan proved against E"
  (with-isel-host ((isel-host :x86))
    (let ((*uwidth-leaf* (lambda (x) (and (consp x) (eq (car x) :reg) 128))) (*print-pretty* nil))
      (multiple-value-bind (c p) (cover (simp e) :v128 '((:reg 1) (:reg 2)) (make-hash-table :test 'equal))
        (if (null c)
            (format t "  ~A: no cover~%" name)
            (format t "  ~A: ~D forms, ~(~A~)~%" name
                    (length (first (writes-ssa (list (cons '(:v128) p)) (lambda (x) (declare (ignore x)) :v128))))
                    (car (prove-same e (host-plan-expr p (isel-host :x86)) :reg-width 128))))))))

;; 1 and 2. each shape at each size and Q
(let ((*print-pretty* nil) (*uwidth-leaf* (lambda (x) (and (consp x) (eq (car x) :reg) 128))))
  (dolist (q '(1 0))
    (dolist (w '(8 16 32 64))
      (unless (and (= q 0) (= w 64))
        (format t "Q ~D, lanes of ~D bits:~%" q w)
        (dolist (s (lg-shapes w q))
          (destructuring-bind (name e) s
            (let* ((m (lg-inner e)) (bytes (perm-lane-gather-bytes m)) (hoist (perm-lane-gather-hoist m)))
              (cond (bytes
                     (format t "  ~A as its bytes: ~D bytes moved, ~:[the same~;not the same~] by the prover~%"
                             name (if (eq (car bytes) 'logior) (length (cdr bytes)) 1)
                             (not (eq (car (prove-same m bytes :reg-width 128)) :proved))))
                    (hoist
                     (format t "  ~A as a lane map of ~D gathers, ~:[the same~;not the same~] by the prover~%"
                             name (length (cdddr hoist)) (not (eq (car (prove-same m hoist :reg-width 128)) :proved))))
                    (t (format t "  ~A: neither~%" name)))
              (lg-cover name e))))))))

;; 3. what moves no whole lane of at most two registers by the index alone
(let ((*print-pretty* nil) (*uwidth-leaf* (lambda (x) (and (consp x) (eq (car x) :reg) 128))))
  (format t "an index a register gives (a table lookup): ~S~%"
          (perm-lane-gather-bytes `(vmap 8 (lambda (l) (wrap 8 (lane-le 8 (:reg 1) (logand (lane-le 8 (:reg 3) l) 15)))) ,(lg-iota 8))))
  (format t "three registers: ~S~%"
          (perm-lane-gather-bytes `(vmap 32 (lambda (l) (wrap 32 (if (= l 0) (lane-le 32 (:reg 1) 0) (if (= l 1) (lane-le 32 (:reg 2) 0) (lane-le 32 (:reg 3) 0))))) ,(lg-iota 32))))
  (format t "the identity: ~S~%" (perm-lane-gather-bytes `(vmap 16 (lambda (l) (wrap 16 (lane-le 16 (:reg 1) l))) ,(lg-iota 16))))
  ;; a map whose gathers move no lane is left to the lane covers as it is: MUL's lanes, MLS by element's splat
  (format t "a product of two lanes, not hoisted: ~S~%"
          (perm-lane-gather-hoist `(vmap 16 (lambda (l) (wrap 16 (* (lane-le 16 (:reg 1) l) (lane-le 16 (:reg 2) l)))) ,(lg-iota 16))))
  (format t "a product by one lane of a register (a splat), not hoisted: ~S~%"
          (perm-lane-gather-hoist `(vmap 16 (lambda (l) (wrap 16 (- (lane-le 16 (:reg 3) l) (* (lane-le 16 (:reg 1) l) (lane-le 16 (:reg 2) 5)))))
                                         ,(lg-iota 16)))))
