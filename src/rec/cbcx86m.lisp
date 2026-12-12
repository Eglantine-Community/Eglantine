;;;; cbcx86m.lisp - the C bitcode on x86-64: the host register map.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The first half of the cbc -> x86-64 pair (the glue is cbcx86.lisp): the
;;;; register map must be known before emit.lisp loads. The roles are the
;;;; PowerPC's (ppcx86m.lisp, docs/rec.md): r9 the base of guest memory (the
;;;; flat memory the bitcode reads, little-endian as x86), r10 the cbc state
;;;; struct (src/isa/cbc/state.lisp), r11-r15 the block's hot guest registers.

(in-package :rec)

(define-derived-regmap :cbc :state isa.cbc::cbc)
