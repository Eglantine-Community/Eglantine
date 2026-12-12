;;;; loader.lisp - Quadra 800 ROM ($40800000) and flat 68040 binary loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.mac)

(defun q8-ram-write32 (addr v)
  (declare (type u32 addr v))
  (when (< (+ addr 3) *ram-size*)
    (mem-write 8 (+ +ram+ addr)     (logand (ash v -24) #xFF))
    (mem-write 8 (+ +ram+ addr 1)   (logand (ash v -16) #xFF))
    (mem-write 8 (+ +ram+ addr 2)   (logand (ash v -8)  #xFF))
    (mem-write 8 (+ +ram+ addr 3)   (logand v           #xFF)))
  nil)

(defun rom-load-bytes (buf size)
  "load a 512 KiB or 1 MiB Quadra ROM staged at BUF into +ROM+ ($40800000)"
  (declare (type u32 buf size))
  (if (or (< size #x10000) (> size +rom-max+))
      (progn
        (say 0 "mac: ROM size (" (udec size) " bytes) out of supported range (64 KiB..1 MiB)")
        fmt-e-format)
      (progn
        (dotimes (i size)
          (mem-write 8 (+ +rom+ i) (mem-read 8 (+ buf i))))
        (setq *rom-size* size)
        (say 1 "mac: ROM loaded (" (udec size) " bytes) at $40800000")
        0)))

(defun rom-load (path-arg)
  (declare (type u32 path-arg))
  (let ((buf 0))
    (declare (type u32 buf))
    (arg-file-load (size path-arg (setq buf (stage-alloc size)) #x10000 +rom-max+) "mac" "the ROM"
      (rom-load-bytes buf size))))

(defun image-load-bytes (buf size)
  "load a flat 68040 binary (at +LOAD-BASE+) or a 512 KiB/1 MiB ROM image staged at BUF"
  (declare (type u32 buf size))
  (cond
    ((< size 2)
     (say 0 "mac: image is smaller than 2 bytes")
     fmt-e-format)
    ((or (= size #x80000) (= size #x100000))
     (rom-load-bytes buf size))
    ((> (+ +load-base+ size) *ram-size*)
     (say 0 "mac: binary (" (udec size) " bytes) exceeds DRAM")
     fmt-e-format)
    (t
     (dotimes (i size)
       (mem-write 8 (+ +ram+ +load-base+ i) (mem-read 8 (+ buf i))))
     (setq *entry* +load-base+)
     (say 1 "mac: flat 68040 binary loaded at $" (hex +load-base+ 8) " (" (udec size) " bytes)")
     0)))

(defun image-load (path-arg)
  (declare (type u32 path-arg))
  (let ((buf 0))
    (declare (type u32 buf))
    (arg-file-load (size path-arg (setq buf (stage-alloc size)) 2 +ram-max+) "mac" "the program image"
      (image-load-bytes buf size))))
