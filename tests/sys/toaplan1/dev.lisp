;;;; dev.lisp - Toaplan 1 hardware unit tests: 4-layer tilemap, sprites, palette, YM2151.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.toaplan1)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~X want ~X~%" name got want)))

(defun run-tests ()
  (setq *audio-on* 0)
  (tp1-power-on)
  ;; 1. Palette RAM (1024 RGB555 entries): BG color 1 = Red, Sprite color 512+2 = Green
  (tp1-write16 #x0C0002 #x7C00)
  (tp1-write16 #x0C0404 #x03E0)
  ;; 2. Tile #1 (color 1) in BG0 (0,0) and Sprite #1 (color 2) at (32,16)
  (dotimes (i 32) (mem-write 8 (+ +tchr+ 32 i) #x11))
  (dotimes (i 128) (mem-write 8 (+ +schr+ 128 i) #x22))
  (tp1-write16 #x100000 #x0000) (tp1-write16 #x100002 #x0001)
  (tp1-write16 #x140000 #x0001) (tp1-write16 #x140002 #x0000)
  (tp1-write16 #x140004 #x0020) (tp1-write16 #x140006 #x0010)
  (tp1-video-render)
  (chk "tile-red" (tp1-pixel 2 2) #xFF0000)
  (chk "spr-grn"  (tp1-pixel 36 20) #x00FF00)
  (chk "bg-blk"   (tp1-pixel 200 100) #x000000)

  ;; 3. Shared RAM + YM2151 OPM audio
  (tp1-write8 #x1C0000 #x5A)
  (chk "shram" (tp1-read8 #x1C0000) #x5A)
  (ym2151-write-addr #x20) (ym2151-write-data #xC7)
  (ym2151-write-addr #x28) (ym2151-write-data #x4A)
  (ym2151-write-addr #x60) (ym2151-write-data #x00)
  (ym2151-write-addr #x80) (ym2151-write-data #x1F)
  (ym2151-write-addr #x08) (ym2151-write-data #x78)
  (dotimes (i 30) (tp1-audio-line))
  (chk "audio-nz" (if (> *audio-nonzero* 0) 1 0) 1)

  (format t "toaplan1_dev: ~D failures~%" *fails*)
  (when (> *fails* 0) (error "toaplan1_dev failed")))

(run-tests)
