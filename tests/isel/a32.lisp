;; AArch32 -> x86-64: covering what A32, T32 and T16 instructions write with
;; x86-64 forms (src/isel/a32x86.lisp), each covering checked against the
;; guest instruction on random inputs, under its ITSTATE and its cond AL
(in-package :isel)
(print-a32-x86 8)
;; the conditions the recompiler tests before a conditional instruction
(dolist (c (a32-cond-plans :x86))
  (format t "cond ~D [~D]~{ ~S~}~%" (first c) (second c) (plan-ssa (third c))))
;; IT's ITSTATE, an expression of its fields
(format t "it writes ~S~%" (a32-it-written (find-insn 'isa.a32::t16 'isa.a32::it-t1)))
