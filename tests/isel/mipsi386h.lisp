;;;; mipsi386h.lisp - test helpers for R3000A -> IA-32 per-model tiling/cost/xor coverage tests.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(defun mips-i386-result (insn)
  "-> the register field written (nil for a store), the value and the trap
   conditions in the host's terms; nil when INSN has no such result"
  (multiple-value-bind (dest e traps ok) (mips-guest-raw insn)
    (when ok
      (let* ((view (mips-32-view insn))
             (x (host-memory-model (sublis view e :test #'equal) (isel-host :i386) (insn-isa insn))))
        (values dest
                (if (and (consp x) (eq (car x) 'le-store))
                    (list (first x) (second x) (mips-normal (third x) insn 32)
                          (mips-normal `(wrap ,(second x) ,(fourth x)) insn 32))
                    (mips-normal `(wrap 32 ,x) insn 32))
                (mapcar (lambda (tr) (mips-normal `(b2i ,(sublis view tr :test #'equal)) insn 32))
                        traps))))))

(defun mips-i386-tilings (guest)
  "for each instruction of the 32-bit MIPS model GUEST with one GPR result,
   or a store and nothing else: (name cost plan dest guards traps), cost
   and plan nil when the build model's tiles cover none"
  (insn-pair-tilings guest (isel-host :i386) :result #'mips-i386-result
                     :uwidth (lambda (insn) (mips-uwidth insn 32)) :static-fields t))

(defun verify-mips-i386 (guest name plan dest traps samples)
  "VERIFY-INSN-PAIR of GUEST instruction NAME's PLAN, a guest register held
   as its low 32 bits"
  (verify-insn-pair guest (isel-host :i386) name plan dest traps samples
                    :image (lambda (v) (ldb (byte 32 0) v))))

(defun prove-mips-i386 (guest tilings)
  "((name status microseconds) ...): each plan of TILINGS proved equal to
   the value GUEST's instruction writes (its load's value in flight; the
   trap conditions apart) as symexec finds it"
  (prove-insn-pair guest (isel-host :i386) tilings :raw-fn #'mips-guest-raw))

(defun print-mips-i386 (guest &optional (samples 0))
  "every plan of GUEST on the build's i386 model, verified on SAMPLES random
   inputs, then proved; the forms the plans hold, each checked against the
   model"
  (let ((ts (mips-i386-tilings guest)) (*print-pretty* nil) (forms nil))
    (format t "~(~A~) -> i386 (~(~A~), cost model ~(~A~)): ~D tiles~%"
            guest (isa.i386::i386-model) *cost-cpu* (length (i386-tiles)))
    (dolist (x ts)
      (when (second x)
        (dolist (f (i386-plan-forms (third x))) (pushnew f forms))
        (format t "~(~A~) [~D]~{ ~(~A~)~}~@[ unless~{ ~(~A~)~}~]~@[ verified ~A~]~%"
                (first x) (second x) (plan-ssa (third x))
                (mapcar (lambda (tr) (if (and (consp tr) (eq (car tr) 'b2i)) (second tr) tr)) (sixth x))
                (and (> samples 0)
                     (format nil "~D/~D" (verify-mips-i386 guest (first x) (third x) (fourth x) (sixth x) samples)
                             samples)))))
    (format t "~(~A~): ~D instructions with one GPR result or a store, ~D covered~%"
            guest (length ts) (count-if #'second ts))
    (format t "not covered:~{ ~(~A~)~}~%" (mapcar #'first (remove-if #'second ts)))
    (prove-report (format nil "~(~A~) -> i386 (~(~A~))" guest (isa.i386::i386-model)) (prove-mips-i386 guest ts))
    (setq forms (sort forms #'string< :key #'symbol-name))
    (format t "forms of the plans:~{ ~(~A~)~}~%" forms)
    (format t "forms the model ~(~A~) has not:~{ ~(~A~)~}~%" (isa.i386::i386-model)
            (remove-if (lambda (f) (isa.i386::i386-form-in-model-p (isa.i386::i386-form f))) forms))))
