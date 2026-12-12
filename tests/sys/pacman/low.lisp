;;;; low.lisp - Namco Z80 arcade board evaluated & lowered: Z80 + WSG + tiles/sprites + IM 2 IRQ.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.pacman)

(declaim (type (simple-array u8 (192)) *pac-rom*))
(defparameter *pac-rom*
  (make-array 192 :element-type 'u8 :initial-contents
    '(;; 0000h (0..8): DI; IM 2; LD SP, 4FE0h; JP 0050h
      #xF3 #xED #x5E #x31 #xE0 #x4F #xC3 #x50 #x00
      ;; 0009h..003Fh (55 bytes padding)
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0
      ;; 0040h (64..74): IM 2 VBlank IRQ handler
      ;; PUSH AF; LD HL, 4C01h; INC (HL); POP AF; EI; RETI
      #xF5 #x21 #x01 #x4C #x34 #xF1 #xFB #xED #x4D
      ;; 0049h..004Fh (7 bytes padding)
      0 0 0 0 0 0 0
      ;; 0050h (80..95): Setup IM 2 table at 4C80h -> 0040h, LD I, 4Ch, OUT (00h), 80h
      #x3E #x40 #x32 #x80 #x4C #xAF #x32 #x81 #x4C
      #x3E #x4C #xED #x47
      #x3E #x80 #xD3 #x00
      ;; 0060h (96..115): Tile 1 pal 1 at (0,0)=43DDh/47DDh, Tile 2 pal 3 at (14,18)=41F0h/45F0h
      #x3E #x01 #x32 #xDD #x43 #x32 #xDD #x47
      #x3E #x02 #x32 #xF0 #x41 #x3E #x03 #x32 #xF0 #x45
      ;; 0074h (116..135): Sprite 0 at 4FF0h (spr 1, pal 2), coords 5060h=(200, 200) -> (40, 72)
      #x3E #x04 #x32 #xF0 #x4F #x3E #x02 #x32 #xF1 #x4F
      #x3E #xC8 #x32 #x60 #x50 #x32 #x61 #x50
      ;; 0088h (136..158): Enable WSG (5001h=1), Voice 0 wave 0, freq 04000h (5053h=4), vol 12 (5055h=12)
      #x3E #x01 #x32 #x01 #x50
      #xAF #x32 #x45 #x50
      #x3E #x04 #x32 #x53 #x50
      #x3E #x0C #x32 #x55 #x50
      ;; 009Fh (159..179): Sentinel 4C00h=A5h, IRQ cnt 4C01h=0, IRQ enable 5000h=1, EI, HALT loop
      #x3E #xA5 #x32 #x00 #x4C
      #xAF #x32 #x01 #x4C
      #x3E #x01 #x32 #x00 #x50
      #xFB #x76 #x18 #xFD
      ;; 00B3h..00BFh (13 bytes padding to 192)
      0 0 0 0 0 0 0 0 0 0 0 0 0)))

(define-entry main "main" ()
  (setq *audio-on* 0)
  (pac-init-default-gfx)
  (dotimes (i 192) (mem-write 8 (+ +prom+ i) (aref *pac-rom* i)))
  (setq *prom-size* 192)
  (pac-power-on 1)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *pac-stop* 0)
    (pac-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mem-read 8 (+ +ram+ #x0000)) 2)
       ", irqs " (udec (mem-read 8 (+ +ram+ #x0001)))
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels tile " (hex (screen-pixel 0 0) 6)
       " spr " (hex (screen-pixel 44 76) 6)
       " bg " (hex (screen-pixel 100 100) 6)))
