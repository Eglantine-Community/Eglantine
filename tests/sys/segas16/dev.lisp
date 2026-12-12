;;;; dev.lisp - Sega System 16B unit test: 15-bit palette, dual scroll planes, sprites, YM2151.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.segas16)

(defparameter *fails* 0)
(defun chk (name ok)
  (unless ok
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A~%" name)))

(defun run ()
  (s16-init-default-gfx)
  (s16-power-on)
  ;; 15-bit sBGR555 palette: pal 0 = blue (4F00h), pal 1 = yellow (30FFh), pal 2 = green (20F0h), spr pal 401h = red (100Fh)
  (s16-write16 #x840000 #x4F00)
  (s16-write16 #x840002 #x30FF)
  (s16-write16 #x840004 #x20F0)
  (s16-write16 #x840802 #x100F)
  (chk "pal-blue"   (= (s16-pal-rgb 0) #x0000FF))
  (chk "pal-yellow" (= (s16-pal-rgb 1) #xFFFF00))
  (chk "pal-green"  (= (s16-pal-rgb 2) #x00FF00))
  (chk "pal-red"    (= (s16-pal-rgb #x401) #xFF0000))
  ;; BG page 0 tile (0,0) = tile 1; FG page 1 tile (2,2) = tile 2
  (s16-write16 #x40FF80 0)
  (s16-write16 #x40FF82 1)
  (s16-write16 #x400000 1)
  (s16-write16 #x401104 2)
  ;; Sprite 0 at (64, 32), 16x16, colour 1
  (s16-write16 #x440000 #x3020)
  (s16-write16 #x440002 #x00FD)
  (s16-write16 #x440004 #x0008)
  (s16-write16 #x440006 #x0008)
  (s16-write16 #x440008 #x0000)
  (s16-write16 #x440010 #xFFFF)
  (s16-render-frame)
  (chk "bg-tile"  (= (s16-pixel 0 0) #xFFFF00))
  (chk "fg-tile"  (= (s16-pixel 16 16) #x00FF00))
  (chk "spr-px"   (= (s16-pixel 68 36) #xFF0000))
  (chk "backdrop" (= (s16-pixel 200 100) #x0000FF))
  (format t "segas16-dev: ~D failures~%" *fails*)
  (if (= *fails* 0) (format t "PASS~%") (format t "FAIL~%")))

(run)
