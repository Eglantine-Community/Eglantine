;;;; package.lisp - the SYS.ATARI800 package: Atari 800 home computer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.atari800
  (:use :cl :core :lib :isa.m6502 :dev.audio.pokey :dev.io.m6821)
  (:export
    #:*cpu* #:*pia*
    #:*cycles* #:*insns* #:*frames* #:*scanline*
    #:*frame-limit* #:*insn-limit* #:*a8-stop* #:*hash-every*
    #:*audio-on* #:*audio-samples* #:*audio-nonzero*
    #:*entry-addr* #:*os-size* #:*cart-size*
    #:+ram+ #:+os-rom+ #:+cart-rom+ #:+screen-w+ #:+screen-h+
    #:a8-clock-usec #:a8-size #:screen-pixel #:a8-frame-hash #:a8-show
    #:a8-power-on #:a8-step #:a8-run #:a8-peek8
    #:gtia-color-rgb #:antic-render-frame
    #:xex-load #:xex-load-bytes #:os-load #:os-load-bytes))
