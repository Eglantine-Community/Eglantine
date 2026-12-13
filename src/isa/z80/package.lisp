;;;; package.lisp - the ISA.Z80 package: the Zilog Z80 CPU.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.z80
  (:use :cl :core)
  (:export
    #:z80 #:make-z80 #:z80-p #:copy-z80
    #:z80-a #:z80-f #:z80-b #:z80-c #:z80-d #:z80-e #:z80-h #:z80-l
    #:z80-a2 #:z80-f2 #:z80-b2 #:z80-c2 #:z80-d2 #:z80-e2 #:z80-h2 #:z80-l2
    #:z80-ix #:z80-iy #:z80-sp #:z80-pc #:z80-npc #:z80-wz #:z80-q #:z80-i #:z80-r
    #:z80-iff1 #:z80-iff2 #:z80-im #:z80-eidelay #:z80-halt #:z80-irq #:z80-nmi #:z80-ivec
    #:z80-cycles #:z80-exc #:z80-refused
    ;; the bus interface (bus.lisp), defined again by the machine
    #:z80-bus-read8 #:z80-bus-write8 #:z80-io-read8 #:z80-io-write8
    ;; the guest role (exec.lisp)
    #:z80-reset #:z80-step #:z80-run #:z80-step-dt #:z80-report-stop #:z80-step-or-fault))
