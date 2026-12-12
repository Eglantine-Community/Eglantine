;;;; sched.lisp - TKG4 arcade clocks, guest CPUs, and flat guest memory regions.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.dkong)

(defconstant +cpu-hz+         3072000) ; Z80 main CPU 3.072 MHz
(defconstant +mcu-hz+          400000) ; Intel 8035 6 MHz XTAL / 15 = 400 kHz machine clock
(defconstant +lines-per-frame+    256)
(defconstant +cycles-per-line+    200) ; ~51200 Z80 cycles/frame = 60.0 Hz
(defconstant +screen-w+           224)
(defconstant +screen-h+           256)

;; Flat guest memory regions
(defconstant +zrom+     #x00000) ; 16 KiB Z80 Program ROM
(defconstant +srom+     #x04000) ;  4 KiB 8035 Sound ROM
(defconstant +wram+     #x05000) ;  4 KiB Z80 Work RAM (6000h-6FFFh)
(defconstant +oam+      #x06000) ;  1 KiB Sprite OAM (7000h-73FFh)
(defconstant +vram+     #x06400) ;  1 KiB Tile VRAM (7400h-77FFh)
(defconstant +tile-chr+ #x07000) ;  4 KiB 2-bpp Tile CHR (256 tiles x 16 B)
(defconstant +spr-chr+  #x08000) ;  8 KiB 2-bpp Sprite CHR (128 sprites x 64 B)
(defconstant +pal-prom+ #x0A000) ;  1 KiB RGB Palette PROM (256 x 4 B XRGB)

(declaim (type z80 *cpu*)
         (type mcs48 *mcu*)
         (type u64 *cycles* *insns* *mcu-insns* *frames* *frame-limit* *insn-limit* *mcu-accum*)
         (type u32 *scanline* *line-cycles* *zrom-size* *srom-size*)
         (type u8 *dk-stop* *frame-done* *nmi-en* *flip-screen* *pal-bank* *sound-latch*
               *dac-out* *discrete-snd* *in-p1* *in-p2* *in-sys* *in-dip*))

(defparameter *cpu* (make-z80))
(defparameter *mcu* (make-mcs48))
(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *mcu-insns* 0)
(defparameter *mcu-accum* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *zrom-size* 0)
(defparameter *srom-size* 0)
(defparameter *dk-stop* 0)
(defparameter *frame-done* 0)
(defparameter *nmi-en* 0)
(defparameter *flip-screen* 0)
(defparameter *pal-bank* 0)
(defparameter *sound-latch* 0)
(defparameter *dac-out* #x80)
(defparameter *discrete-snd* 0)
(defparameter *in-p1* 0)
(defparameter *in-p2* 0)
(defparameter *in-sys* 0)
(defparameter *in-dip* #x80)

(defun dk-clock-usec ()
  (floor (* *cycles* 1000000) +cpu-hz+))
