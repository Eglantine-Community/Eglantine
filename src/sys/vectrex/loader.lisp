;;;; loader.lisp - Vectrex cartridge ROM (0000h-7FFFh) and optional 8 KiB BIOS (E000h-FFFFh) loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.vectrex)

(defun cart-load-bytes (buf len)
  (declare (type u32 buf len))
  (when (= len 0) (return-from cart-load-bytes 1))
  (dotimes (i #x8000) (mem-write 8 (+ +cart+ i) #xFF))
  (let ((n (min len #x8000)))
    (declare (type u32 n))
    (dotimes (i n) (mem-write 8 (+ +cart+ i) (mem-read 8 (+ buf i))))
    (setq *cart-size* n))
  0)

(defun cart-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x8000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #x8000) "run" "Vectrex cartridge ROM"
      (cart-load-bytes buf size))))

(defun bios-load-bytes (buf len)
  (declare (type u32 buf len))
  (when (= len 0) (return-from bios-load-bytes 1))
  (dotimes (i #x2000) (mem-write 8 (+ +bios+ i) #xFF))
  (let ((n (min len #x2000)))
    (declare (type u32 n))
    (dotimes (i n) (mem-write 8 (+ +bios+ i) (mem-read 8 (+ buf i))))
    (setq *bios-size* n))
  0)

(defun bios-load (arg)
  (declare (type u32 arg))
  (arg-file-load (size arg +bios+ 1 #x2000) "run" "Vectrex executive BIOS ROM"
    (setq *bios-size* size)
    0))
