;;;; loader.lisp - TI-99/4A Console ROM and Cartridge ROM / TI99 bundle loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.ti99)

(defun ti99-read-le32 (buf off)
  (declare (type u32 buf off))
  (logior (mem-read 8 (+ buf off))
          (ash (mem-read 8 (+ buf off 1)) 8)
          (ash (mem-read 8 (+ buf off 2)) 16)
          (ash (mem-read 8 (+ buf off 3)) 24)))

(defun rom-load-bytes (buf n)
  "load a flat TI-99/4A ROM image or 'TI99' Console+Cart bundle from guest memory BUF"
  (declare (type u32 buf n))
  (dotimes (i #x2000) (mem-write 8 (+ +console-rom+ i) 0))
  (dotimes (i #x2000) (mem-write 8 (+ +dsr-rom+ i) 0))
  (dotimes (i #x10000) (mem-write 8 (+ +cart-rom+ i) 0))
  (setq *cart-size* 0 *cart-bank* 0)
  (when (< n 4) (return-from rom-load-bytes -1))
  (if (and (>= n 12)
           (= (mem-read 8 buf) #x54)         ; 'T'
           (= (mem-read 8 (+ buf 1)) #x49)   ; 'I'
           (= (mem-read 8 (+ buf 2)) #x39)   ; '9'
           (= (mem-read 8 (+ buf 3)) #x39))  ; '9'
      (let* ((con-len (min #x2000 (ti99-read-le32 buf 4)))
             (crt-len (min #x10000 (ti99-read-le32 buf 8)))
             (p (+ buf 12)))
        (declare (type u32 con-len crt-len p))
        (when (< n (+ 12 con-len crt-len))
          (return-from rom-load-bytes -1))
        (dotimes (i con-len) (mem-write 8 (+ +console-rom+ i) (mem-read 8 (+ p i))))
        (setq p (+ p con-len))
        (dotimes (i crt-len) (mem-write 8 (+ +cart-rom+ i) (mem-read 8 (+ p i))))
        (setq *cart-size* crt-len)
        0)
      ;; Flat ROM: first up to 8 KiB -> Console ROM, remainder -> Cartridge ROM
      (let ((con-len (min #x2000 n)))
        (declare (type u32 con-len))
        (dotimes (i con-len) (mem-write 8 (+ +console-rom+ i) (mem-read 8 (+ buf i))))
        (when (> n #x2000)
          (let ((crt-len (min #x10000 (- n #x2000))))
            (declare (type u32 crt-len))
            (dotimes (i crt-len)
              (mem-write 8 (+ +cart-rom+ i) (mem-read 8 (+ buf #x2000 i))))
            (setq *cart-size* crt-len)))
        0)))

(defun rom-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x20000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 4 #x20000) "run" "TI-99/4A ROM image"
      (rom-load-bytes buf size))))
