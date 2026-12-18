;;;; grvcuda.lisp - grv's minimal CUDA/PTX back end (src/isel/grvcuda.lisp): straight-line graphs compiled to PTX modules, and what it refuses by name.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(defun gct-load (s i) (grv "load" s (grv "const" :imm (* 4 i)) :imm 0))

(defun gct-line (name)
  "compile the graph made (its root given), check PTX header/entry/ret: one line"
  (let ((n (grvcuda-compile)))
    (if (= n 0)
        (format t "~A: refused, why ~D kind ~A~%" name *grvcuda-why*
                (first (nth (1- *grvcuda-why-kind*) (grv-kind-list))))
        (let ((ptx (isa.cuda::cuda-module-text *gc-m*)))
          (unless (and (search ".version 8.0" ptx)
                       (search ".target sm_80" ptx)
                       (search ".visible .entry grv_kernel" ptx)
                       (search "ld.global.u32" ptx)
                       (search "st.global.u32" ptx)
                       (search "ret;" ptx))
            (error "isel_grvcuda: ~A: malformed PTX output:~%~A" name ptx))
          (format t "~A: ~D bytes, ~D instructions, ~D regs, ~D preds~%" name n *gc-insns*
                  (isa.cuda::cudm-next-reg *gc-body*) (isa.cuda::cudm-next-pred *gc-body*))))))

(defmacro gct (name &body body)
  "the graph BODY makes (it returns the stored value; its loads read binding 0's words 0 ..), compiled"
  `(progn (grv-reset)
          (let* ((s (grv "state0" :imm 0)) (a (gct-load s 0)) (b (gct-load s 1)))
            (declare (ignorable a b))
            (grv-stage 0 s) (grv-stage 1 a) (grv-stage 2 b)
            (grv-root (grv "store" (grv-join 3) (grv "const" :imm 8) (progn ,@body) :imm 0))
            (gct-line ,name))))

;; integers: arithmetic, logic, shifts (counts below 32), native predicates into selp, division where divisor
;; is non-zero (or-ed with 1), popcnt and clz
(gct "int" (grv "select" (grv "ult" a b)
                (grv "add" (grv "mul" a b) (grv "xor" a (grv "shl" b (grv "and" a (grv "const" :imm 31)))))
                (grv "add" (grv "udiv" a (grv "or" b (grv "const" :imm 1))) (grv "add" (grv "popcnt" a) (grv "clz" b)))))
;; floats: exact PTX forms (add.f32, mul.f32, div.rn.f32, sqrt.rn.f32), NaN canonicalized to #x7FC00000
(gct "float" (grv "select" (grv "flt" a b) (grv "fmul" (grv "fadd" a b) b) (grv "fdiv" (grv "fsqrt" a) b)))
;; refused by name: a decision (γ), an address that is not a constant, a kind with no exact PTX form
(gct "gamma" (let ((r (grv-region-open)))
               (grv-stage 0 (grv "add" a b)) (grv-region-close r 1)
               (let ((e (grv-region-open)))
                 (grv-stage 0 (grv "sub" a b)) (grv-region-close e 1)
                 (grv-out (grv-gamma (grv "ult" a b) r e) 0 +grv-u32+))))
(gct "dynamic address" (grv "load" (grv "state0" :imm 0) a :imm 0))
(gct "fsin" (grv "fsin" a))
