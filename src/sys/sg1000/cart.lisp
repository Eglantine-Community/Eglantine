;;;; cart.lisp - SG-1000 cartridge ROM loader (up to 48 KiB at 0000h-BFFFh).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.sg1000)

(defun cart-load-bytes (src n)
  "copy N bytes of SG-1000 cartridge ROM from guest buffer SRC into +CART+"
  (declare (type u32 src n))
  (if (= n 0)
      (progn (say 0 "sg1000: empty cartridge image") 1)
      (let ((len (if (> n #xC000) #xC000 n)))
        (declare (type u32 len))
        (dotimes (i len)
          (mem-write 8 (+ +cart+ i) (mem-read 8 (+ src i))))
        (setq *cart-size* len)
        0)))

(defun cart-load (arg)
  "load SG-1000 cartridge ROM (.sg / .rom) from command-line argument ARG -> 0 or error"
  (declare (type u32 arg))
  (arg-file-load (size arg +cart+ 1 #xC000) "run" "SG-1000 cartridge ROM"
    (setq *cart-size* size)
    0))
