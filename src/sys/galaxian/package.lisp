;;;; package.lisp - the SYS.GALAXIAN package: Galaxian-class Z80 arcade hardware.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.galaxian
  (:use :cl :core :lib :isa.z80 :dev.audio.ay8910)
  (:export
    #:*cpu* #:*cycles* #:*insns* #:*frames* #:*scanline*
    #:*frame-limit* #:*insn-limit* #:*gx-stop* #:*hash-every* #:*audio-on*
    #:*audio-samples* #:*audio-nonzero* #:*nmi-en* #:*stars-on* #:*star-scroll*
    #:*watchdog-kicks* #:*zrom-size*
    #:+screen-w+ #:+screen-h+ #:+zrom+ #:+wram+ #:+vram+ #:+objram+
    #:+tile-chr+ #:+spr-chr+ #:+pal-prom+
    #:gx-clock-usec #:gx-size #:gx-pixel #:gx-frame-hash #:gx-show #:gx-frame
    #:gx-peek8 #:gx-video-render #:gx-power-on #:gx-step #:gx-run
    #:rom-load #:rom-load-bytes))
