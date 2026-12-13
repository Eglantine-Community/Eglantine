;;;; package.lisp - the SYS.BBCMICRO package: BBC Micro Model B home computer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.bbcmicro
  (:use :cl :core :lib :isa.m6502 :dev.video.mc6845 :dev.audio.sn76489 :dev.io.m6522)
  (:export
    #:+cpu-hz+ #:+cycles-per-line+ #:+lines-per-frame+ #:+screen-w+ #:+screen-h+
    #:+ram+ #:+srom+ #:+osrom+
    #:*cpu* #:*sys-via* #:*usr-via*
    #:*cycles* #:*insns* #:*frames* #:*frame-limit* #:*insn-limit*
    #:*os-size* #:*srom-size* #:*bin-entry* #:*scanline* #:*bbc-stop* #:*frame-done* #:*hash-every*
    #:*audio-on* #:*audio-samples* #:*audio-nonzero*
    #:*vula-ctrl* #:*romsel* #:*ic32*
    #:bbc-clock-usec #:bbc-size #:screen-pixel #:bbc-frame-hash #:bbc-show
    #:bbc-read8 #:bbc-write8 #:bbc-peek8
    #:bin-load-bytes #:bin-load #:os-load #:srom-load
    #:bbc-power-on #:bbc-step #:bbc-run))
