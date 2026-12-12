;;;; dev.lisp - Taito F2 unit tests: RGB555 palette, TC0100SCN, TC0200OBJ & YM2610 OPNB.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.taitof2)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~8,'0X want ~8,'0X~%" name got want)))

(defun run-tests ()
  (tf2-power-on)
  ;; Palette: 1=Red (7C00h), 2=Green (03E0h)
  (tf2-write16 #x200002 #x7C00)
  (tf2-write16 #x200004 #x03E0)
  ;; Tile #1: all pixels color 1 (11h per byte, 32 bytes)
  (dotimes (i 32) (mem-write 8 (+ +tchr+ 32 i) #x11))
  ;; Sprite #1: all pixels color 2 (22h per byte, 128 bytes)
  (dotimes (i 128) (mem-write 8 (+ +schr+ 128 i) #x22))
  ;; Place tile #1 at BG0 (0,0)
  (tf2-write16 #x300000 0)
  (tf2-write16 #x300002 1)
  ;; Place OBJ 0 at (32,16), code 1
  (tf2-write16 #x400000 1)
  (tf2-write16 #x400002 0)
  (tf2-write16 #x400004 32)
  (tf2-write16 #x400006 16)
  (tf2-video-render)
  (chk "tile-red"   (tf2-pixel 2 2) #xFF0000)
  (chk "spr-green"  (tf2-pixel 36 20) #x00FF00)
  (chk "bg-black"   (tf2-pixel 200 100) #x000000)
  ;; YM2610 SSG accessible via Z80 bus E000h/E001h
  (isa.z80::z80-bus-write8 #xE000 0)
  (isa.z80::z80-bus-write8 #xE001 #x24)
  (isa.z80::z80-bus-write8 #xE000 0)
  (chk "opnb-ssg" (isa.z80::z80-bus-read8 #xE001) #x24)
  (format t "taitof2_dev: ~D failures~%" *fails*))

(run-tests)
