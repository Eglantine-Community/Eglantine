;;;; package.lisp - the SYS.MSX1 package: MSX1 Z80, TMS9918A, AY-3-8910, i8255 PPI.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.msx1
  (:use :cl :core :lib :isa.z80 :dev.video.tms9918 :dev.audio.ay8910 :dev.io.i8255)
  (:export
    #:*cpu* #:*cycles* #:*insns* #:*frames* #:*msx1-stop* #:*frame-limit* #:*insn-limit*
    #:*scanline* #:*cart-entry* #:*cart-size* #:*bios-size*
    #:+ram+ #:+bios+ #:+cart+
    #:msx1-clock-usec #:msx1-power-on #:msx1-step #:msx1-run
    #:msx1-peek8 #:msx1-pad-set #:msx1-key-row-set
    #:*audio-on* #:*audio-samples* #:*audio-nonzero*
    #:cart-load #:cart-load-bytes #:bios-load
    #:msx1-size #:screen-pixel #:msx1-frame-hash #:msx1-show #:*hash-every*))
