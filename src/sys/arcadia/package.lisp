;;;; package.lisp - the SYS.ARCADIA package: Emerson Arcadia 2001 console.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.arcadia
  (:use :cl :core :lib :isa.s2650)
  (:export
    #:*cpu* #:*cycles* #:*insns* #:*frames* #:*frame-limit* #:*insn-limit*
    #:*scanline* #:*arc-stop* #:*hash-every* #:*audio-on* #:*audio-samples* #:*audio-nonzero*
    #:arc-clock-usec #:arc-size #:arc-read8 #:arc-write8 #:arc-peek8
    #:arc-uvi-pixel #:arc-uvi-render #:arc-pad-set
    #:arc-power-on #:arc-run #:arc-frame-hash #:arc-show
    #:rom-load #:rom-load-bytes))
