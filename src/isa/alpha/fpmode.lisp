;;;; fpmode.lisp - the Alpha's IEEE float modes declared (src/core/fmode.lisp): each qualifier set a mode.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The rules are ieee.lisp's ([AAH] 4.7-4.10, its header says what is unverified); this says them as data.
;;;; An instruction's qualifiers choose its mode: the rounding (none: to nearest even, /C toward zero, /M
;;;; toward minus infinity, /D FPCR's DYN field), /U an underflow that traps (else a true zero), /I an
;;;; inexact that traps (only in /SUI), /S software completion, the system finishing what traps. Each
;;;; model of the build (its own ISA, model.lisp) declares them alike. A declaration only: no pair reads
;;;; these modes yet.

(in-package :isa.alpha)

(defmacro define-alpha-float-modes ()
  (let ((common '(:formats (:f32 :f64)
                  ;; a quiet NaN operand gives Fb's NaN when Fb is one, else Fa's; a signalling one is an
                  ;; invalid operation; without /S it traps and Fc is UNPREDICTABLE
                  :nan-rule :last-operand
                  :default-nan :core
                  :snan :trap
                  ;; FPCR.DNZ: a denormal operand reads as a zero of its sign; else it traps (/S completes it)
                  :daz (:fpcr 48) :daz-otherwise :trap
                  :tininess :after
                  :exceptions (:slot fpcr :sticky ((:invalid 52) (:divzero 53) (:overflow 54) (:underflow 55)
                                                   (:inexact 56))
                               :traps (:invalid :divzero :overflow))
                  :inf-nan :ieee
                  :fused nil)))
    `(progn
       ,@(loop for m in (alpha-models)
               for isa = (alpha-model-isa m)
               append (loop for (name rounding underflow inexact) in
                                '((:ieee :rne :zero nil) (:c :rtz :zero nil) (:m :rdn :zero nil)
                                  (:d :dynamic :zero nil) (:su :rne :trap nil) (:sui :rne :trap :trap))
                            collect `(deffloat-mode ,isa ,name
                                       :rounding ,(if (eq rounding :dynamic)
                                                      '(:rne :rtz :rdn :rup :field (58 2) :codes (:rtz :rdn :rne :rup))
                                                      rounding)
                                       ;; without /U a result below the smallest normal is a true zero (+0)
                                       :ftz ,(if (eq underflow :zero) t nil) :ftz-sign :positive
                                       :underflow ,underflow :inexact ,inexact
                                       ,@common))))))

(define-alpha-float-modes)
