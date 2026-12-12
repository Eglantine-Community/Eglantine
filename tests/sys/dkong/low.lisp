;;;; low.lisp - TKG4 Z80 + Intel 8035 MCS-48 evaluated & lowered to C99.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.dkong)

(declaim (type (simple-array u8 (112)) *dk-zrom*)
         (type (simple-array u8 (16)) *dk-srom*))

(defparameter *dk-zrom*
  (make-array 112 :element-type 'u8 :initial-contents
    '(;; 0000h: LD SP,#6FF0h
      #x31 #xF0 #x6F
      ;; Write tile #1 into VRAM 7402h..7409h (top bar)
      #x21 #x02 #x74 #x06 #x08 #x3E #x01
      ;; loop (000Ah): LD (HL),A; INC HL; DJNZ -4 (FCh)
      #x77 #x23 #x10 #xFC
      ;; Place sprite #1 at (x=40, y=32), palette 4 in OAM 7000h..7003h
      #x21 #x00 #x70 #x36 #x20 #x23 #x36 #x01 #x23 #x36 #x04 #x23 #x36 #x28
      ;; Write sound latch #D0h to 7C00h (feeds 8035 BUS & /INT)
      #x3E #xD0 #x32 #x00 #x7C
      ;; Sentinel #4Bh -> 6000h, NMI counter 0 -> 6001h, enable NMI (7D84h=1)
      #x3E #x4B #x32 #x00 #x60 #xAF #x32 #x01 #x60
      #x3E #x01 #x32 #x84 #x7D
      ;; Idle loop: HALT; JR -3 (FDh)
      #x76 #x18 #xFD
      ;; Padding up to 0066h (52 bytes)
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0
      ;; 0066h: NMI handler: LD HL,#6001h; INC (HL); RETN (ED 45)
      #x21 #x01 #x60 #x34 #xED #x45
      0 0 0 0)))

(defparameter *dk-srom*
  (make-array 16 :element-type 'u8 :initial-contents
    '(;; 8035 MCU at 000h: INS A,BUS (08); OUTL P1,A (39); CPL A (37); OUTL P1,A (39); JMP 000h (04 00)
      #x08 #x39 #x37 #x39 #x04 #x00
      0 0 0 0 0 0 0 0 0 0)))

(define-entry main "main" ()
  (setq *audio-on* 0)
  (let ((buf (stage-alloc #x1000)))
    (declare (type u32 buf))
    (dotimes (i #x1000) (mem-write 8 (+ buf i) 0))
    ;; Build DKG4 bundle: 24 B header + 112 B Z80 + 16 B 8035 + 32 B Tile CHR + 128 B Sprite CHR
    (mem-write 8 (+ buf 0) #x44) (mem-write 8 (+ buf 1) #x4B)
    (mem-write 8 (+ buf 2) #x47) (mem-write 8 (+ buf 3) #x34)
    (mem-write 8 (+ buf 4) 112)
    (mem-write 8 (+ buf 8) 16)
    (mem-write 8 (+ buf 12) 32)
    (mem-write 8 (+ buf 16) 128)
    (dotimes (i 112) (mem-write 8 (+ buf 24 i) (aref *dk-zrom* i)))
    (dotimes (i 16)  (mem-write 8 (+ buf 24 112 i) (aref *dk-srom* i)))
    ;; Tile #1 (offset 16): solid color 1 (plane0=FF, plane1=00)
    (dotimes (y 8) (mem-write 8 (+ buf 24 112 16 16 y) #xFF))
    ;; Sprite #1 (offset 64): solid color 3 (plane0=FF, plane1=FF)
    (dotimes (i 64) (mem-write 8 (+ buf 24 112 16 32 64 i) #xFF))
    (let ((rc (rom-load-bytes buf (+ 24 112 16 32 128))))
      (declare (type s32 rc))
      (say 0 "rom rc " (udec rc))))
  (dk-power-on 1)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *dk-stop* 0)
    (dk-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mem-read 8 +wram+) 2)
       ", nmis " (udec (mem-read 8 (+ +wram+ 1)))
       ", mcu " (udec (if (> *mcu-insns* 0) 1 0))
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels tile " (hex (dk-pixel 0 0) 6)
       " spr " (hex (dk-pixel 44 36) 6)
       " bg " (hex (dk-pixel 180 200) 6)))
