;;;; loader.lisp - TKG4 arcade ROM loader (flat Z80 ROM or DKG4 multi-ROM bundle).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; DKG4 bundle header (24 bytes):
;;;;   0..3   "DKG4"
;;;;   4..7   u32 LE Z80 ROM size (max 16384)
;;;;   8..11  u32 LE 8035 Sound ROM size (max 4096)
;;;;  12..15  u32 LE Tile CHR size (max 4096)
;;;;  16..19  u32 LE Sprite CHR size (max 8192)
;;;;  20..23  u32 LE Palette PROM size (max 1024, 256 x u32 XRGB)

(in-package :sys.dkong)

(defun dk-rd-le32 (base off)
  (declare (type u32 base off))
  (logior (mem-read 8 (+ base off))
          (ash (mem-read 8 (+ base off 1)) 8)
          (ash (mem-read 8 (+ base off 2)) 16)
          (ash (mem-read 8 (+ base off 3)) 24)))

(defun dk-copy-bytes (dst src len)
  (declare (type u32 dst src len))
  (dotimes (i len)
    (mem-write 8 (+ dst i) (mem-read 8 (+ src i))))
  nil)

(defun rom-load-bytes (buf n)
  "load a flat Z80 ROM or DKG4 bundle from staging buffer BUF of length N; returns 0 on success"
  (declare (type u32 buf n))
  (when (= n 0)
    (return-from rom-load-bytes 1))
  (dotimes (i #x4000) (mem-write 8 (+ +zrom+ i) 0))
  (dotimes (i #x1000) (mem-write 8 (+ +srom+ i) 0))
  (dotimes (i #x1000) (mem-write 8 (+ +tile-chr+ i) 0))
  (dotimes (i #x2000) (mem-write 8 (+ +spr-chr+ i) 0))
  (dk-pal-init)
  (if (and (>= n 24)
           (= (mem-read 8 buf) #x44)
           (= (mem-read 8 (+ buf 1)) #x4B)
           (= (mem-read 8 (+ buf 2)) #x47)
           (= (mem-read 8 (+ buf 3)) #x34))
      (let* ((zsz (min #x4000 (dk-rd-le32 buf 4)))
             (ssz (min #x1000 (dk-rd-le32 buf 8)))
             (tsz (min #x1000 (dk-rd-le32 buf 12)))
             (gsz (min #x2000 (dk-rd-le32 buf 16)))
             (psz (min #x0400 (dk-rd-le32 buf 20)))
             (cur (+ buf 24)))
        (declare (type u32 zsz ssz tsz gsz psz cur))
        (dk-copy-bytes +zrom+ cur zsz) (setq cur (+ cur zsz))
        (dk-copy-bytes +srom+ cur ssz) (setq cur (+ cur ssz))
        (dk-copy-bytes +tile-chr+ cur tsz) (setq cur (+ cur tsz))
        (dk-copy-bytes +spr-chr+ cur gsz) (setq cur (+ cur gsz))
        (when (> psz 0) (dk-copy-bytes +pal-prom+ cur psz))
        (setq *zrom-size* zsz *srom-size* ssz))
      (let ((zsz (min #x4000 (the u32 n))))
        (declare (type u32 zsz))
        (dk-copy-bytes +zrom+ buf zsz)
        (setq *zrom-size* zsz *srom-size* 0)))
  0)

(defun rom-load (arg)
  "load a flat Z80 ROM or DKG4 bundle from command-line ARG into guest memory; returns 0 on success"
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x10000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #x10000) "run" "TKG4 ROM image"
      (rom-load-bytes buf size))))
