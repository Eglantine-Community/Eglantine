;;;; cart.lisp - ColecoVision cartridge ROM (.col/.rom) and optional 8 KiB BIOS loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.coleco)

(defun cart-parse-entry ()
  "check for ColecoVision 55h AAh / AAh 55h cartridge signature and read START_GAME vector at 800Ah"
  (let ((b0 (mem-read 8 +cart+))
        (b1 (mem-read 8 (+ +cart+ 1))))
    (declare (type u8 b0 b1))
    (if (and (>= *cart-size* 12)
             (or (and (= b0 #x55) (= b1 #xAA))
                 (and (= b0 #xAA) (= b1 #x55))))
        (let ((ent (logior (mem-read 8 (+ +cart+ #x0A))
                           (ash (mem-read 8 (+ +cart+ #x0B)) 8))))
          (declare (type u16 ent))
          (setq *cart-entry* (if (>= ent #x8000) ent #x8000)))
        (setq *cart-entry* #x8000)))
  nil)

(defun cart-load-bytes (src len)
  "load a cartridge image of LEN bytes (1..32768) from staging address SRC"
  (declare (type u32 src len))
  (when (or (= len 0) (> len #x8000))
    (return-from cart-load-bytes 1))
  (dotimes (i #x8000) (mem-write 8 (+ +cart+ i) #xFF))
  (dotimes (i len) (mem-write 8 (+ +cart+ i) (mem-read 8 (+ src i))))
  (setq *cart-size* len)
  (cart-parse-entry)
  0)

(defun cart-load (arg)
  "load ColecoVision cartridge ROM from command-line argument ARG -> 0 or error"
  (declare (type u32 arg))
  (arg-file-load (size arg +cart+ 1 #x8000) "run" "ColecoVision cartridge ROM"
    (setq *cart-size* size)
    (cart-parse-entry)
    0))

(defun bios-load (arg)
  "load optional 8 KiB ColecoVision BIOS ROM from command-line argument ARG -> 0 or error"
  (declare (type u32 arg))
  (arg-file-load (size arg +bios+ #x2000 #x2000) "run" "ColecoVision BIOS ROM"
    (setq *bios-size* size)
    0))
