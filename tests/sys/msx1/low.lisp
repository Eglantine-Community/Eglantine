;;;; low.lisp - MSX1 evaluated and lowered to C: boots an AB-header Z80 cartridge with TMS9918A + AY-3-8910 + VBlank IRQ.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.msx1)

;; Synthetic 227-byte MSX1 AB-header cartridge (mapped at 4000h, INIT = 4010h):
;; - Configures TMS9918A Graphics I (R1=E0h disp+IE, R2=06h NT 1800h, R3=80h CT 2000h,
;;   R4=00h PT 0000h, R5=36h SAT 1B00h, R6=07h SPG 3800h, R7=04h dark blue backdrop)
;; - Writes solid Tile 1 (white on black) at (0,0) and solid red Sprite 0 at (32,16)
;; - Plays AY-3-8910 Channel A tone (period 40, vol 15)
;; - Installs IM 1 VBlank IRQ handler at FD9Fh that acknowledges port 99h & increments C001h
;; - Writes sentinel 42h to C000h, EI, loops on HALT
(declaim (type (simple-array u8 (227)) *msx1-rom*))
(defparameter *msx1-rom*
  (make-array 227 :element-type 'u8 :initial-contents
    '(;; 4000h (0..15): MSX AB header (INIT = 4010h)
      #x41 #x42 #x10 #x40 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
      ;; 4010h (16..18): DI; IM 1
      #xF3 #xED #x56
      ;; 4013h (19..82): TMS9918A R0..R7 via OUT (99h)
      #x3E #x00 #xD3 #x99 #x3E #x80 #xD3 #x99 ; R0 = 00h
      #x3E #xE0 #xD3 #x99 #x3E #x81 #xD3 #x99 ; R1 = E0h (disp on + IE)
      #x3E #x06 #xD3 #x99 #x3E #x82 #xD3 #x99 ; R2 = 06h (NT 1800h)
      #x3E #x80 #xD3 #x99 #x3E #x83 #xD3 #x99 ; R3 = 80h (CT 2000h)
      #x3E #x00 #xD3 #x99 #x3E #x84 #xD3 #x99 ; R4 = 00h (PT 0000h)
      #x3E #x36 #xD3 #x99 #x3E #x85 #xD3 #x99 ; R5 = 36h (SAT 1B00h)
      #x3E #x07 #xD3 #x99 #x3E #x86 #xD3 #x99 ; R6 = 07h (SPG 3800h)
      #x3E #x04 #xD3 #x99 #x3E #x87 #xD3 #x99 ; R7 = 04h (dark blue backdrop)
      ;; 4053h (83..98): Tile 1 pattern at 0008h: 8 bytes of FFh
      #x3E #x08 #xD3 #x99 #x3E #x40 #xD3 #x99
      #x06 #x08 #x3E #xFF #xD3 #x98 #x10 #xFC
      ;; 4063h (99..110): Color table at 2000h: F1h (white on black)
      #x3E #x00 #xD3 #x99 #x3E #x60 #xD3 #x99 #x3E #xF1 #xD3 #x98
      ;; 406Fh (111..122): Name table at 1800h: tile 1 at (0,0)
      #x3E #x00 #xD3 #x99 #x3E #x58 #xD3 #x99 #x3E #x01 #xD3 #x98
      ;; 407Bh (123..138): Sprite pattern 0 at 3800h: 8 bytes of FFh
      #x3E #x00 #xD3 #x99 #x3E #x78 #xD3 #x99
      #x06 #x08 #x3E #xFF #xD3 #x98 #x10 #xFC
      ;; 408Bh (139..166): SAT at 1B00h: Sprite 0 at y=15 (line 16), x=32, pat=0, col=8 (med red); end D0h
      #x3E #x00 #xD3 #x99 #x3E #x5B #xD3 #x99
      #x3E #x0F #xD3 #x98 #x3E #x20 #xD3 #x98 #x3E #x00 #xD3 #x98 #x3E #x08 #xD3 #x98 #x3E #xD0 #xD3 #x98
      ;; 40A7h (167..190): AY-3-8910 Channel A tone: R0=40, R7=3Eh, R8=0Fh
      #x3E #x00 #xD3 #xA0 #x3E #x28 #xD3 #xA1
      #x3E #x07 #xD3 #xA0 #x3E #x3E #xD3 #xA1
      #x3E #x08 #xD3 #xA0 #x3E #x0F #xD3 #xA1
      ;; 40BFh (191..201): Copy 10-byte IRQ handler from 40D9h to FD9Fh (LDIR)
      #x21 #xD9 #x40 #x11 #x9F #xFD #x01 #x0A #x00 #xED #xB0
      ;; 40CAh (202..216): Sentinel C000h = 42h, IRQ counter C001h = 0, ack VDP, EI, HALT loop
      #x3E #x42 #x32 #x00 #xC0 #xAF #x32 #x01 #xC0
      #xDB #x99 #xFB #x76 #x18 #xFD
      ;; 40D9h (217..226): 10-byte VBlank IRQ handler copied to FD9Fh
      ;; PUSH AF; IN A,(99h); LD HL,C001h; INC (HL); POP AF; EI; RET
      #xF5 #xDB #x99 #x21 #x01 #xC0 #x34 #xF1 #xFB #xC9)))

(define-entry main "main" ()
  (setq *bios-size* 0 *audio-on* 0)
  (let ((buf (stage-alloc 227)))
    (dotimes (i 227) (mem-write 8 (+ buf i) (aref *msx1-rom* i)))
    (let ((rc (cart-load-bytes buf 227)))
      (declare (type s32 rc))
      (say 0 "cart rc " (udec rc) ", entry " (hex *cart-entry* 4))))
  (msx1-power-on 1)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *msx1-stop* 0)
    (msx1-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mem-read 8 (+ +ram+ #xC000)) 2)
       ", irqs " (udec (mem-read 8 (+ +ram+ #xC001)))
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels tile " (hex (screen-pixel 0 0) 6)
       " spr " (hex (screen-pixel 32 16) 6)
       " bg " (hex (screen-pixel 100 100) 6)))
