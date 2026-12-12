;;;; package.lisp - the ISA.I432 package: the Intel iAPX 432 General Data Processor, its bit-aligned instructions.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.i432
  (:use :cl :core)
  (:export
    ;; the state (state.lisp)
    #:gdp #:make-gdp #:gdp-ip #:gdp-exc #:gdp-fault #:gdp-sp #:gdp-ad-base #:gdp-ad-len
    #:gdp-ibase #:gdp-ilen #:gdp-stkbase #:gdp-stklen
    #:+exc-none+ #:+exc-overflow+ #:+exc-underflow+ #:+exc-divide-zero+ #:+exc-displacement+
    #:+exc-instruction+ #:+exc-stack+ #:+exc-breakpoint+ #:+exc-refused+
    ;; the guest role (exec.lisp)
    #:i432-step #:i432-run
    ;; the tables and the host role (table.lisp, enc.lisp)
    #:i432-assemble #:i432-put-bits))
