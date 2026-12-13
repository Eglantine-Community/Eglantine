;;;; package.lisp - the SYS.CPC package: Amstrad CPC 464/6128 home computer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.cpc
  (:use :cl :core :lib :isa.z80 :dev.video.mc6845 :dev.audio.ay8910 :dev.io.i8255)
  (:export
    #:+cpu-hz+ #:+cycles-per-line+ #:+lines-per-frame+ #:+screen-w+ #:+screen-h+
    #:+ram+ #:+lrom+ #:+urom+
    #:*cpu* #:*cycles* #:*insns* #:*frames* #:*frame-limit* #:*insn-limit*
    #:*lrom-size* #:*urom-size* #:*scanline* #:*cpc-stop* #:*frame-done* #:*hash-every*
    #:*audio-on* #:*audio-samples* #:*audio-nonzero*
    #:*ga-pen* #:*ga-rmr* #:*ga-mmr* #:*ga-irq-req*
    #:cpc-clock-usec #:cpc-size #:screen-pixel #:cpc-frame-hash #:cpc-show
    #:ga-reset #:ga-write #:ga-pixel
    #:cpc-read8 #:cpc-write8 #:cpc-key-row-set #:cpc-pad-set
    #:cpc-load-bytes #:cpc-load #:lrom-load #:urom-load
    #:cpc-power-on #:cpc-step #:cpc-run))
