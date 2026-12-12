;;;; loader.lisp - TRS-80 Color Computer .BIN chunked binary and Program Pak ROM loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.coco)

(defun bin-load-bytes (buf len)
  "load CoCo .BIN (00 len_be addr_be data... FF 00 00 exec_be) or flat cartridge ROM at C000h"
  (declare (type u32 buf len))
  (when (< len 5) (return-from bin-load-bytes 1))
  (setq *rom-size* 0 *entry-addr* #x0E00)
  (if (= (mem-read 8 buf) #x00)
      ;; CoCo Disk BASIC .BIN chunked format
      (let ((pos 0) (have-entry 0))
        (declare (type u32 pos) (type u8 have-entry))
        (loop while (<= (+ pos 5) len) do
          (let* ((flag (mem-read 8 (+ buf pos)))
                 (clen (logior (ash (mem-read 8 (+ buf pos 1)) 8) (mem-read 8 (+ buf pos 2))))
                 (addr (logior (ash (mem-read 8 (+ buf pos 3)) 8) (mem-read 8 (+ buf pos 4)))))
            (declare (type u8 flag) (type u16 clen addr))
            (setq pos (+ pos 5))
            (cond
              ((= flag #xFF)
               (setq *entry-addr* addr have-entry 1)
               (return))
              ((= flag #x00)
               (when (= have-entry 0) (setq *entry-addr* addr have-entry 1))
               (dotimes (i clen)
                 (when (< pos len)
                   (mem-write 8 (+ +ram+ (wrap 16 (+ addr i))) (mem-read 8 (+ buf pos)))
                   (setq pos (+ pos 1)))))
              (t (return))))))
      ;; Flat Program Pak ROM at C000h
      (let ((n (min len #x3F00)))
        (declare (type u32 n))
        (dotimes (i n) (mem-write 8 (+ +rom+ i) (mem-read 8 (+ buf i))))
        (setq *rom-size* n *entry-addr* #xC000)))
  0)

(defun bin-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x10000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #x10000) "run" "Color Computer .BIN / ROM image"
      (bin-load-bytes buf size))))
