;;;; package.lisp - the SYS.PACMAN package: Namco Z80 224x288 arcade board.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.pacman
  (:use :cl :core :lib :isa.z80 :dev.audio.namcowsg)
  (:export
    #:+prom+ #:+prom-max+ #:+vram+ #:+cram+ #:+ram+ #:+tilerom+ #:+sprrom+
    #:+screen-w+ #:+screen-h+
    #:*cpu* #:*cycles* #:*insns* #:*frames* #:*frame-limit* #:*insn-limit*
    #:*scanline* #:*pac-stop* #:*frame-done* #:*prom-size*
    #:*hash-every* #:*audio-on* #:*audio-samples* #:*audio-nonzero*
    #:*irq-en* #:*irq-vec* #:*flip-screen* #:*spr-pos* #:*col-prom* #:*pal-prom*
    #:pac-vram-offset #:pac-render-frame #:pac-pixel #:pac-init-default-gfx
    #:pac-read8 #:pac-write8 #:pac-pad-set #:pac-clock-usec
    #:pac-load #:pac-power-on #:pac-step #:pac-run
    #:pac-size #:pac-frame-hash #:pac-show #:pac-frame))
