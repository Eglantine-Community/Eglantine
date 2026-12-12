;;;; low.lisp - SG-1000 evaluated and lowered to C: Z80 cartridge with TMS9918A + SN76489 + VBlank IRQ.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.sg1000)

(declaim (type (simple-array u8 (256)) *sg-rom*))
(defparameter *sg-rom*
  (make-array 256 :element-type 'u8 :initial-contents
    '(;; 0000h (0..8): DI; IM 1; LD SP, C3F0h; JP 0048h
      #xF3 #xED #x56 #x31 #xF0 #xC3 #xC3 #x48 #x00
      ;; 0009h..0037h (47 bytes padding)
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      ;; 0038h..0041h (10 bytes): IM 1 VBlank IRQ handler
      ;; PUSH AF; IN A,(BFh); LD HL,C001h; INC (HL); POP AF; EI; RET
      #xF5 #xDB #xBF #x21 #x01 #xC0 #x34 #xF1 #xFB #xC9
      ;; 0042h..0047h (6 bytes padding)
      0 0 0 0 0 0
      ;; 0048h (72..135): TMS9918A R0..R7 via OUT (BFh)
      #x3E #x00 #xD3 #xBF #x3E #x80 #xD3 #xBF ; R0 = 00h
      #x3E #xE0 #xD3 #xBF #x3E #x81 #xD3 #xBF ; R1 = E0h (disp on + IE)
      #x3E #x06 #xD3 #xBF #x3E #x82 #xD3 #xBF ; R2 = 06h (NT 1800h)
      #x3E #x80 #xD3 #xBF #x3E #x83 #xD3 #xBF ; R3 = 80h (CT 2000h)
      #x3E #x00 #xD3 #xBF #x3E #x84 #xD3 #xBF ; R4 = 00h (PT 0000h)
      #x3E #x36 #xD3 #xBF #x3E #x85 #xD3 #xBF ; R5 = 36h (SAT 1B00h)
      #x3E #x07 #xD3 #xBF #x3E #x86 #xD3 #xBF ; R6 = 07h (SPG 3800h)
      #x3E #x04 #xD3 #xBF #x3E #x87 #xD3 #xBF ; R7 = 04h (dark blue backdrop)
      ;; 0088h (136..151): Tile 1 pattern at 0008h: 8 bytes FFh
      #x3E #x08 #xD3 #xBF #x3E #x40 #xD3 #xBF
      #x06 #x08 #x3E #xFF #xD3 #xBE #x10 #xFC
      ;; 0098h (152..163): Color table at 2000h: F1h (white on black)
      #x3E #x00 #xD3 #xBF #x3E #x60 #xD3 #xBF #x3E #xF1 #xD3 #xBE
      ;; 00A4h (164..175): Name table at 1800h: tile 1 at (0,0)
      #x3E #x00 #xD3 #xBF #x3E #x58 #xD3 #xBF #x3E #x01 #xD3 #xBE
      ;; 00B0h (176..191): Sprite pattern 0 at 3800h: 8 bytes FFh
      #x3E #x00 #xD3 #xBF #x3E #x78 #xD3 #xBF
      #x06 #x08 #x3E #xFF #xD3 #xBE #x10 #xFC
      ;; 00C0h (192..219): SAT at 1B00h: Sprite 0 at y=15, x=32, pat=0, col=8 (med red); end D0h
      #x3E #x00 #xD3 #xBF #x3E #x5B #xD3 #xBF
      #x3E #x0F #xD3 #xBE #x3E #x20 #xD3 #xBE #x3E #x00 #xD3 #xBE #x3E #x08 #xD3 #xBE #x3E #xD0 #xD3 #xBE
      ;; 00DCh (220..231): SN76489 Ch0 tone (period 26, max vol) via OUT (7Fh)
      #x3E #x8A #xD3 #x7F #x3E #x01 #xD3 #x7F #x3E #x90 #xD3 #x7F
      ;; 00E8h (232..246): Sentinel C000h = 5Ah, IRQ counter C001h = 0, ack VDP, EI, HALT loop
      #x3E #x5A #x32 #x00 #xC0 #xAF #x32 #x01 #xC0
      #xDB #xBF #xFB #x76 #x18 #xFD
      ;; 00F7h..00FFh (9 bytes padding to 256)
      0 0 0 0 0 0 0 0 0)))

(define-entry main "main" ()
  (setq *audio-on* 0)
  (let ((buf (stage-alloc 256)))
    (dotimes (i 256) (mem-write 8 (+ buf i) (aref *sg-rom* i)))
    (let ((rc (cart-load-bytes buf 256)))
      (declare (type s32 rc))
      (say 0 "cart rc " (udec rc))))
  (sg1000-power-on 1)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *sg-stop* 0)
    (sg1000-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mem-read 8 (+ +ram+ #x0000)) 2)
       ", irqs " (udec (mem-read 8 (+ +ram+ #x0001)))
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels tile " (hex (screen-pixel 0 0) 6)
       " spr " (hex (screen-pixel 32 16) 6)
       " bg " (hex (screen-pixel 100 100) 6)))
