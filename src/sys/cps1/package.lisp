;;;; package.lisp - the SYS.CPS1 package: CPS-1 dual-CPU (68000 + Z80) arcade board.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.cps1
  (:use :cl :core :lib :isa.m68k :isa.z80 :dev.audio.ym2151 :dev.audio.msm6295)
  (:export
    #:+master-hz+ #:+bus-clocks+ #:+z80-clocks+ #:+line-clocks+ #:+lines-per-frame+
    #:+screen-w+ #:+screen-h+
    #:+prom+ #:+ram+ #:+gfxram+ #:+zram+ #:+srom+ #:+gfxrom+ #:+adpcm+
    #:*cpu* #:*z80* #:*insns* #:*z80-insns* #:*frames* #:*frame-limit* #:*insn-limit*
    #:*prom-size* #:*srom-size* #:*gfx-size* #:*adpcm-size*
    #:*vline* #:*cps-stop* #:*frame-done* #:*hash-every*
    #:*audio-on* #:*audio-samples* #:*audio-nonzero*
    #:*sound-cmd* #:*sound-fade*
    #:cps1-clock-usec #:cps1-size #:screen-pixel #:cps1-frame-hash #:cps1-show
    #:cps-pad-set #:cps-read8 #:cps-read16 #:cps-write8 #:cps-write16 #:cps-peek16
    #:cps-load-bytes #:cps-load
    #:cps1-power-on #:cps1-step #:cps1-run))
