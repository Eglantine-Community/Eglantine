;;;; rt.lisp - src/isel/uxn.lisp's runtime checked: each routine on cells against Lisp's own arithmetic.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; For each operation and each pair of the values below (the edges of the
;;;; widths, the signs, the carries; the shifts' counts and the divisors
;;;; from lists of their own), a program calls the routine on cells
;;;; and halts; src/isa/uxn's interpreter runs it, and its result cell is
;;;; compared with the value Common Lisp computes from the operation's
;;;; definition (mod 2^64, the quotient truncated). The output: the cases
;;;; run and the wrong ones, each with its operands.

(in-package :isel)

(defparameter *rt-values*
  '(0 1 7 255 #x80000000 #xffffffff #x0123456789abcdef #xfedcba9876543210 #x7fffffffffffffff
    #x8000000000000000 #xffffffffffffffff #xffffffffffffffb3))

(defparameter *rt-counts* '(0 1 4 7 8 9 31 32 63 64) "the shifts' counts and the extensions' widths")

(defparameter *rt-divisors* '(1 3 1000 #xffffffff #x7fffffffffffffff #xffffffffffffffff))

(defun rt-s64 (v) (if (logbitp 63 v) (- v (ash 1 64)) v))

(defparameter *rt-ops*
  ;; name, the routine's form ("b" a cell, "n" a byte), the result from a and b (nil: no case)
  `(("add-64" :ab ,(lambda (a b) (+ a b)))
    ("sub-64" :ab ,(lambda (a b) (- a b)))
    ("mul-64" :ab ,(lambda (a b) (* a b)))
    ("and-64" :ab ,(lambda (a b) (logand a b)))
    ("or-64" :ab ,(lambda (a b) (logior a b)))
    ("xor-64" :ab ,(lambda (a b) (logxor a b)))
    ("divu-64" :ab ,(lambda (a b) (and (/= b 0) (truncate a b))))
    ("remu-64" :ab ,(lambda (a b) (and (/= b 0) (rem a b))))
    ("divs-64" :ab ,(lambda (a b) (and (/= b 0) (truncate (rt-s64 a) (rt-s64 b)))))
    ("rems-64" :ab ,(lambda (a b) (and (/= b 0) (rem (rt-s64 a) (rt-s64 b)))))
    ("neg-64" :a ,(lambda (a b) (declare (ignore b)) (- a)))
    ("mov-64" :a ,(lambda (a b) (declare (ignore b)) a))
    ("shl-64" :an ,(lambda (a b) (and (< b 70) (ash a b))))
    ("shr-64" :an ,(lambda (a b) (and (< b 70) (ash a (- b)))))
    ("sar-64" :an ,(lambda (a b) (and (< b 70) (ash (rt-s64 a) (- b)))))
    ("shlv-64" :ab ,(lambda (a b) (and (< b 64) (ash a b))))
    ("shrv-64" :ab ,(lambda (a b) (and (< b 64) (ash a (- b)))))
    ("sarv-64" :ab ,(lambda (a b) (and (< b 64) (ash (rt-s64 a) (- b)))))
    ("zext-64" :an ,(lambda (a b) (and (<= 1 b 64) (ldb (byte b 0) a))))
    ("sext-64" :an ,(lambda (a b) (and (<= 1 b 64) (sext b (ldb (byte b 0) a)))))
    ("eq-64" :flag ,(lambda (a b) (if (= a b) 1 0)))
    ("ltu-64" :flag ,(lambda (a b) (if (< a b) 1 0)))
    ("lts-64" :flag ,(lambda (a b) (if (< (rt-s64 a) (rt-s64 b)) 1 0)))))

(defun rt-cell (label v)
  (format nil "@~A ~{~(~4,'0X~)~^ ~}" label (loop for s from 48 downto 0 by 16 collect (ldb (byte 16 s) v))))

(defun rt-stub (op form)
  "the stub of OP: its call on the cells a, b and d, then BRK"
  (format nil "@case-~A ~A BRK" op
          (ecase form
            (:ab (format nil ";a ;b ;d ~A" op))
            (:a (format nil ";a ;d ~A" op))
            (:an (format nil ";a .rt/n2 LDZ ;d ~A" op))
            (:flag (format nil ";a ;b ~A ;d setb-64" op)))))

;; one ROM: the runtime, a stub for each operation, the cells; the byte operand of a shift is in the
;; zero page's spare byte n2
(defparameter *rt-text*
  (format nil "~{~A~%~}|00f0 @rt/n2 $1~%|0100 BRK~%~{~A~%~}~A~%~A~%~A~%~A~%"
          (ux-zero-page) (mapcar (lambda (o) (rt-stub (first o) (second o))) *rt-ops*)
          *ux-runtime* (rt-cell "a" 0) (rt-cell "b" 0) (rt-cell "d" 0)))

(defparameter *rt-cpu* (isa.uxn:make-uxn))
(defparameter *rt-labels*
  (multiple-value-bind (rom labels) (isa.uxn:uxn-assemble *rt-text*)
    (isa.uxn:uxn-reset *rt-cpu*)
    (dotimes (i (length rom)) (isa.uxn:uxn-set-ram8 (+ #x100 i) (aref rom i)))
    labels))
(defun rt-addr (name) (cdr (assoc name *rt-labels* :test #'string=)))

(defun rt-put (label v)
  (let ((a (rt-addr label))) (dotimes (i 8) (isa.uxn:uxn-set-ram8 (+ a i) (ldb (byte 8 (* 8 (- 7 i))) v)))))

(defvar *rt-insns* 0)
(defun rt-run (op a b)
  "the result cell of OP on A and B, run by the interpreter"
  (rt-put "a" a) (rt-put "b" b) (rt-put "d" #x5555555555555555)
  (isa.uxn:uxn-set-ram8 #xf0 (logand b #xff))
  (setq *rt-insns* (isa.uxn:uxn-eval *rt-cpu* (rt-addr (format nil "case-~A" op)) 100000))
  (let ((d (rt-addr "d")) (v 0)) (dotimes (i 8) (setq v (logior (ash v 8) (isa.uxn:uxn-ram8 (+ d i))))) v))

(let ((cases 0) (wrong 0))
  (dolist (o *rt-ops*)
    (destructuring-bind (op form fn) o
      (dolist (a *rt-values*)
        (dolist (b (cond ((eq form :a) '(0))
                         ;; a quotient runs some 58000 instructions: fewer divisors
                         ((member op '("divu-64" "remu-64" "divs-64" "rems-64") :test #'string=) *rt-divisors*)
                         ((or (eq form :an) (member op '("shlv-64" "shrv-64" "sarv-64") :test #'string=)) *rt-counts*)
                         (t *rt-values*)))
          (let ((want (funcall fn a b)))
            (when want
              (incf cases)
              (let ((got (rt-run op a b)))
                (unless (= got (wrap 64 want))
                  (incf wrong)
                  (when (<= wrong 40)
                    (format t "wrong: ~A ~X ~X: ~X, want ~X~%" op a b got (wrap 64 want)))))))))))
  (format t "~D cases, ~D wrong~%" cases wrong))
