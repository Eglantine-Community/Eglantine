;;;; dev.lisp - CAVE 1st-Gen hardware unit tests: 3-layer tilemap, sprites, YM2413 + MSM6295.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cave)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~X want ~X~%" name got want)))

(defun run-tests ()
  (setq *audio-on* 0)
  (cave-power-on)
  ;; 1. Palette RAM (1=Red, 2=Green, 3=Blue)
  (cave-write16 #x200002 #x7C00)
  (cave-write16 #x200004 #x03E0)
  (cave-write16 #x200006 #x001F)
  ;; 2. Tile #1 (color 1) in BG0 (0,0) and Sprite #1 (color 2) at (32,16)
  (dotimes (i 32) (mem-write 8 (+ +tchr+ 32 i) #x11))
  (dotimes (i 128) (mem-write 8 (+ +schr+ 128 i) #x22))
  (cave-write16 #x300000 #x0000) (cave-write16 #x300002 #x0001)
  (cave-write16 #x400000 #x0000) (cave-write16 #x400002 #x0001)
  (cave-write16 #x400004 #x0020) (cave-write16 #x400006 #x0010)
  (cave-video-render)
  (chk "tile-red" (cave-pixel 2 2) #xFF0000)
  (chk "spr-grn"  (cave-pixel 36 20) #x00FF00)
  (chk "bg-blk"   (cave-pixel 200 100) #x000000)

  ;; 3. YM2413 OPLL FM synthesis via 500001h/500003h
  (cave-write8 #x500001 #x30) (cave-write8 #x500003 #x30) ; Piano, max vol
  (cave-write8 #x500001 #x10) (cave-write8 #x500003 #xAC)
  (cave-write8 #x500001 #x20) (cave-write8 #x500003 #x18) ; Key-On
  (dotimes (i 40) (cave-audio-line))
  (chk "audio-nz" (if (> *audio-nonzero* 0) 1 0) 1)

  (format t "cave_dev: ~D failures~%" *fails*)
  (when (> *fails* 0) (error "cave_dev failed")))

(run-tests)
