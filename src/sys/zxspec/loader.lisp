;;;; loader.lisp - ZX Spectrum 48K .sna snapshot (49,179 bytes) and ROM/binary loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; 48K .sna format (27-byte header + 49,152 bytes RAM for 4000h..FFFFh):
;;;;   0: I, 1..2: HL', 3..4: DE', 5..6: BC', 7..8: AF',
;;;;   9..10: HL, 11..12: DE, 13..14: BC, 15..16: IY, 17..18: IX,
;;;;   19: IFF2 (bit 2), 20: R, 21..22: AF, 23..24: SP, 25: IM (0..2), 26: border (0..7).
;;;; On load, PC is popped from the stack at SP (as RETN does).

(in-package :sys.zxspec)

(defconstant +sna-size+ 49179)

(declaim (type (simple-array u8 (27)) *sna-hdr*))
(defparameter *sna-hdr* (make-array 27 :element-type 'u8 :initial-element 0))

(defun zx-load-sna-bytes (src len)
  "parse 49,179-byte 48K .sna snapshot from staging address SRC into RAM and *SNA-HDR*"
  (declare (type u32 src len))
  (when (/= len +sna-size+)
    (return-from zx-load-sna-bytes 1))
  (dotimes (i 27)
    (setf (aref *sna-hdr* i) (mem-read 8 (+ src i))))
  (dotimes (i #xC000)
    (mem-write 8 (+ +ram+ #x4000 i) (mem-read 8 (+ src 27 i))))
  (setq *sna-loaded* 1 *img-size* len)
  0)

(defun zx-apply-sna (cpu)
  "restore Z80 registers and ULA border from *SNA-HDR* and pop PC from SP"
  (declare (type z80 cpu))
  (setf (z80-i cpu) (aref *sna-hdr* 0)
        (z80-l2 cpu) (aref *sna-hdr* 1) (z80-h2 cpu) (aref *sna-hdr* 2)
        (z80-e2 cpu) (aref *sna-hdr* 3) (z80-d2 cpu) (aref *sna-hdr* 4)
        (z80-c2 cpu) (aref *sna-hdr* 5) (z80-b2 cpu) (aref *sna-hdr* 6)
        (z80-f2 cpu) (aref *sna-hdr* 7) (z80-a2 cpu) (aref *sna-hdr* 8)
        (z80-l cpu) (aref *sna-hdr* 9)  (z80-h cpu) (aref *sna-hdr* 10)
        (z80-e cpu) (aref *sna-hdr* 11) (z80-d cpu) (aref *sna-hdr* 12)
        (z80-c cpu) (aref *sna-hdr* 13) (z80-b cpu) (aref *sna-hdr* 14)
        (z80-iy cpu) (logior (aref *sna-hdr* 15) (ash (aref *sna-hdr* 16) 8))
        (z80-ix cpu) (logior (aref *sna-hdr* 17) (ash (aref *sna-hdr* 18) 8))
        (z80-iff1 cpu) (if (logbitp 2 (aref *sna-hdr* 19)) 1 0)
        (z80-iff2 cpu) (if (logbitp 2 (aref *sna-hdr* 19)) 1 0)
        (z80-r cpu) (aref *sna-hdr* 20)
        (z80-f cpu) (aref *sna-hdr* 21) (z80-a cpu) (aref *sna-hdr* 22)
        (z80-im cpu) (min (aref *sna-hdr* 25) 2))
  (setq *ula-border* (logand (aref *sna-hdr* 26) 7))
  ;; Pop PC from stack at SP
  (let* ((sp (logior (aref *sna-hdr* 23) (ash (aref *sna-hdr* 24) 8)))
         (lo (zx-read8 sp))
         (hi (zx-read8 (wrap 16 (+ sp 1))))
         (pc (logior lo (ash hi 8))))
    (declare (type u16 sp pc) (type u8 lo hi))
    (setf (z80-sp cpu) (wrap 16 (+ sp 2))
          (z80-pc cpu) pc))
  nil)

(defun zx-rom-load (arg)
  "load optional 16 KiB ZX Spectrum 48K System ROM from command-line argument ARG"
  (declare (type u32 arg))
  (arg-file-load (size arg +rom+ 1 #x4000) "run" "ZX Spectrum ROM"
    (setq *rom-size* size)
    0))

(defun zx-load (arg)
  "load a 48K .sna snapshot (49,179 bytes) or 16 KiB ROM image from ARG -> 0 or error"
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x10000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #x10000) "run" "ZX Spectrum image (.sna or .rom)"
      (cond
        ((= size +sna-size+)
         (zx-load-sna-bytes buf size))
        ((<= size #x4000)
         (dotimes (i #x4000) (mem-write 8 (+ +rom+ i) #xFF))
         (dotimes (i size) (mem-write 8 (+ +rom+ i) (mem-read 8 (+ buf i))))
         (setq *rom-size* size *sna-loaded* 0 *bin-entry* 0 *img-size* size)
         0)
        (t
         ;; Flat Z80 binary loaded at 8000h
         (dotimes (i (min size #x8000))
           (mem-write 8 (+ +ram+ #x8000 i) (mem-read 8 (+ buf i))))
         (setq *sna-loaded* 0 *bin-entry* #x8000 *img-size* size)
         0)))))
