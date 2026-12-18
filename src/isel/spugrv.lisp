;;;; spugrv.lisp - SPU 32-bit lane maps -> core:grv RVSDG nodes (lowered by grvspv or any grv back end).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(spu-lane-map spu-grv-host spu-grv-tilings spu-grv-emit-plan
            prove-spu-grv print-spu-grv-proofs))

  (defun spu-fpscr-write-p (form)
    "True when FORM writes the SPU's FPSCR (float status flags, not modelled on the GPU)."
    (and (consp form) (eq (car form) 'setf) (consp (second form))
         (eq (car (second form)) :rf) (string= (symbol-name (second (second form))) "FPSCR")))

  (defun spu-lane-map (insn)
    "-> (values params body args) of INSN's 32-bit lane map (FPSCR writes dropped, LETs inlined), or nil."
    (labels ((flat (f) (if (and (consp f) (eq (car f) 'progn)) (mapcan #'flat (cdr f)) (list f))))
      (let ((v (lane-write (remove-if #'spu-fpscr-write-p (mapcan #'flat (insn-canon insn))))))
        (when v
          (multiple-value-bind (params body args)
              (lane-map v (mapcar (lambda (f) (cons (first f) (third f))) (insn-fields insn)))
            (when params (values params (let-inline body) args)))))))

  (defun spu-grv-leaf-p (expr kind leaves)
    (if (member expr leaves) (eq kind :u32) (and (integerp expr) (<= 0 expr (if (eq kind :bool) 1 #xFFFFFFFF)))))

  (defun spu-grv-host (&key (lanes 4))
    "Host table covering SPU 32-bit lane maps with grv's :base/:lift kinds, priced via grvspv when loaded."
    (let ((spv-p (and (fboundp 'grvspv-kind-cost) (boundp '*grvspv-kind-plans*) *grvspv-kind-plans*)))
      (list :tiles #'grv-op-tiles :leaf-p #'spu-grv-leaf-p
            :cost (if spv-p
                      (lambda (op kind) (declare (ignore kind)) (or (grvspv-kind-cost op lanes) 1000000))
                      (lambda (op kind) (declare (ignore op kind)) 1000))
            :unify-hook #'grv-op-unify-hook
            :operand (lambda (kind x) (if (eq kind :u32) `(wrap 32 ,x) x)))))

  (defun spu-grv-tilings (&key (lanes 4))
    "For each SPU 32-bit lane map: (name cost ssa plan params args), cost nil when uncovered."
    (let ((*rewrites* (append *rewrites* *grv-op-rewrites*)))
      (mapcar (lambda (x)
                (destructuring-bind (insn cost plan params args) x
                  (list (insn-name insn) cost (and cost (sublis (mapcar #'cons params args) (plan-ssa plan)))
                        plan params args)))
              (lane-tilings (isa-insn-list 'isa.spu::spu) #'spu-lane-map (spu-grv-host :lanes lanes) :u32))))

  (defun spu-grv-emit-plan (plan params)
    "Build a core:grv compute graph for lane PLAN over PARAMS (param 0..k-1 -> store binding 0 offset 0)."
    (grv-reset)
    (let* ((s0 (grv "state0" :imm 0)) (done nil)
           (pnodes (loop for p in params for i from 0 collect (cons p (grv "param" :imm i)))))
      (labels ((emit (p kind)
                 (cond ((eq (car p) :leaf)
                        (let ((x (second p)))
                          (if (integerp x)
                              (if (eq kind :bool) (grv-make (grv-kind "const") +grv-bool+ x 0 0 0 0) (grv "const" :imm x))
                              (cdr (assoc x pnodes)))))
                       ((cdr (assoc p done :test #'equal)))
                       (t (let* ((nm (second p)) (ops (mapcar #'emit (cddddr p) (fourth p)))
                                 (v (grv-node (grv-kind-number nm) (grv-type-number nm) 0
                                              (or (first ops) 0) (or (second ops) 0) (or (third ops) 0) (length ops))))
                            (push (cons p v) done)
                            v)))))
        (grv-root (grv "store" s0 (grv "const" :imm 0) (emit plan :u32) :imm 0)))))

  (defun prove-spu-grv (&key (lanes 4))
    "((name status microseconds) ...) SAT-proving every SPU -> grv lane covering."
    (let ((host (spu-grv-host :lanes lanes)))
      (loop for (name cost ssa plan params args) in (spu-grv-tilings :lanes lanes) when cost
            collect (multiple-value-bind (r us)
                        (timed
                          (multiple-value-bind (p body a) (spu-lane-map (find-insn 'isa.spu::spu name))
                            (declare (ignore a))
                            (let ((h (catch 'unprovable (host-plan-expr plan host))))
                              (if (and (consp h) (eq (car h) :unsupported)) h
                                  (prove-same `(wrap 32 ,body) `(wrap 32 ,h)
                                              :fields (mapcar (lambda (v) (cons v 32)) p))))))
                      (list name r us)))))

  (defun print-spu-grv-proofs () (prove-report "spu -> grv" (prove-spu-grv))))
