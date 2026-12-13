;;;; package.lisp - the SYS.TAITOF2 package: Taito F2 System (68000 + Z80 + YM2610 OPNB).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.taitof2
  (:use :cl :core :lib :isa.m68k :isa.z80 :dev.audio.ay8910 :dev.audio.ym2610)
  (:export
    #:*cpu* #:*z80* #:*now* #:*insns* #:*z80-insns* #:*frames* #:*vline*
    #:*frame-limit* #:*insn-limit* #:*tf2-stop* #:*hash-every* #:*audio-on*
    #:*audio-samples* #:*audio-nonzero* #:*sound-cmd* #:*sound-stat*
    #:*prom-size* #:*srom-size* #:*tchr-size* #:*schr-size*
    #:+screen-w+ #:+screen-h+ #:+prom+ #:+ram+ #:+palram+ #:+scnram+ #:+objram+
    #:+zram+ #:+srom+ #:+tchr+ #:+schr+ #:+adpcma+ #:+adpcmb+
    #:tf2-clock-usec #:tf2-size #:tf2-pixel #:tf2-frame-hash #:tf2-show #:tf2-frame
    #:tf2-read16 #:tf2-write16 #:tf2-peek16 #:tf2-video-render
    #:tf2-power-on #:tf2-step #:tf2-run #:rom-load #:rom-load-bytes))
