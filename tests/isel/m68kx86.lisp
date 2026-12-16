;; m68000 -> x86-64: the auto pair (src/isel/m68kx86.lisp, autopair.lisp), every instruction searched, its
;; variants sampled and proved; then the plans the Mega Drive's recompiler takes (M68K-X86-TILINGS: one
;; opcode word, registers and state places only), verified on 50 random inputs and proved by SAT (exact
;; register results and 16-bit SR/CCR updates).
(in-package :isel)
(print-auto-pair "m68000 -> x86-64" 'isa.m68k::m68000 (m68kx86-plans) (m68kx86-refusals))
(print-m68k-x86 50)
(print-m68k-x86-proofs)
