;;;; package.lisp - the ISA.AGC package: the Apollo Guidance Computer, Block II.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.agc
  (:use :cl :core)
  (:export
    ;; the opcode table (ops.lisp)
    #:agc #:agc-ops #:agc-op-name #:agc-op-encoding #:agc-op-mct #:agc-op-extra
    ;; the state (state.lisp)
    #:make-agc #:agc-p #:agc-a #:agc-l #:agc-q #:agc-eb #:agc-fb #:agc-z #:agc-b #:agc-s
    #:agc-raw #:agc-fetched #:agc-ext #:agc-inhint #:agc-irupt #:agc-feb #:agc-e #:agc-f #:agc-chan
    #:agc-mct #:agc-exc #:agc-bad
    #:+exc-none+ #:+exc-absent+ #:+exc-undefined+
    #:+zrupt+ #:+brupt+
    #:agc-read #:agc-write #:agc-channel-input #:agc-channel-output
    #:agc-peek #:agc-poke
    ;; the guest role (exec.lisp)
    #:agc-execute #:agc-decode #:agc-step #:agc-run #:agc-reset #:agc-interrupt
    ;; the assembler (asm.lisp), at transpile time
    #:agc-assemble))
