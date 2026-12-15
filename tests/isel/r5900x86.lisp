;; R5900 (a PS2 build's, its loads and stores through a machine's bus) -> x86-64 (x86v4's costs): each instruction
;; with one GPR result, a guest register's low 64 bits a host register; the conditions of the branches a block holds
;; and the loads and stores it runs to and from the machine's memory; every plan proved against the guest's
;; semantics, and each load's and store's address error against the block's alignment test
;; (src/isel/mipsx86.lisp, guest-mips.lisp)
(in-package :isel)
(print-mips-rec :x86 'isa.mips::r5900)
(print-mips-rec-branches :x86 'isa.mips::r5900)
(print-mips-rec-loads :x86 'isa.mips::r5900)
(print-mips-rec-stores :x86 'isa.mips::r5900)
