;;;; lowerkmd.lisp - FastRPC resolute lowered to C and run on a host without Qualcomm DSP devices.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Verifies:
;;;;   1. tools/ctil/resolute/fastrpc/{fastrpc.h,fastrpc.c} compiles cleanly (-Wall -Wextra -Werror)
;;;;      with the lowered description and gracefully reports unavailable /dev/fastrpc-* / /dev/adsprpc-smd*
;;;;      devices on x86-64 without crashing.
;;;;   2. FASTRPC_SCALARS bitfield encoding and minimal Hexagon ELF32 emission execute cleanly in lowered C.

(in-package :isa.hexagon)

(defvar *frpc0* (make-fastrpc-dev))
(declaim (type fastrpc-dev *frpc0*))
(defvar *helf0* (make-hex-elf))
(declaim (type hex-elf *helf0*))
(defvar *hwords0* (make-array 14336 :element-type '(unsigned-byte 32) :initial-element 0))
(declaim (type (simple-array (unsigned-byte 32) (14336)) *hwords0*))

(define-entry main "main" ()
  (let ((ok (fastrpc-open *frpc0*)))
    (host-write-string "fastrpc open: ")
    (host-write-dec ok)
    (host-newline)
    (fastrpc-close *frpc0*))
  (let ((sc (fastrpc-scalars-ex 1 7 2 1 0 0)))
    (host-write-string "scalars: ")
    (host-write-hex sc 8)
    (host-write-string " len=")
    (host-write-udec (fastrpc-scalars-length sc))
    (host-newline))
  ;; Two minimal Hexagon packet words (NOP + JUMPR LR) packaged as ELF32 v73
  (setf (aref *hwords0* 0) #x7F00C000
        (aref *hwords0* 1) #x529FC000)
  (let ((sz (hex-elf-write *helf0* *hwords0* 2 73 #x1000 +hex-elf-et-dyn+)))
    (host-write-string "elf32: bytes=")
    (host-write-udec sz)
    (host-write-string " magic=")
    (host-write-hex (aref (hex-elf-bytes *helf0*) 0) 2)
    (host-write-string " em=")
    (host-write-udec (logior (aref (hex-elf-bytes *helf0*) 18)
                             (ash (aref (hex-elf-bytes *helf0*) 19) 8)))
    (host-newline)))

#-ctil (main)
