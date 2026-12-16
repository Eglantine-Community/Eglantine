;;;; fnprove.lisp - leaf functions of A64 code proved equal to declared meanings as one unit (src/isel/fnprove.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each function is llvm-mc 23.1.6's words (-triple=aarch64 -filetype=obj, then llvm-objdump -d), its meaning
;;;; written over the AAPCS64 arguments. Proved: an add, a scaled sum through a temporary register (x8, and a
;;;; shift that the description gives as UBFM), a 32-bit multiply, a copy of a word between two pointers (a load
;;;; and a store, their addresses as the el0 model computes them: 39 bits). Not: a subtract declared as an add
;;;; (refuted, with its counterexample), a function that changes the callee-saved x19 (refuted), and three
;;;; refused: one that calls, one that branches, one that reads memory after a store. Each prints its verdict
;;;; and its rows.

(in-package :isel)

;; the el0 model's view of an address: its low 39 bits (src/isa/a64/ldst.lisp)
(defun fpa (x) `(ldb (byte 39 0) (wrap 64 ,x)))

(defparameter *fp-cases*
  `(("add2: add x0, x0, x1; ret" (#x8b010000 #xd65f03c0)
     (:args (a b) :results ((wrap 64 (+ a b)))))
    ("scale: add x8, x0, x1; lsl x0, x8, #2; ret" (#x8b010008 #xd37ef500 #xd65f03c0)
     (:args (a b) :results ((wrap 64 (* 4 (+ a b))))))
    ("mul32: mul w0, w0, w1; ret" (#x1b017c00 #xd65f03c0)
     (:args (a b) :results ((wrap 32 (* a b)))))
    ("copyword: ldr x8, [x0, #8]; str x8, [x1]; ret" (#xf9400408 #xf9000028 #xd65f03c0)
     (:args (src dst) :results () :stores ((64 ,(fpa 'dst) (wmem-read 64 ,(fpa '(+ src 8)))))))
    ("sub2 declared as an add: sub x0, x0, x1; ret" (#xcb010000 #xd65f03c0)
     (:args (a b) :results ((wrap 64 (+ a b)))))
    ("clob19: mov x19, x0; add x0, x19, #1; ret" (#xaa0003f3 #x91000660 #xd65f03c0)
     (:args (a) :results ((wrap 64 (+ a 1)))))
    ("call: bl call; ret" (#x94000000 #xd65f03c0)
     (:args () :results ()))
    ("branch: cbz x0, 1f; add x0, x0, #1; 1: ret" (#xb4000040 #x91000400 #xd65f03c0)
     (:args (a) :results ((wrap 64 (+ a 1)))))
    ("storeload: str x1, [x0]; ldr x0, [x2]; ret" (#xf9000001 #xf9400040 #xd65f03c0)
     (:args (p v q) :results ((wmem-read 64 ,(fpa 'q))) :stores ((64 ,(fpa 'p) v))))))

(dolist (c *fp-cases*)
  (destructuring-bind (name words meaning) c
    (multiple-value-bind (verdict rows)
        (fn-prove 'isa.a64::a64 'aapcs64 words meaning :decode #'isa.a64:a64-decode :org #x1000)
      (format t "~A~%  ~(~S~)~%" name verdict)
      (dolist (r rows)
        (format t "    ~A: ~(~S~)~%" (first r) (second r))))))
