;;;; defword.lisp - a DEFINSN of the ISA x86 whose word is not its opcode column's: refused (defx86.lisp, X86-DEFINER).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; sdmgen writes each generated form's normalised word (tools/sdmgen/enc.c); the ISA's definer reads the opcode
;;;; column again (X86-ENCODING) and stops the build when the two differ. Here ADD r/m64, r64's word without its
;;;; REX.W bit (13), as a generator that lost the prefix would write it: the run stops at the form, the words said.

(in-package :isa.x86)

(format t "ADD r/m64, r64 with REX.W's bit clear in its word:~%")

(definsn x86 add.r/m64.r64~w "imm:64 vvvv:5 rm:5 reg:5 000001001000000000000000000000000000010010000000000000000001"
  (:operands (dest :rm gpr 64 :rw :mem 64) (src :reg gpr 64 :r))
  (:props :opcode "REX.W + 01 /r" :asm "ADD r/m64, r64" :page "ADD" :opsize 64)
  (setq dest (wrap 64 (+ dest src))))

(format t "NOT REFUSED~%")
