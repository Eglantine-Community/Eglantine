;;;; ps2x86m.lisp - the PS2's VU1 on x86-64: its host register map.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; VU1 (src/isa/vu: a pair of an upper and a lower instruction, 8 bytes, at
;;;; a time) is a second guest of the PS2 build on x86-64, beside the R5900
;;;; (mipsx86m.lisp's :mips); its glue is ps2x86.lisp. The roles a block's
;;;; trampolines use are the R5900's (the guests of a build share them: the
;;;; scratch registers less the host's frame pointer where it holds the
;;;; guest's stack, mipsx86m.lisp); its registers are 128 bits (VF, ACC) or
;;;; 16 (VI), none held in a host register across a block: it has no aliases.

(in-package :rec)

;; derived (regmap.lisp, REGMAP-DERIVE) as the R5900's is: the shared roles the same, the host's frame pointer out
;; of the scratch registers where the machine's stack is direct (the R5900's map holds the guest's stack pointer there)
(define-derived-regmap :vu1 :state isa.vu::vu :stack-host t
  ;; pinned: the rule gives VI (16 bits, the :gpr file) the hot-register aliases; the glue keeps none of its
  ;; registers in a host register across a block
  :pins ((:gpr-alias () "the VU1 glue holds no VI register in a host register"))
  :keys ((:pc-bits 32)))
