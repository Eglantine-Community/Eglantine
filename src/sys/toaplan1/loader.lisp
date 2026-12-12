;;;; loader.lisp - Toaplan 1 flat 68000 ROM and TP1! multi-ROM bundle loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.toaplan1)

(defun tp1-rd-le32 (buf off)
  (declare (type u32 buf off))
  (logior (mem-read 8 (+ buf off))
          (ash (mem-read 8 (+ buf off 1)) 8)
          (ash (mem-read 8 (+ buf off 2)) 16)
          (ash (mem-read 8 (+ buf off 3)) 24)))

(defun rom-load-bytes (buf n)
  "load a flat 68000 P-ROM or 'TP1!' bundle (68K + Z80 + Tile GFX + Sprite GFX)"
  (declare (type u32 buf n))
  (setq *prom-size* 0 *srom-size* 0 *tchr-size* 0 *schr-size* 0)
  (dotimes (i #x10000) (mem-write 8 (+ +tchr+ i) 0))
  (dotimes (i #x10000) (mem-write 8 (+ +schr+ i) 0))
  (when (< n 8) (return-from rom-load-bytes -1))
  (if (and (>= n 20)
           (= (mem-read 8 buf) #x54)         ; 'T'
           (= (mem-read 8 (+ buf 1)) #x50)   ; 'P'
           (= (mem-read 8 (+ buf 2)) #x31)   ; '1'
           (= (mem-read 8 (+ buf 3)) #x21))  ; '!'
      (let* ((l68k (min #x80000 (tp1-rd-le32 buf 4)))
             (lz80 (min #x10000 (tp1-rd-le32 buf 8)))
             (ltil (min #x10000 (tp1-rd-le32 buf 12)))
             (lspr (min #x10000 (tp1-rd-le32 buf 16)))
             (p (+ buf 20)))
        (declare (type u32 l68k lz80 ltil lspr p))
        (when (< n (+ 20 l68k lz80 ltil lspr))
          (return-from rom-load-bytes -1))
        (dotimes (i l68k) (mem-write 8 (+ +prom+ i) (mem-read 8 (+ p i))))
        (setq p (+ p l68k) *prom-size* l68k)
        (dotimes (i lz80) (mem-write 8 (+ +srom+ i) (mem-read 8 (+ p i))))
        (setq p (+ p lz80) *srom-size* lz80)
        (dotimes (i ltil) (mem-write 8 (+ +tchr+ i) (mem-read 8 (+ p i))))
        (setq p (+ p ltil) *tchr-size* ltil)
        (dotimes (i lspr) (mem-write 8 (+ +schr+ i) (mem-read 8 (+ p i))))
        (setq *schr-size* lspr)
        0)
      (let ((len (min #x80000 n)))
        (declare (type u32 len))
        (dotimes (i len) (mem-write 8 (+ +prom+ i) (mem-read 8 (+ buf i))))
        (setq *prom-size* len)
        0)))

(defun rom-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x100000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 8 #x100000) "run" "Toaplan 1 ROM image"
      (rom-load-bytes buf size))))
