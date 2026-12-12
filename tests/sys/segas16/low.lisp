;;;; low.lisp - Sega System 16B evaluated & lowered: dual-CPU 68000+Z80 + YM2151 + BG/FG/sprites.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.segas16)

(declaim (type (simple-array u8 (512)) *s16-prom*)
         (type (simple-array u8 (192)) *s16-srom*))

(defparameter *s16-prom*
  (make-array 512 :element-type 'u8 :initial-element 0))

(defparameter *s16-srom*
  (make-array 192 :element-type 'u8 :initial-contents
    '(;; 0000h (0..6): DI; LD SP, FFF0h; HALT; JR -3
      #xF3 #x31 #xF0 #xFF #x76 #x18 #xFD
      ;; 0007h..0065h (95 bytes padding)
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      ;; 0066h (102..176): NMI handler -> read cmd, key-on YM2151 Ch0, store sentinel F800h=5Ah, RETN
      #xDB #xE8                           ; IN A, (E8h)
      #x3E #x20 #xD3 #x00 #x3E #xC7 #xD3 #x01 ; reg 20h = C7h (RL pan + Alg 7)
      #x3E #x28 #xD3 #x00 #x3E #x4A #xD3 #x01 ; reg 28h = 4Ah (Oct 4 A4)
      #x3E #x40 #xD3 #x00 #x3E #x01 #xD3 #x01 ; reg 40h = 01h (M1 MUL=1)
      #x3E #x60 #xD3 #x00 #x3E #x08 #xD3 #x01 ; reg 60h = 08h (M1 TL=8)
      #x3E #x80 #xD3 #x00 #x3E #x1F #xD3 #x01 ; reg 80h = 1Fh (M1 AR=31)
      #x3E #x08 #xD3 #x00 #x3E #x78 #xD3 #x01 ; reg 08h = 78h (Key On Ch0 all slots)
      #x3E #x5A #x32 #x00 #xF8                ; LD (F800h), 5Ah
      #xED #x45                               ; RETN
      ;; 00A2h..00BFh (30 bytes padding to 192)
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      0 0 0 0 0 0 0 0 0 0 0 0 0 0)))

(defun s16-put-w (off w)
  (declare (type u32 off) (type u16 w))
  (mem-write 8 (+ +prom+ off) (ash w -8))
  (mem-write 8 (+ +prom+ off 1) (logand w #xFF))
  nil)

(defun s16-build-test-prom ()
  (dotimes (i 512) (mem-write 8 (+ +prom+ i) 0))
  ;; Vectors: SSP = 00FF8000h, PC = 00000100h, L4 IRQ (070h) = 000001B0h
  (s16-put-w #x000 #x00FF) (s16-put-w #x002 #x8000)
  (s16-put-w #x004 #x0000) (s16-put-w #x006 #x0100)
  (s16-put-w #x070 #x0000) (s16-put-w #x072 #x01B0)
  ;; Main code at 0100h
  (let ((pc #x0100))
    (declare (type u32 pc))
    ;; MOVE.W #$0016, $00FF0000
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #x0016) (s16-put-w (+ pc 4) #x00FF) (s16-put-w (+ pc 6) #x0000) (setq pc (+ pc 8))
    ;; CLR.W $00FF0002
    (s16-put-w pc #x4279) (s16-put-w (+ pc 2) #x00FF) (s16-put-w (+ pc 4) #x0002) (setq pc (+ pc 6))
    ;; Palette RAM: 840000=4F00 (blue), 840002=30FF (yellow), 840004=20F0 (green), 840802=100F (red)
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #x4F00) (s16-put-w (+ pc 4) #x0084) (s16-put-w (+ pc 6) #x0000) (setq pc (+ pc 8))
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #x30FF) (s16-put-w (+ pc 4) #x0084) (s16-put-w (+ pc 6) #x0002) (setq pc (+ pc 8))
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #x20F0) (s16-put-w (+ pc 4) #x0084) (s16-put-w (+ pc 6) #x0004) (setq pc (+ pc 8))
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #x100F) (s16-put-w (+ pc 4) #x0084) (s16-put-w (+ pc 6) #x0802) (setq pc (+ pc 8))
    ;; BG page 0 (40FF80=0), FG page 1 (40FF82=1), BG(0,0)=tile 1, FG(2,2)=tile 2
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #x0000) (s16-put-w (+ pc 4) #x0040) (s16-put-w (+ pc 6) #xFF80) (setq pc (+ pc 8))
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #x0001) (s16-put-w (+ pc 4) #x0040) (s16-put-w (+ pc 6) #xFF82) (setq pc (+ pc 8))
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #x0001) (s16-put-w (+ pc 4) #x0040) (s16-put-w (+ pc 6) #x0000) (setq pc (+ pc 8))
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #x0002) (s16-put-w (+ pc 4) #x0040) (s16-put-w (+ pc 6) #x1104) (setq pc (+ pc 8))
    ;; Sprite 0 at (64, 32) 16x16
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #x3020) (s16-put-w (+ pc 4) #x0044) (s16-put-w (+ pc 6) #x0000) (setq pc (+ pc 8))
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #x00FD) (s16-put-w (+ pc 4) #x0044) (s16-put-w (+ pc 6) #x0002) (setq pc (+ pc 8))
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #x0008) (s16-put-w (+ pc 4) #x0044) (s16-put-w (+ pc 6) #x0004) (setq pc (+ pc 8))
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #x0008) (s16-put-w (+ pc 4) #x0044) (s16-put-w (+ pc 6) #x0006) (setq pc (+ pc 8))
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #x0000) (s16-put-w (+ pc 4) #x0044) (s16-put-w (+ pc 6) #x0008) (setq pc (+ pc 8))
    (s16-put-w pc #x33FC) (s16-put-w (+ pc 2) #xFFFF) (s16-put-w (+ pc 4) #x0044) (s16-put-w (+ pc 6) #x0010) (setq pc (+ pc 8))
    ;; Sound command 01h -> C40001h (wakes Z80 via NMI)
    (s16-put-w pc #x13FC) (s16-put-w (+ pc 2) #x0001) (s16-put-w (+ pc 4) #x00C4) (s16-put-w (+ pc 6) #x0001) (setq pc (+ pc 8))
    ;; STOP #$2000; BRA.S -6
    (s16-put-w pc #x4E72) (s16-put-w (+ pc 2) #x2000) (s16-put-w (+ pc 4) #x60FA))
  ;; L4 VBlank IRQ handler at 01B0h: ADDQ.W #1, $00FF0002; RTE
  (s16-put-w #x01B0 #x5279) (s16-put-w #x01B2 #x00FF) (s16-put-w #x01B4 #x0002) (s16-put-w #x01B6 #x4E73)
  (setq *prom-size* 512)
  nil)

(define-entry main "main" ()
  (setq *audio-on* 0)
  (s16-init-default-gfx)
  (s16-build-test-prom)
  (dotimes (i 192) (mem-write 8 (+ +srom+ i) (aref *s16-srom* i)))
  (setq *srom-size* 192)
  (s16-power-on)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *s16-stop* 0)
    (s16-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (s16-peek16 #xFF0000) 4)
       ", irqs " (udec (s16-peek16 #xFF0002))
       ", z80 " (hex (mem-read 8 +zram+) 2)
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels bg " (hex (screen-pixel 0 0) 6)
       " fg " (hex (screen-pixel 16 16) 6)
       " spr " (hex (screen-pixel 68 36) 6)
       " back " (hex (screen-pixel 200 100) 6)))
