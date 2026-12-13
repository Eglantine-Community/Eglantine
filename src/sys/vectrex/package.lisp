;;;; package.lisp - the SYS.VECTREX package: GCE Vectrex vector console.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.vectrex
  (:use :cl :core :lib :isa.m6809 :dev.io.m6522 :dev.audio.ay8910)
  (:export
    #:*cpu* #:*via*
    #:*cycles* #:*insns* #:*frames* #:*frame-cycles*
    #:*frame-limit* #:*insn-limit* #:*vec-stop* #:*hash-every*
    #:*audio-on* #:*audio-samples* #:*audio-nonzero*
    #:*vec-draws* #:*cart-size* #:*bios-size*
    #:+ram+ #:+cart+ #:+bios+ #:+screen-w+ #:+screen-h+
    #:vec-clock-usec #:vec-size #:screen-pixel #:vec-frame-hash #:vec-show
    #:vec-power-on #:vec-step #:vec-run #:vec-peek8
    #:vec-clear-fb #:vec-draw-line #:vec-pixel
    #:cart-load #:cart-load-bytes #:bios-load #:bios-load-bytes))
