;; AArch32 -> x86-64 over the whole table, as a kit build searches it (src/isel/a32x86.lisp, define-auto-pair):
;; each plan run against the guest instruction on 16 samples (VERIFY-A32), and each plan no sample reaches
;; proved by SAT (a32x86p.lisp). A variant that differs on a sample, or that no sample reaches and SAT does
;; not prove, is named. The plans come from the auto pair's sharded search cache (A32-X86-TILINGS), and are
;; checked across XSPE_CTIL_WORKERS workers too.
(in-package :isel)
(setq *a32-x86-tilings* (a32-x86-tilings))
(x86-tiles)
(let* ((items (loop for x in *a32-x86-tilings*
                    append (loop for v in (cddr x) for j from 1
                                 collect (list (second x) (first x) j v))))
       (checked (worker-map
                 (lambda (it)
                   (destructuring-bind (isa name j v) it
                     (multiple-value-bind (ok n) (verify-a32 isa name v 16)
                       (list (format nil "~(~A~)/~D" name j) ok n
                             (if (= n 0) (car (prove-a32-variant isa name v)) :sampled)))))
                 items :what "the AArch32 plans' check" :name (lambda (it) (second it))))
       (differ (remove-if (lambda (c) (= (second c) (third c))) checked))
       (unchecked (remove-if-not (lambda (c) (and (= (third c) 0) (not (eq (fourth c) :proved)))) checked)))
  (format t "variants that differ from the guest on a sample: ~D~{ ~A~}~%" (length differ) (mapcar #'first differ))
  (format t "variants no sample reaches and SAT does not prove: ~D~{ ~A~}~%" (length unchecked)
          (mapcar #'first unchecked))
  (unless (and (null differ) (null unchecked))
    (error "AArch32 plans that are not the guest's: see above")))
