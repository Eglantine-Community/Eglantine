;;;; package.lisp - the SYS.COLECO package: ColecoVision Z80, TMS9918A, SN76489.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.coleco
  (:use :cl :core :lib :isa.z80 :dev.video.tms9918 :dev.audio.sn76489)
  (:export
    #:*cpu* #:*cycles* #:*insns* #:*frames* #:*coleco-stop* #:*frame-limit* #:*insn-limit*
    #:*scanline* #:*cart-entry* #:*cart-size* #:*bios-size* #:*ctrl-mode*
    #:+ram+ #:+bios+ #:+cart+
    #:coleco-clock-usec #:coleco-power-on #:coleco-step #:coleco-run
    #:coleco-peek8 #:coleco-pad-set #:coleco-keypad-set
    #:*audio-on* #:*audio-samples* #:*audio-nonzero*
    #:cart-load #:cart-load-bytes #:bios-load
    #:coleco-size #:screen-pixel #:coleco-frame-hash #:coleco-show #:*hash-every*))
