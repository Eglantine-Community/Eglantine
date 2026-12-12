;;;; ppcx86m.lisp - PowerPC on x86-64: the host register map.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The first half of the PowerPC -> x86-64 pair (the glue is ppcx86.lisp):
;;;; the register map must be known before emit.lisp loads.
;;;;
;;;; The map is derived from the host's description (regmap.lisp,
;;;; DEFINE-DERIVED-REGMAP; docs/rec.md, "Host registers"): r9 the base of
;;;; guest memory (the unix resolute maps the PS3's 4 GiB effective address
;;;; space flat), r10 the PPU state struct (src/isa/ppc/state.lisp), r11-r15
;;;; the hot aliases, rax rcx rdx rsi rdi r8 rbx rbp scratch. All sixteen XMM
;;;; registers are the vector scratch every guest of a build shares: the SPU's
;;;; float plans take up to fifteen at once (fms and fnms; fm 12, fa 13, fs and
;;;; fma 14). No guest vector register is kept in one across instructions yet
;;;; (vec.lisp), so :vec-alias has none.

(in-package :rec)

(define-derived-regmap :ppu :state isa.ppc::ppu)
