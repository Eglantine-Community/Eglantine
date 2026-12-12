;;;; package.lisp - the ISA.SATURN package: HP's Saturn, the 4-bit CPU of the HP 71B, HP 28 and HP 48.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.saturn
  (:use :cl :core)
  (:export
    ;; CPU models (model.lisp, model/*.lisp)
    #:saturn-models #:saturn-model-isa #:saturn-sym #:with-saturn-model
    #:lr2 #:lk7 #:lf2
    ;; the state (state.lisp): one struct for every model
    #:saturn #:make-saturn #:saturn-p #:saturn-w #:saturn-r #:saturn-d #:saturn-pr #:saturn-pc
    #:saturn-npc #:saturn-in #:saturn-out #:saturn-carry #:saturn-st #:saturn-hst #:saturn-dec
    #:saturn-rstk #:saturn-ie #:saturn-inirq #:saturn-exc #:saturn-bad
    #:+exc-none+ #:+exc-illegal+ #:+exc-shutdown+
    #:+ra+ #:+rb+ #:+rc+ #:+rd+
    #:saturn-nib #:saturn-set-nib #:saturn-push #:saturn-pop
    #:saturn-bus-in #:saturn-bus-out #:saturn-bus-cmd #:saturn-bus-id #:saturn-bus-sreq
    #:+bus-config+ #:+bus-uncnfg+ #:+bus-reset+ #:+bus-buscb+ #:+bus-buscc+ #:+bus-buscd+ #:+bus-rsi+
    ;; the encodings (gen/opcodes.lisp, sem.lisp)
    #:saturn-encs #:saturn-enc-name #:saturn-enc-mnemonic #:saturn-enc-mod #:saturn-enc-code
    #:saturn-enc-level #:saturn-enc-nibbles #:saturn-enc-load #:saturn-encode
    ;; the guest role (exec.lisp), per model M: M-step, M-run, M-decode, M-length, M-interrupt, M-wake
    ))
