;;;; blend.lisp - Direct3D 8's blend of a channel into a narrow target, as measured: what planners match.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; What the D600's 855GM stores in an A1R5G5B5 render target (tests/hostisa/d3d8blnd.c, 2026-12-14: every
;;;; source channel S8 0..255 over every stored field D5 0..31 and mask bit, dither off):
;;;;
;;;;   write      the blend off: stored = (S8 * 31 + 127) / 255, the nearest 5-bit value (all 8192 cases)
;;;;   add, subtract, reverse-subtract with the factors ONE and ZERO: the stored field read as 8 bits by
;;;;              replication (D5 << 3 | D5 >> 2), S8 and it added or subtracted, saturated to 0..255, then the
;;;;              nearest 5-bit value as a write (all 16384 cases of each)
;;;;   mask bit   the alpha channel blends by the same factors and operation (D3D8 has no blend of its own for
;;;;              alpha): the stored bit read as 0 or 255, the result 1 when 128 or more (the blend off: the
;;;;              source alpha's top bit, alphas 0..255 measured)
;;;;
;;;; The other factors multiply, and their products are not described: no fixed-point scheme tried (8-bit
;;;; operands, replicated or shifted, products rounded, floored or shifted by 8 with the operands widened,
;;;; 1 to 6 bits of fraction kept) equals the stored values; the best misses 57 of 8192 by one step. Until
;;;; one does, they are not among *D3D8-BLEND-FACTORS*: no plan uses them. MIN and MAX were not measured.
;;;;
;;;;   (d3d8-blend-channel-form op sf df s8 dv bits sa8 dav abits [alpha]) -> the stored BITS-bit field
;;;;   (d3d8-write-channel-form s8 bits)    -> the stored BITS-bit field with the blend off
;;;;
;;;; S8, SA8: the source channel and alpha, 8-bit forms (a D3DCOLOR's); DV, DAV: the stored fields' values.
;;;; OP SF DF canonical codes, or symbols: then a CASE over D3D8's (for a planner that compiles one function).

(in-package :hostisa.d3d8)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *d3d8-blend-factors* (list (gfx-code blend-factor zero) (gfx-code blend-factor one))
    "the canonical blend factors whose blend is described (measured exact)")

  (defparameter *d3d8-blend-ops*
    (list (gfx-code blend-op add) (gfx-code blend-op subtract) (gfx-code blend-op reverse-subtract))
    "the canonical blend operations described (measured exact)")

  (defun d3d8-choose (x codes fn)
    "FN's form for code X, or for a symbol X a CASE over CODES"
    (if (symbolp x)
        `(case ,x ,@(mapcar (lambda (c) `(,c ,(funcall fn c))) codes) (otherwise 0))
        (funcall fn x)))

  (defun d3d8-widen-form (v bits)
    "the 8-bit value the blend reads a BITS-bit field V as: replicated (BITS 1: 0 or 255)"
    (if (= bits 1) `(* ,v 255) `(logior (ash ,v ,(- 8 bits)) (ash ,v ,(- 8 (* 2 bits))))))

  (defun d3d8-narrow-form (v bits)
    "the nearest BITS-bit value of the 8-bit V (BITS 1: its top bit): (V (2^BITS - 1) + 127) / 255, the
     division as (x + 1 + (x >> 8)) >> 8, equal for x below 65280"
    (if (= bits 1)
        `(ash ,v -7)
        (let ((x `(+ (* ,v ,(- (ash 1 bits) 1)) 127)))
          `(ash (+ ,x 1 (ash ,x -8)) -8))))

  (defun d3d8-blend-term (f x)
    "X under factor F (zero or one)"
    (d3d8-choose f *d3d8-blend-factors*
                 (lambda (f) (cond ((= f (gfx-code blend-factor zero)) 0)
                                   ((= f (gfx-code blend-factor one)) x)
                                   (t (error "d3d8-blend-term: factor ~S is not described" f))))))

  (defun d3d8-blend-form (op sf df s d)
    "the 8-bit blend of S over D (8-bit forms) under OP SF DF, saturated"
    (d3d8-choose op *d3d8-blend-ops*
                 (lambda (op)
                   (let ((ps (d3d8-blend-term sf s)) (pd (d3d8-blend-term df d)))
                     `(min (max ,(cond ((= op (gfx-code blend-op add)) `(+ ,ps ,pd))
                                       ((= op (gfx-code blend-op subtract)) `(- ,ps ,pd))
                                       ((= op (gfx-code blend-op reverse-subtract)) `(- ,pd ,ps))
                                       (t (error "d3d8-blend-form: operation ~S is not described" op)))
                                0)
                           255)))))

  (defun d3d8-blend-channel-form (op sf df s8 dv bits sa8 dav abits &optional alpha)
    "the stored BITS-bit field of a channel: S8 blended over the field's value DV (ALPHA: the alpha channel,
     SA8 over DAV, ABITS bits)"
    (if alpha
        (d3d8-narrow-form (d3d8-blend-form op sf df sa8 (d3d8-widen-form dav abits)) abits)
        (d3d8-narrow-form (d3d8-blend-form op sf df s8 (d3d8-widen-form dv bits)) bits)))

  (defun d3d8-write-channel-form (s8 bits)
    "the stored BITS-bit field of the 8-bit channel S8 with the blend off (BITS 1: the alpha's top bit)"
    (d3d8-narrow-form s8 bits)))
