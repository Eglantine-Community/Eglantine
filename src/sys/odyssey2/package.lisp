;;;; package.lisp - the SYS.ODYSSEY2 package: Magnavox Odyssey 2 / Videopac G7000.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.odyssey2
  (:use :cl :core :lib :isa.mcs48)
  (:export
    #:*cpu* #:*cycles* #:*insns* #:*frames* #:*scanline*
    #:*frame-limit* #:*insn-limit* #:*o2-stop* #:*hash-every* #:*audio-on*
    #:*audio-samples* #:*audio-nonzero* #:*vdc-regs* #:*rom-bank* #:*rom-size*
    #:+screen-w+ #:+screen-h+ #:+bios-rom+ #:+cart-rom+ #:+xram+
    #:o2-clock-usec #:o2-size #:o2-pixel #:o2-frame-hash #:o2-show #:o2-frame
    #:o2-peek8 #:o2-vdc-read #:o2-vdc-write #:o2-vdc-render
    #:o2-power-on #:o2-step #:o2-run #:rom-load #:rom-load-bytes))
