;;;; dev.lisp - Arcadia 2001 unit tests: Signetics 2637 UVI tiles/UDGs/sprites, 3-ch audio, pads.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.arcadia)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~X want ~X~%" name got want)))

(defun run-tests ()
  (setq *audio-on* 0)
  (arc-power-on 1)
  ;; 1. UVI hi-res tilemap + UDG sprite rendering & collision detection
  (arc-write8 #x18F8 #x8E) ; Hi-res, BG=Blue(6), Spr0/1=Yellow(1)
  (arc-write8 #x18F9 #x28) ; FG=White(0), Spr2/3=Red(5)
  (arc-write8 #x1800 #x01) ; Tile (0,0) = solid block
  (dotimes (i 8) (arc-write8 (+ #x1980 i) #xFF)) ; UDG 0 = solid 8x8
  (arc-write8 #x18F0 32) (arc-write8 #x18F1 32)  ; Sprite 0 at (32, 32)
  (arc-uvi-render)
  (chk "tile-px" (arc-uvi-pixel 2 2) #xFFFFFF)
  (chk "spr-px"  (arc-uvi-pixel 34 34) #xFFFF00)
  (chk "bg-px"   (arc-uvi-pixel 100 100) #x0000E0)

  ;; 2. Controller inputs
  (arc-pad-set 0 #x55)
  (chk "pad1" (arc-read8 #x18FE) #x55)

  ;; 3. 3-channel UVI audio
  (arc-write8 #x18FA #x18)
  (arc-write8 #x18FC #x24)
  (arc-write8 #x18FB #x1F)
  (arc-audio-advance 20000)
  (chk "audio-nz" (if (> *audio-nonzero* 0) 1 0) 1)

  (format t "arcadia_dev: ~D failures~%" *fails*)
  (when (> *fails* 0) (error "arcadia_dev failed")))

(run-tests)
