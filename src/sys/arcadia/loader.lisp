;;;; loader.lisp - Emerson Arcadia 2001 cartridge ROM loader (4 KiB / 8 KiB).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.arcadia)

(defun rom-load-bytes (buf n)
  (declare (type u32 buf n))
  (dotimes (i #x2000) (mem-write 8 (+ +cart-rom+ i) 0))
  (when (= n 0) (return-from rom-load-bytes -1))
  (let ((len (min #x2000 n)))
    (declare (type u32 len))
    (dotimes (i len)
      (mem-write 8 (+ +cart-rom+ i) (mem-read 8 (+ buf i))))
    (setq *rom-size* len))
  0)

(defun rom-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x4000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #x4000) "run" "Arcadia 2001 cartridge ROM"
      (rom-load-bytes buf size))))
