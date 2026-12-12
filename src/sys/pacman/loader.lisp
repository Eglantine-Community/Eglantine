;;;; loader.lisp - Namco Z80 arcade board ROM / PACM bundle loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.pacman)

(defun pac-rd32-le (base off)
  (declare (type u32 base off))
  (logior (mem-read 8 (+ base off))
          (ash (mem-read 8 (+ base off 1)) 8)
          (ash (mem-read 8 (+ base off 2)) 16)
          (ash (mem-read 8 (+ base off 3)) 24)))

(defun pac-load-bytes (buf sz)
  "load a PACM bundle or raw Z80 Program ROM from staging buffer BUF (SZ bytes)"
  (declare (type u32 buf sz))
  (when (= sz 0) (return-from pac-load-bytes 1))
  (pac-init-default-gfx)
  (if (and (>= sz 16)
           (= (mem-read 8 buf) #x50)        ; 'P'
           (= (mem-read 8 (+ buf 1)) #x41)  ; 'A'
           (= (mem-read 8 (+ buf 2)) #x43)  ; 'C'
           (= (mem-read 8 (+ buf 3)) #x4D)) ; 'M'
      (let* ((plen (min (pac-rd32-le buf 4) +prom-max+))
             (tlen (min (pac-rd32-le buf 8) 4096))
             (slen (min (pac-rd32-le buf 12) 4096))
             (off 16))
        (declare (type u32 plen tlen slen off))
        (dotimes (i plen)
          (when (< (+ off i) sz) (mem-write 8 (+ +prom+ i) (mem-read 8 (+ buf off i)))))
        (setq *prom-size* plen off (+ off plen))
        (dotimes (i tlen)
          (when (< (+ off i) sz) (mem-write 8 (+ +tilerom+ i) (mem-read 8 (+ buf off i)))))
        (setq off (+ off tlen))
        (dotimes (i slen)
          (when (< (+ off i) sz) (mem-write 8 (+ +sprrom+ i) (mem-read 8 (+ buf off i)))))
        (say 1 "pacman: loaded PACM bundle (prg " (udec plen) ", tiles " (udec tlen) ")"))
      (let ((plen (min sz +prom-max+)))
        (declare (type u32 plen))
        (dotimes (i plen) (mem-write 8 (+ +prom+ i) (mem-read 8 (+ buf i))))
        (setq *prom-size* plen)
        (say 1 "pacman: loaded raw ROM (" (udec plen) " bytes)")))
  0)

(defun pac-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x10000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #x10000) "run" "Namco Z80 PACM / ROM image"
      (pac-load-bytes buf size))))
