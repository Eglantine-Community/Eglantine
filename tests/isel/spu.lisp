;; SPU -> grv -> SPIR-V: SPU 32-bit lane maps lowered to core:grv RVSDG nodes
;; (src/isel/spugrv.lisp) and compiled to SPIR-V compute modules (src/isel/grvspv.lisp)
(in-package :isel)
(let* ((ts (spu-grv-tilings))
       (total (length (isa-insn-list 'isa.spu::spu)))
       (one-op 0) (lowered 0) (uncovered nil) (*print-pretty* nil))
  (dolist (x ts)
    (destructuring-bind (name cost ssa plan params args) x
      (declare (ignore args))
      (if (null cost)
          (push name uncovered)
          (progn
            (when (= (length ssa) 1) (incf one-op))
            (spu-grv-emit-plan plan params)
            (let ((nwords (grvspv-compile)))
              (when (or (= nwords 0) (/= *grvspv-why* 0) (/= (aref *gs-words* 0) #x07230203))
                (error "~A: grvspv-compile failed (words ~D why ~D kind ~D)"
                       name nwords *grvspv-why* *grvspv-why-kind*))
              (when (/= *gs-approx* 0)
                (error "~A: unexpected approximate SPIR-V nodes (~D)" name *gs-approx*))
              (incf lowered)
              (format t "~(~A~): ~D nodes, ~D words, ~D grv ops~%"
                      name *grv-n* nwords (length ssa)))))))
  (format t "spu: ~D instructions, ~D 32-bit lane maps, ~D lowered to grv -> SPIR-V (~D single-op)~%"
          total (length ts) lowered one-op)
  (format t "uncovered lane maps:~{ ~(~A~)~}~%" (nreverse uncovered)))
