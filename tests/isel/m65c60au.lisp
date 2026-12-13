;;;; m65c60au.lisp - every 6502 write on the CDC 6600, with no pair file: which are covered and proved, and why not.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The NMOS 6502 (mos6502) as a guest of the generic front (front.lisp) on the 6600's isel table (c60.lisp), each
;;;; write a result of its own (GUEST-WRITE-PLANS, writeplan.lisp): a register, a store, a flag. What the pair
;;;; states is its own, and no instruction is named:
;;;;   - the flags as registers (*FLAG-REGISTERS*): P's flags each a register of 0 or 1, P whole their bits;
;;;;   - D, decimal mode, a static choice of the block (*STATIC-FLAGS*): the binary variant, then the decimal;
;;;;   - one guest byte in each 60-bit word (C60-HOST :memory): the 6502's 64 KiB in 65536 words.
;;;; Each covering is proved by SAT. The cost of a plan is the sum of the 6600's unit times.

(in-package :isel)

(let* ((isa 'isa.m6502::mos6502)
       (*flag-registers* (list isa))
       (host (c60-host 'isa.cdc60::cdc6600
                       :memory '(:order :le :word-bits 60 :word-bytes 1 :read word-mem :write word-store
                                 :address-width 16))))
  (let ((*static-flags* (list (list isa (cons 'isa.m6502::d 0)))))
    (print-write-plans "mos6502 -> cdc6600, decimal 0" (guest-write-plans isa host) :plans t))
  (let ((*static-flags* (list (list isa (cons 'isa.m6502::d 1)))))
    (print-write-plans "mos6502 -> cdc6600, decimal 1" (guest-write-plans isa host))))
