;;;; package.lisp - the ISA.MALBOLGE package: Malbolge and Malbolge Unshackled, the ternary machine of Olmstead.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.malbolge
  (:use :cl :core)
  (:export
    ;; CPU models (model.lisp, model/*.lisp)
    #:malbolge-models #:malbolge-model-isa #:malbolge-sym #:malbolge-model-value #:with-malbolge-model
    #:classic #:unshack
    ;; the tables of the specification, as data (table.lisp)
    #:+malbolge-decode+ #:+malbolge-encrypt+ #:+malbolge-crazy+ #:malbolge-op-code #:malbolge-op-letters
    ;; ternary words (trit.lisp)
    #:mb-pow3 #:mb-trit #:mb-top #:mb-crazy #:mb-rotate #:mb-width #:mb-succ #:mb-succ-ok #:mb-class
    #:mb-zigzag
    ;; the state (state.lisp): one struct for both models
    #:malbolge #:make-malbolge #:malbolge-p #:malbolge-a #:malbolge-c #:malbolge-d #:malbolge-npc
    #:malbolge-exc #:malbolge-bad #:malbolge-rot #:malbolge-closed #:malbolge-pos #:malbolge-fill
    #:+exc-none+ #:+exc-halt+ #:+exc-illegal+ #:+exc-crypt+ #:+exc-limit+ #:+exc-io+
    #:+load-ok+ #:+load-invalid+ #:+load-long+ #:+load-short+ #:+mb-cells+
    #:malbolge-output #:malbolge-input #:malbolge-output-end
    #:malbolge-cell-get #:malbolge-cell-put
    ;; the guest role (exec.lisp), per model M: M-fetch, M-step, M-run, M-execute, M-decode, M-load-*
    #:malbolge-halted-p
    ;; the normalized form of a program (asm.lisp)
    #:malbolge-assemble))
