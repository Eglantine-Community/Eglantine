;;;; low.lisp - ColecoVision evaluated and lowered to C: 55h AAh Z80 cartridge, Graphics II, VBlank NMI, SN76489.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.coleco)

;; Synthetic 240-byte ColecoVision cartridge mapped at 8000h:
;;   8000h: 55h AAh signature; 800Ah: START_GAME = 8030h
;;   8021h: VBlank NMI handler (IN A,(BFh); INC (6001h); RETN)
;;   8030h: Graphics II mode + solid Tile 1 (white on med green) at (0,0) +
;;          yellow Sprite 0 at (40,24) + SN76489 tone ch0 + sentinel 55h at 6000h + HALT loop
(declaim (type (simple-array u8 (240)) *coleco-rom*))
(defparameter *coleco-rom*
  (make-array 240 :element-type 'u8 :initial-contents
    '(;; 8000h..800Fh: header (55h AAh, START_GAME = 8030h at 800Ah)
      #x55 #xAA #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x30 #x80 #xC9 #x00 #x00 #xC9
      ;; 8010h..8020h: unused RST slots (17 bytes)
      #x00 #x00 #xC9 #x00 #x00 #xC9 #x00 #x00 #xC9 #x00 #x00 #xC9 #x00 #x00 #xC9 #x00 #x00
      ;; 8021h..802Ah (33..42): NMI handler (10 bytes): PUSH AF; IN A,(BFh); LD HL,6001h; INC (HL); POP AF; RETN
      #xF5 #xDB #xBF #x21 #x01 #x60 #x34 #xF1 #xED #x45
      ;; 802Bh..802Fh (43..47): pad to 8030h (5 bytes)
      #x00 #x00 #x00 #x00 #x00
      ;; 8030h (48..111): TMS9918A Graphics II R0..R7 via OUT (BFh)
      #x3E #x02 #xD3 #xBF #x3E #x80 #xD3 #xBF ; R0 = 02h (M3=1 Graphics II)
      #x3E #xE0 #xD3 #xBF #x3E #x81 #xD3 #xBF ; R1 = E0h (disp on + IE)
      #x3E #x06 #xD3 #xBF #x3E #x82 #xD3 #xBF ; R2 = 06h (NT 1800h)
      #x3E #xFF #xD3 #xBF #x3E #x83 #xD3 #xBF ; R3 = FFh (CT 2000h full)
      #x3E #x03 #xD3 #xBF #x3E #x84 #xD3 #xBF ; R4 = 03h (PT 0000h full)
      #x3E #x36 #xD3 #xBF #x3E #x85 #xD3 #xBF ; R5 = 36h (SAT 1B00h)
      #x3E #x07 #xD3 #xBF #x3E #x86 #xD3 #xBF ; R6 = 07h (SPG 3800h)
      #x3E #x04 #xD3 #xBF #x3E #x87 #xD3 #xBF ; R7 = 04h (dark blue backdrop)
      ;; Tile 1 pattern at 0008h: 8 bytes of FFh
      #x3E #x08 #xD3 #xBF #x3E #x40 #xD3 #xBF
      #x06 #x08 #x3E #xFF #xD3 #xBE #x10 #xFC
      ;; Tile 1 Graphics II color at 2008h: 8 bytes of F2h (white on med green)
      #x3E #x08 #xD3 #xBF #x3E #x60 #xD3 #xBF
      #x06 #x08 #x3E #xF2 #xD3 #xBE #x10 #xFC
      ;; Name table at 1800h: tile 1 at (0,0)
      #x3E #x00 #xD3 #xBF #x3E #x58 #xD3 #xBF #x3E #x01 #xD3 #xBE
      ;; Sprite pattern 0 at 3800h: 8 bytes of FFh
      #x3E #x00 #xD3 #xBF #x3E #x78 #xD3 #xBF
      #x06 #x08 #x3E #xFF #xD3 #xBE #x10 #xFC
      ;; SAT at 1B00h: Sprite 0 at y=23 (line 24), x=40, pat=0, col=10 (dark yellow); end D0h
      #x3E #x00 #xD3 #xBF #x3E #x5B #xD3 #xBF
      #x3E #x17 #xD3 #xBE #x3E #x28 #xD3 #xBE #x3E #x00 #xD3 #xBE #x3E #x0A #xD3 #xBE #x3E #xD0 #xD3 #xBE
      ;; SN76489 PSG: ch0 period 24h, vol 0 (max) via OUT (FFh)
      #x3E #x84 #xD3 #xFF #x3E #x02 #xD3 #xFF #x3E #x90 #xD3 #xFF
      ;; Sentinel 6000h = 55h, NMI counter 6001h = 0, ack VDP, HALT loop
      #x3E #x55 #x32 #x00 #x60 #xAF #x32 #x01 #x60
      #xDB #xBF #x76 #x18 #xFD
      ;; Pad to 240 bytes (16 bytes)
      #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00)))

(define-entry main "main" ()
  (setq *bios-size* 0 *audio-on* 0)
  (let ((buf (stage-alloc 240)))
    (dotimes (i 240) (mem-write 8 (+ buf i) (aref *coleco-rom* i)))
    (let ((rc (cart-load-bytes buf 240)))
      (declare (type s32 rc))
      (say 0 "cart rc " (udec rc) ", entry " (hex *cart-entry* 4))))
  (coleco-power-on 1)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *coleco-stop* 0)
    (coleco-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (coleco-peek8 #x6000) 2)
       ", nmis " (udec (coleco-peek8 #x6001))
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels tile " (hex (screen-pixel 0 0) 6)
       " spr " (hex (screen-pixel 40 24) 6)
       " bg " (hex (screen-pixel 100 100) 6)))
