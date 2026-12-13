;;;; cost.lisp - the IA-32 cost models (src/isa/i386/cost): every form of the model priced, and some
;;;; prices against their tables ([AGNER], [I486PRM]). A price with a latency of NIL: the table gives none.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.i386)

(defun price (name model)
  (multiple-value-bind (e class) (i386-form-cost (i386-form name) model)
    (format t "  ~(~A~) on ~(~A~): ~(~A~), latency ~A, reciprocal throughput ~A, ~D units~%" name model class
            (cost-lat e) (cost-rtp e) (cost-units e))))

(dolist (model '(intel486 p5 p6 pentm netburst prescott merom))
  (format t "~(~A~):~%" model)
  (dolist (n '(add.r/m32.r32 lea.r32.m shl.r/m32.imm8 shl.r/m32.cl imul.r32.r/m32 div.r/m32 adc.r/m32.r32
               mov.r32.r/m32 bswap.r32 fldcw.m2byte))
    (price n model))
  (let ((n 0) (classless 0))
    (dolist (f (i386-form-list))
      (when (i386-form-in-model-p f)
        (incf n)
        (unless (i386-form-class f) (incf classless))))
    (format t "  ~D forms of the model priced, ~D of them as :libm (no class)~%" n classless)))
;; the U/V pairing's approximation: a pairable ADD costs half of a non-pairable one-clock SETcc
(format t "p5: add ~D units, setcc ~D units~%" (i386-form-cost-units 'add.r/m32.r32 'p5) (i386-form-cost-units 'sete.r/m8 'p5))
