;;;; junkbits.lisp - the bits above a guest register's width: the proof and the samples read them alike.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A 32-bit guest register lives in a wider host register. VERIFY-PLANS
;;;; reads it as its image (the value zero-extended, unless the pair gives
;;;; another IMAGE), and compares all the bits of the host register that a
;;;; plan writes with the image of the guest's value. PROVE-WRITE once
;;;; compared only the guest's 32 bits: a plan that leaves junk above them
;;;; (a 64-bit add of two 32-bit values: bit 32 is the carry) was proved,
;;;; and its samples failed. A later plan that reads the register as clean
;;;; would then be wrong, and its proof right: the two proofs did not
;;;; compose. Now PROVE-WRITE compares as many bits as VERIFY-PLANS, against
;;;; the same image (COMPARED-WIDTH, IMAGE-LEAVES).
;;;;
;;;; R3000A ADDU on the PPU: the pair's plan (an add, then the clear of the
;;;; high half) and a plan with junk (the add alone), each proved and
;;;; sampled; then the junk plan under an image that sign-extends, which
;;;; it does not give either.

(in-package :isel)

(let* ((*print-pretty* nil) (*guest-value-widths* t)
       (h (isel-host :ppc))
       (rows (insn-pair-tilings 'isa.mips::r3000a h :uwidth t :static-fields t))
       (row (find 'isa.mips::addu rows :key #'first))
       (dest (fourth row))
       (junk '(:op isa.ppc::add :i64 (:i64 :i64) (:leaf (:reg isa.mips::rs)) (:leaf (:reg isa.mips::rt))))
       (sext (lambda (x) `(wrap 64 (sext 32 ,x)))))
  (flet ((check (label plan image)
           (let ((p (second (first (prove-insn-pair 'isa.mips::r3000a h
                                                    (list (list 'isa.mips::addu 1 plan dest)) :image image))))
                 (n (verify-insn-pair 'isa.mips::r3000a h 'isa.mips::addu plan dest nil 64 :image image)))
             (format t "~A: proof ~(~A~), samples ~D/64, ~:[disagree~;agree~]~%"
                     label (car p) n (eq (eq (car p) :proved) (= n 64))))))
    (format t "addu's plan: ~S~%" (third row))
    (check "addu, the pair's plan" (third row) nil)
    (check "addu, the add alone (junk in bits 32 to 63)" junk nil)
    (check "addu, the add alone, the image sign-extended" junk sext)))
