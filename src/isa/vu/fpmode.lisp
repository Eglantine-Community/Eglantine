;;;; fpmode.lisp - the PS2 vector units' float mode declared (src/core/fmode.lisp): where they leave IEEE 754.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The arithmetic is the EE's (src/isa/mips/eefloat.lisp, [VUUM]); this says it as data, for the upper
;;;; and the lower instructions. A declaration only: no pair reads these modes yet.

(in-package :isa.vu)

(defmacro define-vu-float-mode (isa)
  `(deffloat-mode ,isa :vu
     :formats (:f32)
     ;; every result truncated, the quotient and the square root too (the FPU's round to nearest)
     :rounding :rtz
     :inf-nan :clamp-max
     :nan-rule :none
     :default-nan nil
     :denormals :none
     :daz t :ftz t :ftz-tiny :after
     ;; MAC's per-lane flags (z s u o, 4 bits each) and STATUS's summary with its sticky copies (zs ss us os
     ;; is ds); no trap
     :exceptions (:slot status :sticky ((:zero 6) (:sign 7) (:underflow 8) (:overflow 9) (:invalid 10)
                                        (:divzero 11))
                  :per-lane (mac (:zero 0 4) (:sign 4 4) (:underflow 8 4) (:overflow 12 4))
                  :traps nil)
     :invalid-result :magnitude
     :fused nil))

(define-vu-float-mode vu-upper)
(define-vu-float-mode vu-lower)
