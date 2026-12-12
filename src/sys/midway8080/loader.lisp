;;;; loader.lisp - Midway 8080 8 KiB Program ROM loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.midway8080)

(defun mw-rom-load-bytes (src len)
  "load a Program ROM image of LEN bytes (1..8192) from staging address SRC"
  (declare (type u32 src len))
  (when (or (= len 0) (> len #x2000))
    (return-from mw-rom-load-bytes 1))
  (dotimes (i #x2000) (mem-write 8 (+ +rom+ i) 0))
  (dotimes (i len) (mem-write 8 (+ +rom+ i) (mem-read 8 (+ src i))))
  (setq *rom-size* len)
  0)

(defun mw-rom-load (arg)
  "load Midway 8080 Program ROM from command-line argument ARG -> 0 or error"
  (declare (type u32 arg))
  (dotimes (i #x2000) (mem-write 8 (+ +rom+ i) 0))
  (arg-file-load (size arg +rom+ 1 #x2000) "run" "Midway 8080 Program ROM"
    (setq *rom-size* size)
    0))
