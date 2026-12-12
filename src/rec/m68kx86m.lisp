;;;; m68kx86m.lisp - the 68000 on x86-64: the register map.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The first half of the m68000 -> x86-64 pair (the glue is m68kx86.lisp
;;;; and the machine's file, md.lisp): the register map must be known before
;;;; emit.lisp loads. D0-D7 are the 8 32-bit GPRs (5 hot in r11-r15); A0-A7,
;;;; SR, PC and NPC live in the m68k state struct at r10. Instructions are
;;;; 2-byte aligned (:slot-shift 1, :npc-step 2).

(in-package :rec)

(defmacro define-m68k-x86-regmap ()
  (let ((cpu (getf (find-model 'build nil) :cpu)))
    (unless (eq cpu :m68000)
      (error "the m68k recompiler on x86-64 holds the m68000's registers: the build's CPU is ~S ~
              (the build model's :cpu, XSPE_MACHINE_CPU; cmake/recpairs.cmake's XSPE_REC_PAIR_MODELS_m68kx86)" cpu))
    `(define-derived-regmap :m68k :state isa.m68k::m68k
       :keys ((:gpr-bits 32) (:pc-bits 32) (:slot-shift 1) (:gprs 8)))))

(define-m68k-x86-regmap)
