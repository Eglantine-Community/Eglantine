;;;; proveguard.lisp - the prover where a value or a store is read only where an assumption or a choice holds.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; src/isel/prove.lisp: a shift in an exact context by a count whose vector is wider than its values
;;;; (BV-COUNT-BOUND: A64's DecodeBitMasks, (ones (ash 1 len))), bounded by what the assumption allows;
;;;; a store that is a static choice of stores (BLAST-STORE: a plan's :static, the branch of no cover
;;;; 0). What the prover cannot bound or blast stays unsupported, never proved.
(in-package :isel)

(defun show (what r)
  (let ((*print-pretty* nil))
    (format t "~A: ~(~A~)~@[ ~S~]~%" what (car r) (second r))))

;; 1. DecodeBitMasks' replicating factor: (ash 1 k) is a vector of 65 bits, its values 2 to 32 where
;;    1 <= k <= 5, so (ones (ash 1 k)) shifts by a count of 6 bits there
(show "the replicating factor of an element of 2^k bits, 1 <= k <= 5, is its table"
      (prove-same '(floor 4294967295 (ones (ash 1 k)))
                  '(if (= k 1) 1431655765 (if (= k 2) 286331153 (if (= k 3) 16843009 (if (= k 4) 65537 1))))
                  :fields '((k . 6)) :assume '(and (>= k 1) (<= k 5))))
(show "the same, one entry wrong (false)"
      (list (car (prove-same '(floor 4294967295 (ones (ash 1 k)))
                             '(if (= k 1) 1431655765 (if (= k 2) 286331153 (if (= k 3) 16843009 (if (= k 4) 65536 1))))
                             :fields '((k . 6)) :assume '(and (>= k 1) (<= k 5))))))
(show "the same for any k of 6 bits (a shift by up to 2^63: not proved)"
      (prove-same '(floor 4294967295 (ones (ash 1 k)))
                  '(if (= k 1) 1431655765 (if (= k 2) 286331153 (if (= k 3) 16843009 (if (= k 4) 65537 1))))
                  :fields '((k . 6))))

;; 2. a store whose plan is a static choice
(show "a store, its plan a choice whose other branch the assumption leaves out"
      (prove-store-same '(mem-write 32 (:reg a) (:reg b))
                        '(if (= f 1) 0 (mem-write 32 (:reg a) (:reg b)))
                        :fields '((f . 1)) :assume '(= f 0)))
(show "the same with no assumption (a branch with no store: not proved)"
      (prove-store-same '(mem-write 32 (:reg a) (:reg b))
                        '(if (= f 1) 0 (mem-write 32 (:reg a) (:reg b)))
                        :fields '((f . 1))))
(show "a store at a + 4f, a choice of two stores"
      (prove-store-same '(mem-write 32 (+ (:reg a) (* 4 f)) (:reg b))
                        '(if (= f 1) (mem-write 32 (+ (:reg a) 4) (:reg b)) (mem-write 32 (:reg a) (:reg b)))
                        :fields '((f . 1))))
(show "the same, its branches swapped (false)"
      (list (car (prove-store-same '(mem-write 32 (+ (:reg a) (* 4 f)) (:reg b))
                                   '(if (= f 1) (mem-write 32 (:reg a) (:reg b)) (mem-write 32 (+ (:reg a) 4) (:reg b)))
                                   :fields '((f . 1))))))
(show "a choice of stores of 4 and 2 bytes (not proved)"
      (prove-store-same '(mem-write 32 (:reg a) (:reg b))
                        '(if (= f 1) (mem-write 16 (:reg a) (:reg b)) (mem-write 32 (:reg a) (:reg b)))
                        :fields '((f . 1))))
