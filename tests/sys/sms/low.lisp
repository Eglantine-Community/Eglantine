;;;; low.lisp - Sega Master System evaluated & lowered to C99: Z80 + Mode 4 VDP + SN76489 + IRQ.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.sms)

(declaim (type (simple-array u8 (256)) *sms-rom*))
(defparameter *sms-rom*
  (make-array 256 :element-type 'u8 :initial-contents
    '(;; 0000h (0..8): DI; IM 1; LD SP, DFF0h; JP 0048h
      #xF3 #xED #x56 #x31 #xF0 #xDF #xC3 #x48 #x00
      ;; 0009h..0037h (47 bytes padding)
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      ;; 0038h..0041h (10 bytes): IM 1 VBlank IRQ handler
      ;; PUSH AF; IN A,(BFh); LD HL,C001h; INC (HL); POP AF; EI; RET
      #xF5 #xDB #xBF #x21 #x01 #xC0 #x34 #xF1 #xFB #xC9
      ;; 0042h..0047h (6 bytes padding)
      0 0 0 0 0 0
      ;; 0048h (72..103): VDP registers R0=04h (Mode4), R1=60h (Disp+VBlank IE), R2=0Eh (NT 3800h), R5=7Eh (SAT 3F00h)
      #x3E #x04 #xD3 #xBF #x3E #x80 #xD3 #xBF
      #x3E #x60 #xD3 #xBF #x3E #x81 #xD3 #xBF
      #x3E #x0E #xD3 #xBF #x3E #x82 #xD3 #xBF
      #x3E #x7E #xD3 #xBF #x3E #x85 #xD3 #xBF
      ;; 0068h (104..129): CRAM[0]=30h (blue), CRAM[1]=0Fh (yellow), CRAM[17]=03h (red)
      #x3E #x00 #xD3 #xBF #x3E #xC0 #xD3 #xBF
      #x3E #x30 #xD3 #xBE #x3E #x0F #xD3 #xBE
      #x3E #x11 #xD3 #xBF #x3E #xC0 #xD3 #xBF
      #x3E #x03 #xD3 #xBE
      ;; 0082h (130..153): Tile 1 at VRAM 0020h (8 rows: FF 00 00 00)
      #x3E #x20 #xD3 #xBF #x3E #x40 #xD3 #xBF
      #x06 #x08
      #x3E #xFF #xD3 #xBE #xAF #xD3 #xBE #xD3 #xBE #xD3 #xBE
      #x10 #xF5
      ;; 009Ah (154..169): Name table 3800h: tile 1 at (0,0)
      #x3E #x00 #xD3 #xBF #x3E #x78 #xD3 #xBF
      #x3E #x01 #xD3 #xBE #xAF #xD3 #xBE
      ;; 00AAh (170..199): SAT 3F00h: Sprite 0 y=15 (row 16), terminator D0h; 3F80h: x=32, tile=1
      #x3E #x00 #xD3 #xBF #x3E #x7F #xD3 #xBF
      #x3E #x0F #xD3 #xBE #x3E #xD0 #xD3 #xBE
      #x3E #x80 #xD3 #xBF #x3E #x7F #xD3 #xBF
      #x3E #x20 #xD3 #xBE #x3E #x01 #xD3 #xBE
      ;; 00C8h (200..211): SN76489 Ch0 tone (period 26, max vol) via OUT (7Fh)
      #x3E #x8A #xD3 #x7F #x3E #x01 #xD3 #x7F #x3E #x90 #xD3 #x7F
      ;; 00D4h (212..226): Sentinel C000h = 5Ah, IRQ counter C001h = 0, ack VDP, EI, HALT loop
      #x3E #x5A #x32 #x00 #xC0 #xAF #x32 #x01 #xC0
      #xDB #xBF #xFB #x76 #x18 #xFD
      ;; 00E3h..00FFh (29 bytes padding to 256)
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0)))

(define-entry main "main" ()
  (setq *audio-on* 0)
  (dotimes (i 256) (mem-write 8 (+ +cart+ i) (aref *sms-rom* i)))
  (setq *cart-size* 256)
  (sms-power-on 1)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *sms-stop* 0)
    (sms-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mem-read 8 (+ +ram+ #x0000)) 2)
       ", irqs " (udec (mem-read 8 (+ +ram+ #x0001)))
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels tile " (hex (screen-pixel 0 0) 6)
       " spr " (hex (screen-pixel 32 16) 6)
       " bg " (hex (screen-pixel 100 100) 6)))
