;;;; sched.lisp - Galaxian-class Z80 clocks and flat guest memory regions.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.galaxian)

(defconstant +cpu-hz+         3072000)
(defconstant +lines-per-frame+    256)
(defconstant +cycles-per-line+    200)
(defconstant +screen-w+           224)
(defconstant +screen-h+           256)

;; Flat guest memory regions
(defconstant +zrom+     #x00000) ; 16 KiB Z80 Program ROM
(defconstant +wram+     #x04000) ;  2 KiB Work RAM (4000h-47FFh)
(defconstant +vram+     #x04800) ;  1 KiB Tile VRAM (5000h-53FFh)
(defconstant +objram+   #x04C00) ; 256 B Scroll/Attr/Sprite/Bullet RAM (5800h-58FFh)
(defconstant +tile-chr+ #x05000) ;  4 KiB 2-bpp Tile CHR (256 tiles x 16 B)
(defconstant +spr-chr+  #x06000) ;  4 KiB 2-bpp Sprite CHR (64 sprites x 64 B)
(defconstant +pal-prom+ #x07000) ; 32 B BBGGGRRR Colour PROM

(declaim (type z80 *cpu*)
         (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit* *watchdog-kicks*)
         (type u32 *scanline* *line-cycles* *zrom-size* *star-scroll*)
         (type u8 *gx-stop* *frame-done* *nmi-en* *stars-on* *flip-x* *flip-y*
               *pitch-reg* *in-p1* *in-p2* *in-dip*))

(defparameter *cpu* (make-z80))
(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *watchdog-kicks* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *zrom-size* 0)
(defparameter *star-scroll* 0)
(defparameter *gx-stop* 0)
(defparameter *frame-done* 0)
(defparameter *nmi-en* 0)
(defparameter *stars-on* 0)
(defparameter *flip-x* 0)
(defparameter *flip-y* 0)
(defparameter *pitch-reg* #xFF)
(defparameter *in-p1* 0)
(defparameter *in-p2* 0)
(defparameter *in-dip* 0)

(defun gx-clock-usec ()
  (floor (* *cycles* 1000000) +cpu-hz+))
