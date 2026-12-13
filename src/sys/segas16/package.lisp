;;;; package.lisp - the SYS.SEGAS16 package: Sega System 16B arcade board.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.segas16
  (:use :cl :core :lib :isa.m68k :isa.z80 :dev.audio.ym2151)
  (:export
    #:+prom+ #:+prom-max+ #:+ram+ #:+tileram+ #:+sprram+ #:+palram+
    #:+zram+ #:+srom+ #:+srom-max+ #:+tilerom+ #:+sprrom+
    #:+screen-w+ #:+screen-h+
    #:*cpu* #:*z80* #:*insns* #:*z80-insns* #:*frames* #:*frame-limit* #:*insn-limit*
    #:*vline* #:*s16-stop* #:*frame-done*
    #:*prom-size* #:*srom-size* #:*tile-size* #:*spr-size*
    #:*sound-cmd* #:*hash-every* #:*audio-on* #:*audio-samples* #:*audio-nonzero*
    #:s16-pal-rgb #:s16-render-frame #:s16-pixel #:s16-init-default-gfx
    #:s16-read8 #:s16-read16 #:s16-write8 #:s16-write16 #:s16-peek16
    #:s16-pad-set #:s16-clock-usec
    #:z80-catch-up #:s16-load #:s16-power-on #:s16-step #:s16-run
    #:s16-size #:s16-frame-hash #:s16-show #:s16-frame))
