;;;; cart.lisp - MSX1 cartridge ROM (.rom) and optional 32 KiB BIOS loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.msx1)

(defun cart-parse-entry ()
  "inspect loaded cartridge for MSX AB header (41h 42h) and extract 16-bit LE INIT vector"
  (if (and (>= *cart-size* 4)
           (= (mem-read 8 +cart+) #x41)
           (= (mem-read 8 (+ +cart+ 1)) #x42))
      (let ((init (logior (mem-read 8 (+ +cart+ 2))
                          (ash (mem-read 8 (+ +cart+ 3)) 8))))
        (declare (type u16 init))
        (setq *cart-entry* (if (= init 0) #x4000 init)))
      (setq *cart-entry* #x4000))
  nil)

(defun cart-load-bytes (src len)
  "load a cartridge image of LEN bytes (1..65536) from staging address SRC"
  (declare (type u32 src len))
  (when (or (= len 0) (> len #x10000))
    (return-from cart-load-bytes 1))
  (dotimes (i #x10000) (mem-write 8 (+ +cart+ i) #xFF))
  (dotimes (i len) (mem-write 8 (+ +cart+ i) (mem-read 8 (+ src i))))
  (setq *cart-size* len)
  (cart-parse-entry)
  0)

(defun cart-load (arg)
  "load MSX1 cartridge ROM from command-line argument ARG -> 0 or error"
  (declare (type u32 arg))
  (arg-file-load (size arg +cart+ 1 #x10000) "run" "MSX1 cartridge ROM"
    (setq *cart-size* size)
    (cart-parse-entry)
    0))

(defun bios-load (arg)
  "load optional 32 KiB MSX1 BIOS ROM from command-line argument ARG -> 0 or error"
  (declare (type u32 arg))
  (arg-file-load (size arg +bios+ #x4000 #x8000) "run" "MSX1 BIOS ROM"
    (setq *bios-size* size)
    0))
