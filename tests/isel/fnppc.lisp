;;;; fnppc.lisp - PowerPC leaf functions proved as one unit (src/isel/fnprove.lisp): the return through LR, the CR.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The PPU (the PS3's PowerPC) under ppc64-elf, and under ppc32-eabi where it says so, each function llvm-mc
;;;; 23.1.6's words (-triple=powerpc64-unknown-linux-gnu, then llvm-objdump -d), its meaning over r3-r10. The
;;;; link is LR, a register of its own: blr goes to it with its low two bits clear, and a call writes it as an
;;;; instruction's address (the return row takes it aligned). The CR is one register written by fields (cmpw's
;;;; CR field, a bc's bit) or whole (mfcr, mtcrf): a read sees every write of it before, in order. CR0, CR1 and
;;;; CR5-CR7 are the caller's; CR2-CR4 (the CR's bits 12-23), F14-F31 and V20-V31 the ABI keeps
;;;; (:callee-saved-bits), each a row that its bits hold their entry value.
;;;;
;;;; Proved: an add; a load and a store (big-endian, as the guest's memory form gives them); a compare into CR0,
;;;; which the caller keeps; CR2 written and put back (mfcr before, mtcrf after); an equality by a bne over one
;;;; word, and by a conditional return (beqlr: the path that takes it leaves); F0 written; CR2 put back under
;;;; ppc32-eabi; LR saved in the caller's frame (mflr, std at 16(r1), ld, mtlr: the store the meaning's) and in
;;;; r12. Refuted: CR2 written and left (under both ABIs), F14 and V20 written, the equality declared as its
;;;; opposite, and LR changed (mtlr of another value: the return row).

(in-package :isel)

(defparameter *fpp-cases*
  '((ppc64-elf "add2: add r3, r3, r4; blr" (#x7c632214 #x4e800020)
     (:args (a b) :results ((wrap 64 (+ a b)))))
    (ppc64-elf "load4: lwz r3, 4(r3); blr" (#x80630004 #x4e800020)
     (:args (a) :results ((mem-read 32 (wrap 64 (+ a 4))))))
    (ppc64-elf "store: stw r4, 0(r3); blr" (#x90830000 #x4e800020)
     (:args (a b) :results () :stores ((32 a b))))
    (ppc64-elf "cr0: cmpw r3, r4; li r3, 0; blr" (#x7c032000 #x38600000 #x4e800020)
     (:args (a b) :results (0)))
    (ppc64-elf "cr2: cmpw cr2, r3, r4; blr" (#x7d032000 #x4e800020)
     (:args (a b) :results (a)))
    (ppc64-elf "cr2 put back: mfcr r12; cmpw cr2, r3, r4; mtcrf 32, r12; blr"
     (#x7d800026 #x7d032000 #x7d820120 #x4e800020)
     (:args (a b) :results (a)))
    (ppc64-elf "eq: cmpw r3, r4; li r3, 0; bne 1f; li r3, 1; 1: blr"
     (#x7c032000 #x38600000 #x40820008 #x38600001 #x4e800020)
     (:args (a b) :results ((b2i (= (wrap 32 a) (wrap 32 b))))))
    (ppc64-elf "eq declared as not-equal" (#x7c032000 #x38600000 #x40820008 #x38600001 #x4e800020)
     (:args (a b) :results ((b2i (/= (wrap 32 a) (wrap 32 b))))))
    (ppc64-elf "eqlr: cmpw r3, r4; li r3, 1; beqlr; li r3, 0; blr"
     (#x7c032000 #x38600001 #x4d820020 #x38600000 #x4e800020)
     (:args (a b) :results ((b2i (= (wrap 32 a) (wrap 32 b))))))
    (ppc64-elf "f0: fmr f0, f1; blr" (#xfc000890 #x4e800020)
     (:args () :results ()))
    (ppc64-elf "f14: fmr f14, f1; blr" (#xfdc00890 #x4e800020)
     (:args () :results ()))
    (ppc64-elf "v20: vmr v20, v2; blr" (#x12821484 #x4e800020)
     (:args () :results ()))
    ;; LR saved: mflr and mtlr (mfspr and mtspr, their SPR number tested against named constants that fold)
    (ppc64-elf "lr saved: mflr r0; std r0, 16(r1); add r3, r3, r4; ld r0, 16(r1); mtlr r0; blr"
     (#x7c0802a6 #xf8010010 #x7c632214 #xe8010010 #x7c0803a6 #x4e800020)
     (:args (a b) :results ((wrap 64 (+ a b))) :stores ((64 (wrap 64 (+ (:reg 1) 16)) (:rf isa.ppc::lr)))))
    (ppc64-elf "lr kept in r12: mflr r12; add r3, r3, r4; mtlr r12; blr" (#x7d8802a6 #x7c632214 #x7d8803a6 #x4e800020)
     (:args (a b) :results ((wrap 64 (+ a b)))))
    (ppc64-elf "lr changed: mflr r12; addi r12, r12, 4; mtlr r12; blr" (#x7d8802a6 #x398c0004 #x7d8803a6 #x4e800020)
     (:args () :results ()))
    (ppc32-eabi "cr2 under ppc32-eabi: cmpw cr2, r3, r4; blr" (#x7d032000 #x4e800020)
     (:args (a b) :results (a)))
    (ppc32-eabi "cr2 put back under ppc32-eabi" (#x7d800026 #x7d032000 #x7d820120 #x4e800020)
     (:args (a b) :results (a)))))

(dolist (c *fpp-cases*)
  (destructuring-bind (abi name words meaning) c
    (multiple-value-bind (verdict rows)
        (fn-prove 'isa.ppc::ppu abi words meaning :decode #'isa.ppc:ppu-decode :org #x10000)
      (format t "~A~%  ~(~S~)~%" name verdict)
      (dolist (r rows)
        (format t "    ~A: ~(~S~)~%" (first r) (second r))))))
