;;;; loader.lisp - Galaxian-class ROM loader (flat Z80 ROM or GALX multi-ROM bundle).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; GALX bundle header (20 bytes):
;;;;   0..3   "GALX"
;;;;   4..7   u32 LE Z80 ROM size (max 16384)
;;;;   8..11  u32 LE Tile CHR size (max 4096)
;;;;  12..15  u32 LE Sprite CHR size (max 4096)
;;;;  16..19  u32 LE Palette PROM size (max 32)

(in-package :sys.galaxian)

(defun gx-rd-le32 (base off)
  (declare (type u32 base off))
  (logior (mem-read 8 (+ base off))
          (ash (mem-read 8 (+ base off 1)) 8)
          (ash (mem-read 8 (+ base off 2)) 16)
          (ash (mem-read 8 (+ base off 3)) 24)))

(defun gx-copy (dst src len)
  (declare (type u32 dst src len))
  (dotimes (i len)
    (mem-write 8 (+ dst i) (mem-read 8 (+ src i))))
  nil)

(defun rom-load-bytes (buf n)
  (declare (type u32 buf n))
  (when (= n 0) (return-from rom-load-bytes 1))
  (dotimes (i #x4000) (mem-write 8 (+ +zrom+ i) 0))
  (dotimes (i #x1000) (mem-write 8 (+ +tile-chr+ i) 0))
  (dotimes (i #x1000) (mem-write 8 (+ +spr-chr+ i) 0))
  (gx-pal-init)
  (if (and (>= n 20)
           (= (mem-read 8 buf) #x47)       ; G
           (= (mem-read 8 (+ buf 1)) #x41) ; A
           (= (mem-read 8 (+ buf 2)) #x4C) ; L
           (= (mem-read 8 (+ buf 3)) #x58)) ; X
      (let* ((zsz (min #x4000 (gx-rd-le32 buf 4)))
             (tsz (min #x1000 (gx-rd-le32 buf 8)))
             (gsz (min #x1000 (gx-rd-le32 buf 12)))
             (psz (min 32 (gx-rd-le32 buf 16)))
             (cur (+ buf 20)))
        (declare (type u32 zsz tsz gsz psz cur))
        (gx-copy +zrom+ cur zsz)     (setq cur (+ cur zsz))
        (gx-copy +tile-chr+ cur tsz) (setq cur (+ cur tsz))
        (gx-copy +spr-chr+ cur gsz)  (setq cur (+ cur gsz))
        (when (> psz 0) (gx-copy +pal-prom+ cur psz))
        (setq *zrom-size* zsz))
      (let ((zsz (min #x4000 (the u32 n))))
        (declare (type u32 zsz))
        (gx-copy +zrom+ buf zsz)
        (setq *zrom-size* zsz)))
  0)

(defun rom-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x8000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #x8000) "run" "Galaxian ROM image"
      (rom-load-bytes buf size))))
