;;;; low.lisp - CPS-1 evaluated and lowered to C: dual-CPU 68000 + Z80 + CPS-A/B + YM2151 + MSM6295.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cps1)

;; Build synthetic CPS1 bundle in guest staging memory:
;; - 68000 P-ROM (320 bytes): configures CPS-A/B Scroll1 + OBJ + palette, sends sound cmd 01h,
;;   writes sentinel 00C1h to FF0000h, handles Level 2 VBlank IRQ incrementing FF0002h.
;; - Z80 S-ROM (96 bytes): polls F008h, starts YM2151 Ch0 A4 FM note + OKI MSM6295 Phrase 1,
;;   writes ack 55h to Z80 RAM D000h.
;; - GFX ROM (256 bytes): transparent Tile 0, solid colour-1 8x8 Tile 1 and 16x16 Tile 1.
;; - ADPCM ROM (64 bytes): Phrase 1 header + ramp nibbles.

(defun stage-be32 (addr v)
  (declare (type u32 addr v))
  (mem-write 8 addr (logand (ash v -24) #xFF))
  (mem-write 8 (+ addr 1) (logand (ash v -16) #xFF))
  (mem-write 8 (+ addr 2) (logand (ash v -8) #xFF))
  (mem-write 8 (+ addr 3) (logand v #xFF))
  nil)

(defun stage-be16 (addr v)
  (declare (type u32 addr) (type u16 v))
  (mem-write 8 addr (logand (ash v -8) #xFF))
  (mem-write 8 (+ addr 1) (logand v #xFF))
  nil)

(declaim (type (simple-array u8 (146)) *cps-m68k-code*)
         (type (simple-array u8 (72)) *cps-z80-code*))

(defparameter *cps-m68k-code*
  (make-array 146 :element-type 'u8 :initial-contents
    '(;; 0080h: MOVE.W #imm, (abs32).L sequence (16 x 8 = 128 bytes)
      #x33 #xFC #x00 #x00 #x00 #x80 #x01 #x00 ; OBJ base = 00000h
      #x33 #xFC #x00 #x40 #x00 #x80 #x01 #x02 ; Scroll1 base = 04000h
      #x33 #xFC #x00 #x80 #x00 #x80 #x01 #x0A ; Palette base = 08000h
      #x33 #xFC #x00 #x06 #x00 #x80 #x01 #x66 ; CPS-B layer enable: OBJ + Scroll1
      #x33 #xFC #xF0 #x08 #x00 #x90 #x80 #x00 ; Pal 0 col 0 (bg) = F008h (blue)
      #x33 #xFC #xFF #x00 #x00 #x90 #x80 #x02 ; Pal 0 col 1 (OBJ) = FF00h (red)
      #x33 #xFC #xF0 #xF0 #x00 #x90 #x84 #x02 ; Pal 32 col 1 (Scroll1) = F0F0h (green)
      #x33 #xFC #x00 #x01 #x00 #x90 #x40 #x00 ; Scroll1 (0,0) code = 1
      #x33 #xFC #x00 #x00 #x00 #x90 #x40 #x02 ; Scroll1 (0,0) attr = 0
      #x33 #xFC #x00 #x20 #x00 #x90 #x00 #x00 ; OBJ 0 x = 32
      #x33 #xFC #x00 #x10 #x00 #x90 #x00 #x02 ; OBJ 0 y = 16
      #x33 #xFC #x00 #x01 #x00 #x90 #x00 #x04 ; OBJ 0 code = 1
      #x33 #xFC #x00 #x00 #x00 #x90 #x00 #x06 ; OBJ 0 attr = 0
      #x33 #xFC #xFF #x00 #x00 #x90 #x00 #x0E ; OBJ 1 attr = FF00h (end)
      #x33 #xFC #x00 #x01 #x00 #x80 #x01 #x80 ; Sound cmd = 01h -> Z80
      #x33 #xFC #x00 #xC1 #x00 #xFF #x00 #x00 ; Sentinel FF0000h = 00C1h
      ;; 0100h (128..139): CLR.W ($FF0002).L; STOP #$2000; BRA.S -6
      #x42 #x79 #x00 #xFF #x00 #x02
      #x4E #x72 #x20 #x00
      #x60 #xFA
      ;; 010Ch (140..145): unused padding (6 bytes -> IRQ at 0120h placed separately)
      0 0 0 0 0 0)))

(defparameter *cps-z80-code*
  (make-array 72 :element-type 'u8 :initial-contents
    '(;; 0000h: LD SP, D7F0h
      #x31 #xF0 #xD7
      ;; 0003h: Poll F008h until non-zero (LD A,(F008h); OR A; JR Z,-6)
      #x3A #x08 #xF0 #xB7 #x28 #xFA
      ;; 0009h: LD HL, F000h; write 7 YM2151 regs (Ch0 A4 FM note)
      #x21 #x00 #xF0
      #x36 #x20 #x2C #x36 #xC7 #x2D ; 20h = C7h (L+R, CON=7)
      #x36 #x28 #x2C #x36 #x4A #x2D ; 28h = 4Ah (Oct 4, A)
      #x36 #x40 #x2C #x36 #x01 #x2D ; 40h = 01h (MUL=1)
      #x36 #x60 #x2C #x36 #x00 #x2D ; 60h = 00h (TL=0)
      #x36 #x80 #x2C #x36 #x1F #x2D ; 80h = 1Fh (AR=31)
      #x36 #xE0 #x2C #x36 #x0F #x2D ; E0h = 0Fh (D1L=0, RR=15)
      #x36 #x08 #x2C #x36 #x08 #x2D ; 08h = 08h (Key-On Ch0 M1)
      ;; Trigger OKI MSM6295 Phrase 1 on Ch0 at 0 dB via F002h
      #x3E #x81 #x32 #x02 #xF0 #x3E #x10 #x32 #x02 #xF0
      ;; Write Z80 ack 55h to D000h, then HALT loop
      #x3E #x55 #x32 #x00 #xD0 #x76 #x18 #xFD)))

(define-entry main "main" ()
  (setq *audio-on* 0)
  ;; Bundle layout: 20-byte header + 320 P-ROM + 96 S-ROM + 256 GFX + 64 ADPCM = 756 bytes
  (let ((buf (stage-alloc 756)))
    (dotimes (i 756) (mem-write 8 (+ buf i) 0))
    ;; Header "CPS1" + lengths
    (mem-write 8 (+ buf 0) #x43) (mem-write 8 (+ buf 1) #x50)
    (mem-write 8 (+ buf 2) #x53) (mem-write 8 (+ buf 3) #x31)
    (stage-be32 (+ buf 4) 320)
    (stage-be32 (+ buf 8) 96)
    (stage-be32 (+ buf 12) 256)
    (stage-be32 (+ buf 16) 64)
    ;; P-ROM at +20: SSP=00FFF000h, PC=00000080h, L2 IRQ (68h)=00000120h
    (stage-be32 (+ buf 20 #x00) #x00FFF000)
    (stage-be32 (+ buf 20 #x04) #x00000080)
    (stage-be32 (+ buf 20 #x68) #x00000120)
    (dotimes (i 146) (mem-write 8 (+ buf 20 #x80 i) (aref *cps-m68k-code* i)))
    ;; L2 VBlank IRQ at 0120h: ADDQ.W #1, ($FF0002).L; RTE
    (stage-be16 (+ buf 20 #x120) #x5279)
    (stage-be32 (+ buf 20 #x122) #x00FF0002)
    (stage-be16 (+ buf 20 #x126) #x4E73)
    ;; S-ROM at +340
    (dotimes (i 72) (mem-write 8 (+ buf 340 i) (aref *cps-z80-code* i)))
    ;; GFX ROM at +436: Tile 0 = FFh (transparent), 8x8 Tile 1 (+32..+63) = 11h, 16x16 Tile 1 (+128..+255) = 11h
    (dotimes (i 256) (mem-write 8 (+ buf 436 i) #xFF))
    (dotimes (i 32) (mem-write 8 (+ buf 436 32 i) #x11))
    (dotimes (i 128) (mem-write 8 (+ buf 436 128 i) #x11))
    ;; ADPCM ROM at +692: Phrase 1 header (offset 8) start=10h, end=3Fh + ramp nibbles
    (mem-write 8 (+ buf 692 10) #x10)
    (mem-write 8 (+ buf 692 13) #x3F)
    (dotimes (i 24) (mem-write 8 (+ buf 692 16 i) #x77))
    (dotimes (i 24) (mem-write 8 (+ buf 692 40 i) #xFF))
    (let ((rc (cps-load-bytes buf 756)))
      (declare (type s32 rc))
      (say 0 "bundle rc " (udec rc))))
  (cps1-power-on)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *cps-stop* 0)
    (cps1-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (cps-read16 #xFF0000) 4)
       ", irqs " (udec (cps-read16 #xFF0002))
       ", z80-ack " (hex (mem-read 8 (+ +zram+ 0)) 2)
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels s1 " (hex (screen-pixel 0 0) 6)
       " obj " (hex (screen-pixel 32 16) 6)
       " bg " (hex (screen-pixel 200 100) 6)))
