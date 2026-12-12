;;;; loader.lisp - BBC Micro binary (4-byte addr+len header / flat) and OS/Sideways ROM loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.bbcmicro)

(defun bin-load-bytes (src n)
  "load BBC Micro binary from SRC: detects 4-byte LE (addr, len) header, else loads at 0E00h"
  (declare (type u32 src n))
  (if (= n 0)
      (progn (say 0 "bbcmicro: empty image") 1)
      (let ((load-addr #x0E00) (off 0) (len n))
        (declare (type u16 load-addr) (type u32 off len))
        (when (>= n 4)
          (let ((hdr-addr (logior (mem-read 8 (+ src 0)) (ash (mem-read 8 (+ src 1)) 8)))
                (hdr-len (logior (mem-read 8 (+ src 2)) (ash (mem-read 8 (+ src 3)) 8))))
            (declare (type u16 hdr-addr hdr-len))
            (when (and (= (+ hdr-len 4) n) (< hdr-addr #x8000))
              (setq load-addr hdr-addr off 4 len hdr-len))))
        (let ((max-len (- #x8000 load-addr)))
          (declare (type u32 max-len))
          (when (> len max-len) (setq len max-len))
          (dotimes (i len)
            (mem-write 8 (+ +ram+ load-addr i) (mem-read 8 (+ src off i))))
          (setq *bin-entry* load-addr)
          0))))

(defun bin-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x8004)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #x8004) "run" "BBC Micro binary image"
      (bin-load-bytes buf size))))

(defun os-load (arg)
  (declare (type u32 arg))
  (arg-file-load (size arg +osrom+ 1 #x4000) "run" "BBC Micro MOS OS ROM"
    (setq *os-size* size)
    0))

(defun srom-load (arg)
  (declare (type u32 arg))
  (arg-file-load (size arg +srom+ 1 #x4000) "run" "BBC Micro Sideways ROM"
    (setq *srom-size* size)
    0))
