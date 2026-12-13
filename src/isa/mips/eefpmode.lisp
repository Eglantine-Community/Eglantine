;;;; eefpmode.lisp - the Emotion Engine's float modes declared (src/core/fmode.lisp): its FPU and its VUs leave IEEE 754.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The rules are eefloat.lisp's and fpu.lisp's ([EEUM] ch. 8, [VUUM]); this says them as data. A
;;;; declaration only: no pair reads these modes yet.

(in-package :isa.mips)

(deffloat-mode r5900 :cop1
  :formats (:f32)
  ;; every result truncated, but the quotient and the square root, which a console rounds to nearest
  ;; (fpu.lisp, EE-PACK-NEAR)
  :rounding :rtz
  :rounding-except ((:fdiv . :rne) (:fsqrt . :rne))
  ;; exponent 255 is an ordinary exponent: no infinity, no NaN, the largest magnitude #x7FFFFFFF instead
  :inf-nan :clamp-max
  :nan-rule :none
  :default-nan nil
  ;; exponent 0 is a zero of its sign, as an operand and as a result (below 2^-126: U)
  :denormals :none
  :daz t :ftz t :ftz-tiny :after
  ;; FCR31: the last operation's flags at 17-14 (I D O U), sticky copies at 6-3; no trap
  :exceptions (:slot fcr31 :sticky ((:invalid 6) (:divzero 5) (:overflow 4) (:underflow 3))
               :last ((:invalid 17) (:divzero 16) (:overflow 15) (:underflow 14))
               :traps nil)
  ;; x / 0 is +-MAX with D; 0 / 0 and the root of a negative number I, the root taken of the magnitude
  :invalid-result :magnitude
  ;; MADD.S keeps the product's extra precision in one step (fpu.lisp): not IEEE's fused one
  :fused nil)
