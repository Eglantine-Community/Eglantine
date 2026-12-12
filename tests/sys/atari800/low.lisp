;;;; low.lisp - Atari 800 evaluated and lowered to C99: ANTIC/GTIA + POKEY audio + VBI NMI + IRQ.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.atari800)

(declaim (type (simple-array u8 (178)) *a8-xex*))
(defparameter *a8-xex*
  (make-array 178 :element-type 'u8 :initial-contents
    '(;; Atari DOS .XEX header + Segment 1: 2000h..209Ah (155 bytes)
      #xFF #xFF #x00 #x20 #x9A #x20
      ;; 2000h: SEI; install NMI -> 2080h, IRQ -> 2090h
      #x78
      #xA9 #x80 #x8D #xFA #xFF #xA9 #x20 #x8D #xFB #xFF
      #xA9 #x90 #x8D #xFE #xFF #xA9 #x20 #x8D #xFF #xFF
      ;; 2015h: GTIA COLBK=82h, COLPF0=46h, COLPF1=CAh, COLPF2=1Eh
      #xA9 #x82 #x8D #x1A #xD0 #xA9 #x46 #x8D #x16 #xD0
      #xA9 #xCA #x8D #x17 #xD0 #xA9 #x1E #x8D #x18 #xD0
      ;; 2029h: Mode E VRAM at 4000h = 5Ah, 4001h = FFh
      #xA9 #x5A #x8D #x00 #x40 #xA9 #xFF #x8D #x01 #x40
      ;; 2033h: ANTIC DLIST = 3000h, DMACTL = 22h, NMIEN = 40h (VBI)
      #xA9 #x00 #x8D #x02 #xD4 #xA9 #x30 #x8D #x03 #xD4
      #xA9 #x22 #x8D #x00 #xD4 #xA9 #x40 #x8D #x0E #xD4
      ;; 2047h: POKEY SKCTL=03h, AUDF1=20h, AUDC1=AFh, STIMER=00h, IRQEN=01h
      #xA9 #x03 #x8D #x0F #xD2 #xA9 #x20 #x8D #x00 #xD2
      #xA9 #xAF #x8D #x01 #xD2 #xA9 #x00 #x8D #x09 #xD2
      #xA9 #x01 #x8D #x0E #xD2
      ;; 2060h: Sentinel A8h -> 0300h, clear 0301h/0302h, CLI, idle JMP $206E
      #xA9 #xA8 #x8D #x00 #x03 #xA9 #x00 #x8D #x01 #x03 #x8D #x02 #x03
      #x58 #x4C #x6E #x20
      ;; 2071h..207Fh padding (15 bytes)
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      ;; 2080h: VBI NMI handler: PHA; INC $0301; LDA #0; STA $D40F; PLA; RTI
      #x48 #xEE #x01 #x03 #xA9 #x00 #x8D #x0F #xD4 #x68 #x40
      ;; 208Bh..208Fh padding (5 bytes)
      0 0 0 0 0
      ;; 2090h: POKEY IRQ handler: PHA; INC $0302; LDA #0; STA $D20E; PLA; RTI
      #x48 #xEE #x02 #x03 #xA9 #x00 #x8D #x0E #xD2 #x68 #x40
      ;; Segment 2: 3000h..3006h (ANTIC Display List: Mode E LMS 4000h, Mode E, JVB 3000h)
      #x00 #x30 #x06 #x30
      #x4E #x00 #x40 #x0E #x41 #x00 #x30
      ;; Segment 3: 02E0h..02E1h (RUNAD = 2000h)
      #xE0 #x02 #xE1 #x02
      #x00 #x20)))

(define-entry main "main" ()
  (setq *os-size* 0 *cart-size* 0 *audio-on* 0)
  (dotimes (i #x10000) (mem-write 8 (+ +ram+ i) 0))
  (let ((buf (stage-alloc 178)))
    (declare (type u32 buf))
    (dotimes (i 178) (mem-write 8 (+ buf i) (aref *a8-xex* i)))
    (let ((rc (xex-load-bytes buf 178)))
      (declare (type s32 rc))
      (say 0 "xex rc " (udec rc) ", entry " (hex *entry-addr* 4))))
  (a8-power-on 0)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *a8-stop* 0)
    (a8-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mem-read 8 (+ +ram+ #x0300)) 2)
       ", vbi " (udec (mem-read 8 (+ +ram+ #x0301)))
       ", irqs " (udec (mem-read 8 (+ +ram+ #x0302)))
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels pf0 " (hex (screen-pixel 0 0) 6)
       " pf1 " (hex (screen-pixel 4 0) 6)
       " pf2 " (hex (screen-pixel 8 0) 6)
       " bg " (hex (screen-pixel 160 100) 6)))
