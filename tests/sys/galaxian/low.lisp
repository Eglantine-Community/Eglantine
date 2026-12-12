;;;; low.lisp - Galaxian-class Z80 + starfield + tilemap + sprites + AY-3-8910 evaluated & lowered to C99.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.galaxian)

(declaim (type (simple-array u8 (112)) *gx-zrom*))
(defparameter *gx-zrom*
  (make-array 112 :element-type 'u8 :initial-contents
    '(;; 0000h: LD SP,#47F0h
      #x31 #xF0 #x47
      ;; Tile #1 at VRAM 5002h (col 2, row 0 -> screen x=0..7, y=0..7)
      #x21 #x02 #x50 #x36 #x01
      ;; Sprite 0 at 5840h: y=32, code=1, pal=0, x=48
      #x21 #x40 #x58 #x36 #x20 #x23 #x36 #x01 #x23 #x36 #x00 #x23 #x36 #x30
      ;; Enable scrolling starfield (7004h=1)
      #x3E #x01 #x32 #x04 #x70
      ;; Program AY-3-8910 Ch A tone (reg0=10h, reg7=3Eh, reg8=0Fh)
      #x21 #x00 #x80 #x36 #x00 #x23 #x36 #x10 #x2B #x36 #x07 #x23 #x36 #x3E #x2B #x36 #x08 #x23 #x36 #x0F
      ;; Sentinel 47h -> 4000h, NMI counter 0 -> 4001h, enable NMI (7001h=1)
      #x3E #x47 #x32 #x00 #x40 #xAF #x32 #x01 #x40
      #x3E #x01 #x32 #x01 #x70
      ;; Idle loop: HALT; JR -3
      #x76 #x18 #xFD
      ;; Padding 0040h..0065h (38 bytes)
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0
      ;; 0066h: NMI handler: LD HL,#4001h; INC (HL); RETN
      #x21 #x01 #x40 #x34 #xED #x45
      0 0 0 0)))

(define-entry main "main" ()
  (setq *audio-on* 0)
  (let ((buf (stage-alloc #x800)))
    (declare (type u32 buf))
    (dotimes (i #x800) (mem-write 8 (+ buf i) 0))
    ;; GALX bundle: 20 B header + 112 B Z80 + 32 B Tile CHR + 128 B Sprite CHR
    (mem-write 8 (+ buf 0) #x47) (mem-write 8 (+ buf 1) #x41)
    (mem-write 8 (+ buf 2) #x4C) (mem-write 8 (+ buf 3) #x58)
    (mem-write 8 (+ buf 4) 112)
    (mem-write 8 (+ buf 8) 32)
    (mem-write 8 (+ buf 12) 128)
    (dotimes (i 112) (mem-write 8 (+ buf 20 i) (aref *gx-zrom* i)))
    ;; Tile #1 solid color 1 (red)
    (dotimes (y 8) (mem-write 8 (+ buf 20 112 16 y) #xFF))
    ;; Sprite #1 solid color 2 (green)
    (dotimes (i 32) (mem-write 8 (+ buf 20 112 32 64 32 i) #xFF))
    (let ((rc (rom-load-bytes buf (+ 20 112 32 128))))
      (declare (type s32 rc))
      (say 0 "rom rc " (udec rc))))
  (gx-power-on 1)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *gx-stop* 0)
    (gx-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mem-read 8 +wram+) 2)
       ", nmis " (udec (mem-read 8 (+ +wram+ 1)))
       ", stars " (udec *star-scroll*)
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels tile " (hex (gx-pixel 2 2) 6)
       " spr " (hex (gx-pixel 52 36) 6)))
