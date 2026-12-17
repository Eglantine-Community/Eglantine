;;;; dxilspv.lisp - DXIL through grv onto SPIR-V: each DXIL operation's plan on grv's kinds proved by SAT (grvop.lisp), a sequence of them a module (grvspv.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(defvar *dxilspv-out* nil)

(defun dxilspv-proved (specs what)
  "every operation of SPECS ((op rkind okinds) ...) has a plan on grv's kinds, proved"
  (let ((miss (remove-if (lambda (s) (grv-op-plan (apply #'dxil-op-lambda s) (second s) (third s))) specs)))
    (dolist (s miss) (format t "FAIL dxil->grv ~A: ~S~%" what s))
    (when miss
      (error "isel_dxilspv: only ~D/~D ~A ops proved by SAT" (- (length specs) (length miss)) (length specs) what))
    (format t "dxil->grv ~A: ~D/~D proved by SAT~%" what (length specs) (length specs))))

(dxilspv-proved *dxil-guest-int-ops* "int")
(dxilspv-proved *dxil-guest-float-ops* "float")

;; End-to-end: a sequence of DXIL operations (integer, the bit counts and fields, floats, an ordered compare and a
;; select) as one grv graph, lowered to a SPIR-V compute module
(defun dxilspv-graph ()
  (grv-ops ((r1 "add" :u32 (:u32 :u32) (a b))
            (r2 "bfrev" :u32 (:u32) (r1))
            (r3 "countbits" :u32 (:u32) (r2))
            (r4 "firstbithi" :u32 (:u32) (r3))
            (r5 "ubfe" :u32 (:u32 :u32 :u32) (r1 4 8))
            (r6 "bfi" :u32 (:u32 :u32 :u32 :u32) (8 4 r4 r5))
            (f1 "fadd" :f32 (:f32 :f32) (#x3F800000 #x40000000))
            (f2 "fabs" :f32 (:f32) (f1))
            (f3 "fmad" :f32 (:f32 :f32 :f32) (f2 f1 #x40400000))
            (b1 "fcmp.ord" :bool (:f32 :f32) (f3 f1))
            (r7 "select" :u32 (:bool :u32 :u32) (b1 r6 r1)))
           dxil-op-lambda))

(grv-reset)
(let* ((*grv-group-log2* 0) (n (progn (dxilspv-graph) (grvspv-compile))))
  (unless (and (> n 5) (= (aref *gs-words* 0) #x07230203))
    (error "isel_dxilspv: no SPIR-V module (~D words, why ~D kind ~D)" n *grvspv-why* *grvspv-why-kind*))
  (when *dxilspv-out*
    (file-out-words *dxilspv-out* (loop for i below n collect (aref *gs-words* i))))
  (format t "dxil->grv->spv translate: ok (~D words, ~D bytes)~%" n (* 4 n)))
