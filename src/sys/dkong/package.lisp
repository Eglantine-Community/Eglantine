;;;; package.lisp - the SYS.DKONG package: TKG4 Z80 + Intel 8035 MCS-48 arcade board.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.dkong
  (:use :cl :core :lib :isa.z80 :isa.mcs48 :dev.io.i8255)
  (:export
    #:*cpu* #:*mcu* #:*cycles* #:*insns* #:*mcu-insns* #:*frames* #:*scanline*
    #:*frame-limit* #:*insn-limit* #:*dk-stop* #:*hash-every* #:*audio-on*
    #:*audio-samples* #:*audio-nonzero* #:*nmi-en* #:*pal-bank* #:*sound-latch*
    #:*dac-out* #:*zrom-size* #:*srom-size*
    #:+screen-w+ #:+screen-h+ #:+zrom+ #:+srom+ #:+wram+ #:+oam+ #:+vram+
    #:+tile-chr+ #:+spr-chr+ #:+pal-prom+
    #:dk-clock-usec #:dk-size #:dk-pixel #:dk-frame-hash #:dk-show #:dk-frame
    #:dk-peek8 #:dk-set-inputs #:dk-power-on #:dk-step #:dk-run
    #:dk-video-render #:rom-load #:rom-load-bytes))
