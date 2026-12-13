;;;; fpmode.lisp - x86-64's SSE and AVX float mode declared (src/core/fmode.lisp): where MXCSR's rules leave IEEE 754.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The rules are fp.lisp's ([SDM] vol. 1, 4.8.3 and 11.5: the SSE NaN rules, DAZ, FTZ, MXCSR's flags); this
;;;; says them as data, for isel. One mode, :mxcsr: MXCSR's fields select its variants. The kit's code
;;;; runs under MXCSR's reset value (1F80h: round to nearest even, no DAZ, no FTZ, every exception masked),
;;;; the mode the host's float tiles are made under (src/isel/x86vec.lisp).

(in-package :isa.x86)

(deffloat-mode x86 :mxcsr
  :formats (:f16 :f32 :f64)
  :control (mxcsr (rc 13 2) (ftz 15 1) (daz 6 1))
  :rounding (:rne :rdn :rup :rtz :field (13 2) :codes (:rne :rdn :rup :rtz))
  ;; [SDM] table 4-7: of two NaN operands the first (the destination's) quieted; of one, that one quieted
  :nan-rule :first-operand
  ;; the QNaN floating-point indefinite: sign 1, the exponent's ones, the fraction's top bit
  :default-nan ((:f16 . #xFE00) (:f32 . #xFFC00000) (:f64 . #xFFF8000000000000))
  :snan :quieted
  :daz (6) :daz-flag nil
  :ftz (15) :ftz-tiny :after
  :tininess :after
  :exceptions (:slot mxcsr :sticky ((:invalid 0) (:denormal 1) (:divzero 2) (:overflow 3) (:underflow 4)
                                    (:inexact 5))
               :traps (7 12))
  :inf-nan :ieee
  :denormals :ieee
  :fused t)
