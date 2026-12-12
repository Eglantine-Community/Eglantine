;;;; loader.lisp - Apple II DOS-3.3 binary (4-byte addr+len header) / flat binary & ROM loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.apple2)

(defun bin-load-bytes (src n)
  "load Apple II binary from SRC: auto-detects 4-byte LE (addr, len) header, else loads at 0800h"
  (declare (type u32 src n))
  (if (= n 0)
      (progn (say 0 "apple2: empty binary image") 1)
      (let ((load-addr #x0800)
            (off 0)
            (len n))
        (declare (type u16 load-addr) (type u32 off len))
        (when (>= n 4)
          (let ((hdr-addr (logior (mem-read 8 (+ src 0)) (ash (mem-read 8 (+ src 1)) 8)))
                (hdr-len (logior (mem-read 8 (+ src 2)) (ash (mem-read 8 (+ src 3)) 8))))
            (declare (type u16 hdr-addr hdr-len))
            (when (and (= (+ hdr-len 4) n) (< hdr-addr #xC000))
              (setq load-addr hdr-addr off 4 len hdr-len))))
        (let ((max-len (- #xC000 load-addr)))
          (declare (type u32 max-len))
          (when (> len max-len) (setq len max-len))
          (dotimes (i len)
            (mem-write 8 (+ +ram+ load-addr i) (mem-read 8 (+ src off i))))
          (setq *bin-entry* load-addr)
          0))))

(defun bin-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #xC004)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #xC004) "run" "Apple II binary image"
      (bin-load-bytes buf size))))

(defun rom-load (arg)
  (declare (type u32 arg))
  (arg-file-load (size arg +rom+ 1 #x3000) "run" "Apple II Monitor/Applesoft ROM"
    (setq *rom-size* size)
    0))
