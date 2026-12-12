;;;; spux86m.lisp - the SPU on x86-64: the host register map.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The first half of the SPU -> x86-64 pair (the glue is spux86.lisp): the
;;;; register map must be known before emit.lisp loads. The roles a block's
;;;; trampolines use are the PPU's (a build's guests share them); the SPU's
;;;; registers are 128 bits wide, so no GPR holds one: it has no GPR
;;;; aliases. All sixteen XMM registers are the shared vector scratch (its
;;;; float plans take up to fifteen at once); its vector aliases are
;;;; xmm16-xmm31 on a host with AVX-512VL. Derived from the host's description
;;;; (regmap.lisp, DEFINE-DERIVED-REGMAP).

(in-package :rec)

(define-derived-regmap :spu :state isa.spu::spu)
