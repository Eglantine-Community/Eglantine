;;;; package.lisp - the ISA.CLIPPER package: the Fairchild and Intergraph CLIPPER C100 and C300.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.clipper
  (:use :cl :core)
  (:export
    ;; the state (state.lisp)
    #:clipper #:make-clipper #:clipper-p #:clipper-r #:clipper-ralt #:clipper-f #:clipper-psw #:clipper-ssw
    #:clipper-pc #:clipper-npc #:clipper-exc #:clipper-code #:clipper-steps
    #:+exc-none+ #:+exc-illegal+ #:+exc-privileged+ #:+exc-divide+ #:+exc-float+ #:+exc-svc+
    #:+exc-wait+ #:+exc-refused+
    #:clipper-set-mode
    ;; the table (sem.lisp)
    #:clipper-ops #:clipper-op-name #:clipper-op-encoding #:clipper-op-bytes #:clipper-op-asm
    ;; the guest role (exec.lisp)
    #:clipper-execute #:clipper-decode #:clipper-step #:clipper-run #:clipper-intrap
    ;; the assembler (asm.lisp), at transpile time
    #:clipper-assemble))
