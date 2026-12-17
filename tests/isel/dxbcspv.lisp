;;;; dxbcspv.lisp - DXBC through grv onto SPIR-V: each DXBC operation's plan on grv's kinds proved by SAT (grvop.lisp), a sequence of them a module (grvspv.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(defvar *dxbcspv-out* nil)

(defun dxbcspv-proved (specs what)
  "every operation of SPECS ((op rkind okinds) ...) has a plan on grv's kinds, proved"
  (let ((miss (remove-if (lambda (s) (grv-op-plan (apply #'dxbc-op-lambda s) (second s) (third s))) specs)))
    (dolist (s miss) (format t "FAIL dxbc->grv ~A: ~S~%" what s))
    (when miss
      (error "isel_dxbcspv: only ~D/~D ~A ops proved by SAT" (- (length specs) (length miss)) (length specs) what))
    (format t "dxbc->grv ~A: ~D/~D proved by SAT~%" what (length specs) (length specs))))

;; DXBC's scalar operations (dxbc.lisp), but imul.hi and umul.hi (two results each)
(dxbcspv-proved (remove-if (lambda (s) (member (first s) '("imul.hi" "umul.hi") :test #'string=)) (dxbc-int-ops)) "int")
(dxbcspv-proved (dxbc-float-ops) "float")

;; End-to-end: a sequence of DXBC operations (integer, masked shifts, udiv.q's guard, firstbit_shi, ubfe, ibfe, bfi,
;; and floats on inputs, not constants, so that they are not folded when the graph is made) as one grv graph,
;; lowered to a SPIR-V compute module; the last result, stored, reads every operation
(defun dxbcspv-graph ()
  (grv-ops ((r1 "iadd" :u32 (:u32 :u32) (a b))
            (r2 "imad" :u32 (:u32 :u32 :u32) (r1 a 3))
            (r3 "bfrev" :u32 (:u32) (r2))
            (r4 "countbits" :u32 (:u32) (r3))
            (r5 "firstbit_shi" :u32 (:u32) (r4))
            (r6 "ubfe" :u32 (:u32 :u32 :u32) (8 4 r1))
            (r7 "ibfe" :u32 (:u32 :u32 :u32) (8 4 r2))
            (r8 "bfi" :u32 (:u32 :u32 :u32 :u32) (8 4 r5 r6))
            (r9 "udiv.q" :u32 (:u32 :u32) (r8 b))
            (f1 "add" :f32 (:f32 :f32) (x y))
            (f2 "frc" :f32 (:f32) (f1))
            (f3 "mad" :f32 (:f32 :f32 :f32) (f2 f1 #x40400000))
            (f4 "round_ne" :f32 (:f32) (f3))
            (r10 "lt" :u32 (:f32 :f32) (f4 f1))
            (r11 "movc" :u32 (:u32 :u32 :u32) (r10 r9 r7))
            ;; the stored value reads both of the select's operands too
            (r12 "xor" :u32 (:u32 :u32) (r11 r9))
            (r13 "xor" :u32 (:u32 :u32) (r12 r7)))
           dxbc-op-lambda))

(grv-reset)
(let* ((*grv-group-log2* 0) (n (progn (dxbcspv-graph) (grvspv-compile))))
  (unless (and (> n 5) (= (aref *gs-words* 0) #x07230203))
    (error "isel_dxbcspv: no SPIR-V module (~D words, why ~D kind ~D)" n *grvspv-why* *grvspv-why-kind*))
  (when *dxbcspv-out*
    (file-out-words *dxbcspv-out* (loop for i below n collect (aref *gs-words* i))))
  (format t "dxbc->grv->spv translate: ok (~D words, ~D bytes, ~D grv nodes live)~%" n (* 4 n)
          (loop for x below *grv-n* count (grv-live-p x))))
