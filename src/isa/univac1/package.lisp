;;;; package.lisp - the ISA.UNIVAC1 package: the UNIVAC I, the decimal computer of 1951.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.univac1
  (:use :cl :core)
  (:export
    ;; the state (state.lisp)
    #:univac #:make-univac #:univac-p #:univac-ra #:univac-rx #:univac-rl #:univac-rf #:univac-rv
    #:univac-ry #:univac-ri #:univac-cr #:univac-cc #:univac-half #:univac-ovf #:univac-ovfetch
    #:univac-exc #:univac-bad
    #:+exc-none+ #:+exc-illegal+ #:+exc-stop+ #:+exc-overflow-stop+ #:+exc-alpha+ #:+exc-tank+
    #:+exc-shift+ #:+exc-tape+ #:+exc-console+
    ;; characters and words (word.lisp)
    #:u1-code #:u1-char #:u1-word-codes #:u1-get #:u1-put #:u1-print-char
    ;; the guest role (exec.lisp)
    #:univac1-decode #:univac1-step #:univac1-run #:univac1-reset))
