;;;; low.lisp - Toaplan 1 68000 + Z80 + YM2151 OPM evaluated & lowered to C99.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.toaplan1)

(declaim (type (simple-array u16 (56)) *tp1-68k*)
         (type (simple-array u8 (48)) *tp1-z80*))

(defparameter *tp1-68k*
  (make-array 56 :element-type 'u16 :initial-contents
    '(;; 0100h: Palette BG 1=Red (0C0002h), Sprite 512+2=Green (0C0404h)
      #x33FC #x7C00 #x000C #x0002
      #x33FC #x03E0 #x000C #x0404
      ;; BG0 (0,0) = tile 1, pal 0 (100000h)
      #x33FC #x0000 #x0010 #x0000
      #x33FC #x0001 #x0010 #x0002
      ;; Sprite 0 = code 1, pal 0, x=32, y=16 (140000h)
      #x33FC #x0001 #x0014 #x0000
      #x33FC #x0000 #x0014 #x0002
      #x33FC #x0020 #x0014 #x0004
      #x33FC #x0010 #x0014 #x0006
      ;; Sound command 5Ah -> shared RAM 1C0000h
      #x13FC #x005A #x001C #x0000
      ;; Sentinel 7A01h -> 080000h, IRQ counter 0 -> 080002h
      #x33FC #x7A01 #x0008 #x0000
      #x33FC #x0000 #x0008 #x0002
      ;; Unmask IRQ & STOP loop
      #x46FC #x2000 #x4E72 #x2000 #x60FA
      0 0 0 0 0 0 0)))

(defparameter *tp1-z80*
  (make-array 48 :element-type 'u8 :initial-contents
    '(;; Program YM2151 Ch0 at C000h/C001h (alg 7, L+R, KC=4Ah, TL=0, AR=31, Key-On)
      #x21 #x00 #xC0
      #x36 #x20 #x23 #x36 #xC7 #x2B
      #x36 #x28 #x23 #x36 #x4A #x2B
      #x36 #x60 #x23 #x36 #x00 #x2B
      #x36 #x80 #x23 #x36 #x1F #x2B
      #x36 #x08 #x23 #x36 #x78
      ;; Echo shared RAM [8000h] -> [8001h] & HALT loop
      #x3A #x00 #x80 #x32 #x01 #x80
      #x76 #x18 #xFD
      0 0 0 0 0 0 0)))

(define-entry main "main" ()
  (setq *audio-on* 0)
  (let ((buf (stage-alloc #x1000)))
    (declare (type u32 buf))
    (dotimes (i #x1000) (mem-write 8 (+ buf i) 0))
    ;; TP1! bundle: 20 B header + 512 B 68K + 48 B Z80 + 64 B Tile GFX + 256 B Sprite GFX
    (mem-write 8 (+ buf 0) #x54) (mem-write 8 (+ buf 1) #x50)
    (mem-write 8 (+ buf 2) #x31) (mem-write 8 (+ buf 3) #x21)
    (mem-write 8 (+ buf 4) #x00) (mem-write 8 (+ buf 5) #x02) ; 512 B 68K
    (mem-write 8 (+ buf 8) 48)                                ; 48 B Z80
    (mem-write 8 (+ buf 12) 64)                               ; 64 B Tile GFX
    (mem-write 8 (+ buf 16) #x00) (mem-write 8 (+ buf 17) #x01) ; 256 B Sprite GFX
    ;; 68K vectors: SSP=0008F000, PC=00000100, Level 4 (070h)=00000180
    (let ((p (+ buf 20)))
      (declare (type u32 p))
      (mem-write 8 (+ p 1) #x08) (mem-write 8 (+ p 2) #xF0)
      (mem-write 8 (+ p 6) #x01) (mem-write 8 (+ p 7) #x00)
      (mem-write 8 (+ p #x72) #x01) (mem-write 8 (+ p #x73) #x80)
      (dotimes (i 56)
        (let ((w (aref *tp1-68k* i)))
          (mem-write 8 (+ p #x100 (* i 2)) (ash w -8))
          (mem-write 8 (+ p #x100 (* i 2) 1) (logand w #xFF))))
      ;; Level 4 ISR at 0180h: ADDQ.W #1, ($080002).L; RTE
      (mem-write 8 (+ p #x180) #x52) (mem-write 8 (+ p #x181) #x79)
      (mem-write 8 (+ p #x182) #x00) (mem-write 8 (+ p #x183) #x08)
      (mem-write 8 (+ p #x184) #x00) (mem-write 8 (+ p #x185) #x02)
      (mem-write 8 (+ p #x186) #x4E) (mem-write 8 (+ p #x187) #x73))
    (dotimes (i 48) (mem-write 8 (+ buf 20 512 i) (aref *tp1-z80* i)))
    (dotimes (i 32) (mem-write 8 (+ buf 20 512 48 32 i) #x11))
    (dotimes (i 128) (mem-write 8 (+ buf 20 512 48 64 128 i) #x22))
    (let ((rc (rom-load-bytes buf (+ 20 512 48 64 256))))
      (declare (type s32 rc))
      (say 0 "rom rc " (udec rc))))
  (tp1-power-on)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *tp1-stop* 0)
    (tp1-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (tp1-peek16 #x080000) 4)
       ", irqs " (udec (tp1-peek16 #x080002))
       ", z80 " (udec (if (> *z80-insns* 0) 1 0))
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels tile " (hex (tp1-pixel 2 2) 6)
       " spr " (hex (tp1-pixel 36 20) 6)
       " bg " (hex (tp1-pixel 200 100) 6)))
