;;;; loader.lisp - Sega System 16B bundle ("S16B") and raw 68000 Program ROM loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.segas16)

(defun s16-rd32-be (base off)
  (declare (type u32 base off))
  (logior (ash (mem-read 8 (+ base off)) 24)
          (ash (mem-read 8 (+ base off 1)) 16)
          (ash (mem-read 8 (+ base off 2)) 8)
          (mem-read 8 (+ base off 3))))

(defun s16-load-bytes (buf sz)
  "load an S16B bundle (68k + Z80 + tile + sprite ROMs) or raw 68000 ROM from staging buffer BUF"
  (declare (type u32 buf sz))
  (when (= sz 0) (return-from s16-load-bytes 1))
  (s16-init-default-gfx)
  (setq *prom-size* 0 *srom-size* 0)
  (if (and (>= sz 20)
           (= (mem-read 8 buf) #x53)        ; 'S'
           (= (mem-read 8 (+ buf 1)) #x31)  ; '1'
           (= (mem-read 8 (+ buf 2)) #x36)  ; '6'
           (= (mem-read 8 (+ buf 3)) #x42)) ; 'B'
      (let* ((plen (min (s16-rd32-be buf 4) +prom-max+))
             (slen (min (s16-rd32-be buf 8) +srom-max+))
             (tlen (min (s16-rd32-be buf 12) +tilerom-max+))
             (rlen (min (s16-rd32-be buf 16) +sprrom-max+))
             (off 20))
        (declare (type u32 plen slen tlen rlen off))
        (dotimes (i plen)
          (when (< (+ off i) sz) (mem-write 8 (+ +prom+ i) (mem-read 8 (+ buf off i)))))
        (setq *prom-size* plen off (+ off plen))
        (dotimes (i slen)
          (when (< (+ off i) sz) (mem-write 8 (+ +srom+ i) (mem-read 8 (+ buf off i)))))
        (setq *srom-size* slen off (+ off slen))
        (when (> tlen 0)
          (dotimes (i tlen)
            (when (< (+ off i) sz) (mem-write 8 (+ +tilerom+ i) (mem-read 8 (+ buf off i)))))
          (setq *tile-size* tlen off (+ off tlen)))
        (when (> rlen 0)
          (dotimes (i rlen)
            (when (< (+ off i) sz) (mem-write 8 (+ +sprrom+ i) (mem-read 8 (+ buf off i)))))
          (setq *spr-size* rlen))
        (say 1 "segas16: loaded S16B bundle (68k " (udec plen) ", z80 " (udec slen) ")"))
      (let ((plen (min sz +prom-max+)))
        (declare (type u32 plen))
        (dotimes (i plen) (mem-write 8 (+ +prom+ i) (mem-read 8 (+ buf i))))
        (setq *prom-size* plen)
        (say 1 "segas16: loaded raw 68000 ROM (" (udec plen) " bytes)")))
  0)

(defun s16-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x100000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #x100000) "run" "Sega System 16B S16B / ROM image"
      (s16-load-bytes buf size))))
