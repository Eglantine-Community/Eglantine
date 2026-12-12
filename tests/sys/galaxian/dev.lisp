;;;; dev.lisp - Galaxian-class board unit tests: starfield, column-scroll tilemap, sprites, bullets, AY-3-8910.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.galaxian)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~8,'0X want ~8,'0X~%" name got want)))

(defun run-tests ()
  (gx-pal-init)
  (gx-power-on 1)
  ;; Tile #1 solid color 1 (red = FF0000)
  (dotimes (y 8) (mem-write 8 (+ +tile-chr+ 16 y) #xFF))
  ;; Sprite #1 solid color 2 (green = 00FF00)
  (dotimes (i 32) (mem-write 8 (+ +spr-chr+ 64 32 i) #xFF))
  (isa.z80::z80-bus-write8 #x5002 1) ; col 2 row 0 -> screen (0,0)
  ;; Sprite 0 at (48,32), code 1, pal 0
  (isa.z80::z80-bus-write8 #x5840 32)
  (isa.z80::z80-bus-write8 #x5841 1)
  (isa.z80::z80-bus-write8 #x5842 0)
  (isa.z80::z80-bus-write8 #x5843 48)
  ;; Bullet 7 (yellow) at (100,100)
  (isa.z80::z80-bus-write8 #x587D 100)
  (isa.z80::z80-bus-write8 #x587F 100)
  ;; Enable starfield
  (isa.z80::z80-bus-write8 #x7004 1)
  (gx-video-render)
  (chk "tile-red"    (gx-pixel 2 2) #xFF0000)
  (chk "spr-green"   (gx-pixel 52 36) #x00FF00)
  (chk "bullet-yel"  (gx-pixel 100 101) #xFFFF00)
  ;; Watchdog kick
  (isa.z80::z80-bus-read8 #x7800)
  (chk "watchdog" *watchdog-kicks* 1)
  ;; AY-3-8910 readback
  (isa.z80::z80-bus-write8 #x8000 0)
  (isa.z80::z80-bus-write8 #x8001 #x33)
  (chk "ay-rd" (isa.z80::z80-bus-read8 #x8002) #x33)
  (format t "galaxian_dev: ~D failures~%" *fails*))

(run-tests)
