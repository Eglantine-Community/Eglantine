;;;; fnplan.lisp - A64 loops proved and taken as plans, the hooks' :inline forms (src/isel/fnprove.lisp, FN-PLAN).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each function is llvm-mc 23.1.6's words (-triple=aarch64, then llvm-objdump -d), its meaning over the
;;;; AAPCS64 arguments, the el0 model's addresses (39 bits). A byte zero and a byte fill of n passes are
;;;; (:fill dst n 0) and (:fill dst n v); a forward byte copy, its ranges apart in the 39-bit view (:assume),
;;;; is (:move dst src n) with that :assume its guard. No plan: the copy with no :assume (its meaning
;;;; refuted), the zero with no :passes (a plan writes exactly N bytes), and a compare (it returns a value). Each prints its plan and guard, or why there is none.

(in-package :isel)

(defun fpa (x) `(ldb (byte 39 0) (wrap 64 ,x)))

(defparameter *fl-cases*
  (let ((zero '(#xb4000081 #x3800141f #xf1000421 #x54ffffc1 #xd65f03c0))
        (fill '(#xb4000082 #x38001401 #xf1000442 #x54ffffc1 #xd65f03c0))
        (copy '(#xb40000a2 #x38401423 #x38001403 #xf1000442 #x54ffffa1 #xd65f03c0))
        (cmp '(#xb40000e2 #x38401403 #x38401424 #x6b040065 #x540000a1 #xf1000442 #x54ffff61 #x52800000
               #xd65f03c0 #x2a0503e0 #xd65f03c0))
        (copy-loop `(:pass k :at (("X0" (wrap 64 (+ dst k))) ("X1" (wrap 64 (+ src k))) ("X2" (wrap 64 (- n k))))
                     :stores ((8 ,(fpa '(+ dst k)) (wmem-read 8 ,(fpa '(+ src k)))))
                     :exit (= (wrap 64 (- n k 1)) 0) :passes n)))
    `(("bzero: cbz x1, 2f; 1: strb wzr, [x0], #1; subs x1, x1, #1; b.ne 1b; 2: ret" ,zero
       (:args (dst n) :results ()
        :loop (:pass k :at (("X0" (wrap 64 (+ dst k))) ("X1" (wrap 64 (- n k))))
               :stores ((8 ,(fpa '(+ dst k)) 0)) :exit (= (wrap 64 (- n k 1)) 0) :passes n)))
      ("memset: cbz x2, 2f; 1: strb w1, [x0], #1; subs x2, x2, #1; b.ne 1b; 2: ret" ,fill
       (:args (dst v n) :results ()
        :loop (:pass k :at (("X0" (wrap 64 (+ dst k))) ("X2" (wrap 64 (- n k))))
               :stores ((8 ,(fpa '(+ dst k)) (wrap 8 v))) :exit (= (wrap 64 (- n k 1)) 0) :passes n)))
      ("memcpy, the two ranges apart in the 39-bit view" ,copy
       (:args (dst src n) :results () :assume ((>= (wrap 39 (- src dst)) n) (>= (wrap 39 (- dst src)) n))
        :loop ,copy-loop))
      ("memcpy with no :assume" ,copy (:args (dst src n) :results () :loop ,copy-loop))
      ("bzero with no :passes" ,zero
       (:args (dst n) :results ()
        :loop (:pass k :at (("X0" (wrap 64 (+ dst k))) ("X1" (wrap 64 (- n k))))
               :stores ((8 ,(fpa '(+ dst k)) 0)) :exit (= (wrap 64 (- n k 1)) 0))))
      ("memcmp (a result)" ,cmp
       (:args (a b n)
        :results ((if (= n 0) 0 (if (= (wmem-read 8 ,(fpa '(+ a k))) (wmem-read 8 ,(fpa '(+ b k)))) 0
                                    (wrap 32 (- (wmem-read 8 ,(fpa '(+ a k))) (wmem-read 8 ,(fpa '(+ b k))))))))
        :loop (:pass k :at (("X0" (wrap 64 (+ a k))) ("X1" (wrap 64 (+ b k))) ("X2" (wrap 64 (- n k))))
               :exit (or (/= (wmem-read 8 ,(fpa '(+ a k))) (wmem-read 8 ,(fpa '(+ b k))))
                         (= (wrap 64 (- n k 1)) 0))))))))

(dolist (c *fl-cases*)
  (destructuring-bind (name words meaning) c
    (multiple-value-bind (plan guard rows)
        (fn-plan 'isa.a64::a64 'aapcs64 words meaning :decode #'isa.a64:a64-decode :org #x1000)
      (format t "~A~%" name)
      (if plan
          (format t "  plan ~(~S~), guard ~(~S~)~%" plan guard)
          (format t "  no plan: ~A~%" guard))
      (dolist (r rows)
        (when (search "runs no pass" (first r))
          (format t "    ~A: ~(~S~)~%" (first r) (second r)))))))
