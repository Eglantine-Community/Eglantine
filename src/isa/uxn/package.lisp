;;;; package.lisp - the ISA.UXN package: Uxn, the stack machine of Varvara; the state contract.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.uxn
  (:use :cl :core)
  (:export
    ;; the state (state.lisp)
    #:uxn #:make-uxn #:uxn-p #:copy-uxn #:uxn-pc #:uxn-npc #:uxn-wsp #:uxn-rsp #:uxn-exc
    #:+exc-none+ #:+exc-brk+ #:+uxn-banks+ #:+uxn-ram+ #:+uxn-wst+ #:+uxn-rst+ #:+uxn-dev+
    #:uxn-ram8 #:uxn-set-ram8 #:uxn-dev8 #:uxn-set-dev8 #:uxn-dev16 #:uxn-set-dev16
    #:uxn-wst8 #:uxn-rst8 #:uxn-set-wst8 #:uxn-set-rst8
    #:uxn-device-in #:uxn-device-out
    ;; the guest role (exec.lisp)
    #:uxn-length #:uxn-fetch #:uxn-execute #:uxn-decode #:uxn-step #:uxn-run #:uxn-eval #:uxn-reset
    ;; the assembler and the disassembler (asm.lisp)
    #:uxn-opcode #:uxn-op-name #:uxn-assemble #:uxn-assemble-file #:uxn-try-assemble #:uxn-disassemble
    #:uxn-write-rom #:uxn-asm-error))
