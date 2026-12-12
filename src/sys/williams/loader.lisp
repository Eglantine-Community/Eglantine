;;;; loader.lisp - Williams 6809 ROM image loader (12 KiB D000h-FFFFh or 48 KiB banked bundle).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.williams)

(defun rom-load-bytes (buf len)
  "load Williams ROM image from BUF (LEN bytes): <=12 KiB into D000h-FFFFh, >12 KiB puts tail in D000h and head in bank ROM"
  (declare (type u32 buf len))
  (when (= len 0) (return-from rom-load-bytes 1))
  (dotimes (i #x3000) (mem-write 8 (+ +rom+ i) #xFF))
  (dotimes (i #x9000) (mem-write 8 (+ +bank-rom+ i) #xFF))
  (cond
    ((<= len #x3000)
     (let ((base (- #x3000 len)))
       (declare (type u32 base))
       (dotimes (i len)
         (mem-write 8 (+ +rom+ base i) (mem-read 8 (+ buf i))))
       (setq *rom-size* len *bank-rom-size* 0)))
    (t
     (let* ((bank-len (min (- len #x3000) #x9000))
            (prog-off (- len #x3000)))
       (declare (type u32 bank-len prog-off))
       (dotimes (i bank-len)
         (mem-write 8 (+ +bank-rom+ i) (mem-read 8 (+ buf i))))
       (dotimes (i #x3000)
         (mem-write 8 (+ +rom+ i) (mem-read 8 (+ buf prog-off i))))
       (setq *rom-size* #x3000 *bank-rom-size* bank-len))))
  0)

(defun rom-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x10000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #x10000) "run" "Williams 6809 ROM image"
      (rom-load-bytes buf size))))
