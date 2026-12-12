;;;; package.lisp - the SYS.APPLE2 package: Apple II / II+ home computer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.apple2
  (:use :cl :core :lib :isa.m6502)
  (:export
    #:+cpu-hz+ #:+cycles-per-line+ #:+lines-per-frame+ #:+screen-w+ #:+screen-h+
    #:+ram+ #:+rom+
    #:*cpu* #:*cycles* #:*insns* #:*frames* #:*frame-limit* #:*insn-limit*
    #:*rom-size* #:*bin-entry* #:*scanline* #:*a2-stop* #:*frame-done* #:*hash-every*
    #:*audio-on* #:*audio-samples* #:*audio-nonzero* #:*spk-toggles*
    #:*sw-text* #:*sw-mixed* #:*sw-page2* #:*sw-hires*
    #:apple2-clock-usec #:apple2-size #:screen-pixel #:apple2-frame-hash #:apple2-show
    #:apple2-key-push #:apple2-pad-set #:apple2-read8 #:apple2-write8 #:apple2-peek8
    #:bin-load-bytes #:bin-load #:rom-load
    #:apple2-power-on #:apple2-step #:apple2-run))
