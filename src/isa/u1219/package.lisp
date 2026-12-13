;;;; package.lisp - the ISA.U1219 package: the UNIVAC 1219, an 18-bit one's complement computer with a 36-bit accumulator.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.u1219
  (:use :cl :core)
  (:export
    ;; models (model.lisp, model/*.lisp)
    #:u1219-models #:u1219-model-isa #:u1219-sym #:u1219-model-prop #:with-u1219
    ;; the state (state.lisp); the ISA of the one model is U1219 too
    #:u1219 #:make-u1219 #:copy-u1219
    #:u1219-al #:u1219-au #:u1219-pc #:u1219-npc #:u1219-icr #:u1219-sr #:u1219-des
    #:u1219-stopkeys #:u1219-skipkeys #:u1219-stop #:u1219-stopped #:u1219-us
    #:u1219-exc #:u1219-refused #:u1219-bad
    #:u1219-ttym #:u1219-ttyin #:u1219-inq #:u1219-inhd #:u1219-intl
    #:+stop-run+ #:+stop-key+ #:+exc-none+ #:+exc-fault+ #:+exc-refused+
    #:+refused-interrupt+ #:+refused-intercomputer+ #:+refused-override+ #:+refused-channel+
    #:+refused-io-mode+ #:+refused-tape+ #:+refused-function+
    #:+des-cmp+ #:+des-eq+ #:+des-lt+ #:+des-ov+ #:+des-bo+ #:+des-il+ #:+des-xl+
    #:u1219-word #:u1219-set-word
    ;; the table (ops.lisp)
    #:u1219-encodings #:u1219-encoding #:u1219-time-of
    ;; the teletype (io.lisp)
    #:u1219-tty-out #:u1219-tty-type #:u1219-tty-poll
    ;; the guest role (exec.lisp): u1219-execute, u1219-decode, u1219-insn-us, u1219-step, u1219-run,
    ;; u1219-start, u1219-set-keys
    #:u1219-execute #:u1219-decode #:u1219-insn-us #:u1219-step #:u1219-run #:u1219-start #:u1219-set-keys
    ;; the assembler and the loader (asm.lisp)
    #:u1219-assemble #:u1219-load #:u1219-load-image
    ;; the host role (enc.lisp, cost.lisp): u1219-enc/NAME
    #:u1219-encoder-name #:u1219-emit #:+enc-refused+ #:u1219-insn-cost-units))
