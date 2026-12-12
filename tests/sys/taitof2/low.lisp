;;;; low.lisp - Taito F2 68000 + Z80 + YM2610 OPNB evaluated & lowered to C99.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.taitof2)

(declaim (type (simple-array u16 (56)) *tf2-68k*)
         (type (simple-array u8 (32)) *tf2-z80*))

(defparameter *tf2-68k*
  (make-array 56 :element-type 'u16 :initial-contents
    '(;; 0100h: Palette 1=Red, 2=Green, 3=Blue
      #x33FC #x7C00 #x0020 #x0002
      #x33FC #x03E0 #x0020 #x0004
      #x33FC #x001F #x0020 #x0006
      ;; BG0 (0,0) = tile 1, pal 0
      #x33FC #x0000 #x0030 #x0000
      #x33FC #x0001 #x0030 #x0002
      ;; OBJ 0 = code 1, pal 0, x=32, y=16
      #x33FC #x0001 #x0040 #x0000
      #x33FC #x0000 #x0040 #x0002
      #x33FC #x0020 #x0040 #x0004
      #x33FC #x0010 #x0040 #x0006
      ;; Sound command 5Ah -> TC0140SYT (500001h)
      #x13FC #x005A #x0050 #x0001
      ;; Sentinel F200h -> 100000h, IRQ counter 0 -> 100002h
      #x33FC #xF200 #x0010 #x0000
      #x33FC #x0000 #x0010 #x0002
      ;; Unmask IRQ & STOP loop
      #x46FC #x2000 #x4E72 #x2000 #x60FA
      0 0 0)))

(defparameter *tf2-z80*
  (make-array 32 :element-type 'u8 :initial-contents
    '(;; Program YM2610 SSG Ch A tone (regs 0=10h, 7=3Eh, 8=0Fh) & echo cmd
      #x21 #x00 #xE0 #x36 #x00 #x23 #x36 #x10
      #x2B #x36 #x07 #x23 #x36 #x3E
      #x2B #x36 #x08 #x23 #x36 #x0F
      #x3A #x00 #xE2 #x32 #x01 #xE2
      #x76 #x18 #xFD 0 0 0)))

(define-entry main "main" ()
  (setq *audio-on* 0)
  (let ((buf (stage-alloc #x1000)))
    (declare (type u32 buf))
    (dotimes (i #x1000) (mem-write 8 (+ buf i) 0))
    ;; TF2! bundle: 28 B header + 512 B 68K ROM + 32 B Z80 ROM + 64 B Tile GFX + 256 B Sprite GFX
    (mem-write 8 (+ buf 0) #x54) (mem-write 8 (+ buf 1) #x46)
    (mem-write 8 (+ buf 2) #x32) (mem-write 8 (+ buf 3) #x21)
    (mem-write 8 (+ buf 4) #x00) (mem-write 8 (+ buf 5) #x02) ; 512 B 68K
    (mem-write 8 (+ buf 8) 32)                                ; 32 B Z80
    (mem-write 8 (+ buf 12) 64)                               ; 64 B Tile GFX
    (mem-write 8 (+ buf 16) #x00) (mem-write 8 (+ buf 17) #x01) ; 256 B Sprite GFX
    ;; 68K vectors: SSP=0010F000, PC=00000100, Level 4 (070h)=00000180
    (let ((p (+ buf 28)))
      (declare (type u32 p))
      (mem-write 8 (+ p 1) #x10) (mem-write 8 (+ p 2) #xF0)
      (mem-write 8 (+ p 6) #x01) (mem-write 8 (+ p 7) #x00)
      (mem-write 8 (+ p #x72) #x01) (mem-write 8 (+ p #x73) #x80)
      (dotimes (i 56)
        (let ((w (aref *tf2-68k* i)))
          (mem-write 8 (+ p #x100 (* i 2)) (ash w -8))
          (mem-write 8 (+ p #x100 (* i 2) 1) (logand w #xFF))))
      ;; Level 4 ISR at 0180h: ADDQ.W #1, ($100002).L; RTE
      (mem-write 8 (+ p #x180) #x52) (mem-write 8 (+ p #x181) #x79)
      (mem-write 8 (+ p #x182) #x00) (mem-write 8 (+ p #x183) #x10)
      (mem-write 8 (+ p #x184) #x00) (mem-write 8 (+ p #x185) #x02)
      (mem-write 8 (+ p #x186) #x4E) (mem-write 8 (+ p #x187) #x73))
    ;; Z80 ROM at 28 + 512
    (dotimes (i 32) (mem-write 8 (+ buf 28 512 i) (aref *tf2-z80* i)))
    ;; Tile #1 (offset 32): color 1 (11h)
    (dotimes (i 32) (mem-write 8 (+ buf 28 512 32 32 i) #x11))
    ;; Sprite #1 (offset 128): color 2 (22h)
    (dotimes (i 128) (mem-write 8 (+ buf 28 512 32 64 128 i) #x22))
    (let ((rc (rom-load-bytes buf (+ 28 512 32 64 256))))
      (declare (type s32 rc))
      (say 0 "rom rc " (udec rc))))
  (tf2-power-on)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *tf2-stop* 0)
    (tf2-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (tf2-peek16 #x100000) 4)
       ", irqs " (udec (tf2-peek16 #x100002))
       ", z80 " (udec (if (> *z80-insns* 0) 1 0))
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels tile " (hex (tf2-pixel 2 2) 6)
       " spr " (hex (tf2-pixel 36 20) 6)
       " bg " (hex (tf2-pixel 200 100) 6)))
