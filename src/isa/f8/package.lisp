;;;; package.lisp - the ISA.F8 package: the Fairchild F8 (the 3850 CPU and its memory chips), one description for each chip set.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.f8
  (:use :cl :core)
  (:export
    ;; models (model.lisp, model/*.lisp)
    #:f8-models #:f8-model-isa #:f8-sym #:with-f8-model
    #:f3851 #:f3853
    ;; the opcode table (ops.lisp)
    #:f8-ops #:f8-op-name #:f8-op-encoding #:f8-op-bytes #:f8-op-clocks #:f8-op-taken #:f8-op-hold
    #:f8-insn-length
    ;; the state (state.lisp)
    #:f8 #:make-f8 #:f8-p #:f8-a #:f8-w #:f8-isar #:f8-r #:f8-pc0 #:f8-npc #:f8-pc1 #:f8-dc0 #:f8-dc1
    #:f8-latch #:f8-io #:f8-hold #:f8-exc #:f8-bad
    #:+exc-none+ #:+exc-illegal+
    #:+w-s+ #:+w-c+ #:+w-z+ #:+w-o+ #:+w-icb+
    #:f8-port-input #:f8-port-output
    ;; the guest role (exec.lisp), per model M: M-execute M-decode M-step M-run M-reset M-interrupt
    #:f8-peek #:f8-poke
    ;; the assembler (asm.lisp), at transpile time
    #:f8-assemble))
