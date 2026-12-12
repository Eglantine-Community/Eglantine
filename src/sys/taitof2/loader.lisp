;;;; loader.lisp - Taito F2 P-ROM / TF2! multi-ROM bundle loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; TF2! bundle header (28 bytes):
;;;;   0..3   "TF2!"
;;;;   4..7   u32 LE 68000 Program ROM size (max 1 MiB)
;;;;   8..11  u32 LE Z80 Sound ROM size (max 64 KiB)
;;;;  12..15  u32 LE TC0100SCN Tile GFX size (max 64 KiB)
;;;;  16..19  u32 LE TC0200OBJ Sprite GFX size (max 64 KiB)
;;;;  20..23  u32 LE YM2610 ADPCM-A ROM size (max 64 KiB)
;;;;  24..27  u32 LE YM2610 ADPCM-B ROM size (max 64 KiB)

(in-package :sys.taitof2)

(defun tf2-rd-le32 (base off)
  (declare (type u32 base off))
  (logior (mem-read 8 (+ base off))
          (ash (mem-read 8 (+ base off 1)) 8)
          (ash (mem-read 8 (+ base off 2)) 16)
          (ash (mem-read 8 (+ base off 3)) 24)))

(defun tf2-copy (dst src len)
  (declare (type u32 dst src len))
  (dotimes (i len)
    (mem-write 8 (+ dst i) (mem-read 8 (+ src i))))
  nil)

(defun rom-load-bytes (buf n)
  (declare (type u32 buf n))
  (when (= n 0) (return-from rom-load-bytes 1))
  (setq *prom-size* 0 *srom-size* 0 *tchr-size* 0 *schr-size* 0
        *adpcma-size* 0 *adpcmb-size* 0)
  (if (and (>= n 28)
           (= (mem-read 8 buf) #x54)       ; T
           (= (mem-read 8 (+ buf 1)) #x46) ; F
           (= (mem-read 8 (+ buf 2)) #x32) ; 2
           (= (mem-read 8 (+ buf 3)) #x21)) ; !
      (let* ((psz (min #x100000 (tf2-rd-le32 buf 4)))
             (ssz (min #x10000  (tf2-rd-le32 buf 8)))
             (tsz (min #x10000  (tf2-rd-le32 buf 12)))
             (gsz (min #x10000  (tf2-rd-le32 buf 16)))
             (asz (min #x10000  (tf2-rd-le32 buf 20)))
             (bsz (min #x10000  (tf2-rd-le32 buf 24)))
             (cur (+ buf 28)))
        (declare (type u32 psz ssz tsz gsz asz bsz cur))
        (tf2-copy +prom+ cur psz)   (setq cur (+ cur psz))
        (tf2-copy +srom+ cur ssz)   (setq cur (+ cur ssz))
        (tf2-copy +tchr+ cur tsz)   (setq cur (+ cur tsz))
        (tf2-copy +schr+ cur gsz)   (setq cur (+ cur gsz))
        (tf2-copy +adpcma+ cur asz) (setq cur (+ cur asz))
        (tf2-copy +adpcmb+ cur bsz)
        (setq *prom-size* psz *srom-size* ssz *tchr-size* tsz *schr-size* gsz
              *adpcma-size* asz *adpcmb-size* bsz))
      (let ((psz (min #x100000 (the u32 n))))
        (declare (type u32 psz))
        (tf2-copy +prom+ buf psz)
        (setq *prom-size* psz)))
  0)

(defun rom-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x140000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #x140000) "run" "Taito F2 ROM image"
      (rom-load-bytes buf size))))
