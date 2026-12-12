;;;; package.lisp - the ISA.PROP1 package: the Parallax Propeller 1 (P8X32A), one cog and the hub.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.prop1
  (:use :cl :core)
  (:export
    ;; the state (state.lisp)
    #:prop1 #:make-prop1 #:prop1-p #:prop1-ram #:prop1-pc #:prop1-npc #:prop1-ir #:prop1-zf #:prop1-cf
    #:prop1-cnt #:prop1-cogid #:prop1-par #:prop1-ina #:prop1-phsa #:prop1-phsb #:prop1-hub #:prop1-exc
    #:prop1-steps
    #:prop1-hub-mem #:prop1-hub-locks #:prop1-hub-lockused #:prop1-hub-running #:prop1-hub-clkmode
    #:prop1-hub-boot-par #:prop1-hub-boot-code #:make-prop1-hub
    #:+exc-none+ #:+exc-wait+ #:+exc-stopped+ #:+exc-refused+
    ;; the table (ops.lisp, gen/enc.lisp)
    #:prop1-ops #:prop1-op-name #:prop1-op-pattern #:prop1-op-clocks #:prop1-op-written
    #:prop1-aliases
    ;; the guest role (exec.lisp)
    #:prop1-execute #:prop1-decode #:prop1-step #:prop1-run #:prop1-boot
    ;; the assembler (asm.lisp), at transpile time
    #:prop1-assemble))
