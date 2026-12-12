;;;; package.lisp - the ISA.BF package: brainfuck, Müller's tape machine of eight commands.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.bf
  (:use :cl :core)
  (:export
    ;; CPU models (model.lisp, model/*.lisp)
    #:bf-models #:bf-model-isa #:bf-sym #:bf-model-value #:with-bf-model
    #:mul93 #:bf8z #:bf8m #:bf32 #:bfi93
    ;; the state (state.lisp): one struct for every model
    #:bf #:make-bf #:bf-p #:bf-pc #:bf-npc #:bf-ptr #:bf-exc #:bf-bad #:bf-len #:bf-stop
    #:+exc-none+ #:+exc-halt+ #:+exc-address+
    #:+load-ok+ #:+load-long+ #:+load-unbalanced+ #:+bf-code-max+
    #:+bf-code+ #:+bf-match+ #:+bf-stack+ #:+bf-tape+
    #:bf-code-byte #:bf-match-of #:bf-output #:bf-input
    ;; the guest role (exec.lisp), per model M: M-step, M-run, M-execute, M-decode, M-load-*, M-cell
    #:bf-halted-p))
