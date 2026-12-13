;;;; package.lisp - the SYS.WILLIAMS package: Williams 1st-gen MC6809 arcade board.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.williams
  (:use :cl :core :lib :isa.m6809 :dev.io.m6821)
  (:export
    #:*cpu* #:*pia0* #:*pia1*
    #:*cycles* #:*insns* #:*frames* #:*scanline*
    #:*frame-limit* #:*insn-limit* #:*wms-stop* #:*hash-every*
    #:*audio-on* #:*audio-samples* #:*audio-nonzero*
    #:*watchdog-kicks* #:*blit-count* #:*rom-bank* #:*rom-size*
    #:+ram+ #:+cmos+ #:+rom+ #:+bank-rom+ #:+screen-w+ #:+screen-h+
    #:wms-clock-usec #:wms-size #:screen-pixel #:wms-frame-hash #:wms-show
    #:wms-power-on #:wms-step #:wms-run #:wms-peek8
    #:wms-blitter-run #:wms-pal-write #:wms-pal-rgb
    #:rom-load #:rom-load-bytes))
