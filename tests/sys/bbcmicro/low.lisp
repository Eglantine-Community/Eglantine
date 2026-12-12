;;;; low.lisp - BBC Micro evaluated and lowered to C: Mode 1 ULA + IC32/SN76489 + VSync CA1 IRQ.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.bbcmicro)

;; 135-byte BBC Micro binary (4-byte LE header load=0E00h, len=131 + 6502 code):
;; - Installs IRQ handler at $0E60 into $FFFE/$FFFF
;; - Sets Video ULA palette (logical 10 = Cyan, logical 8 = Red) and writes Mode 1 VRAM at $3000/$3008
;; - Writes SN76489 tone via System VIA Port A + IC32 bit-0 strobe subroutine at $0E70
;; - Enables System VIA VSync CA1 rising-edge IRQ, stores sentinel $B8 at $0300, CLI, idle loop
(declaim (type (simple-array u8 (135)) *bbc-bin*))
(defparameter *bbc-bin*
  (make-array 135 :element-type 'u8 :initial-contents
    '(;; 4-byte LE header: load=0E00h, len=0083h (131 bytes)
      #x00 #x0E #x83 #x00
      ;; 0E00h (0..10): SEI; install IRQ vector -> 0E60h
      #x78 #xA9 #x60 #x8D #xFE #xFF #xA9 #x0E #x8D #xFF #xFF
      ;; 0E0Bh (11..30): ULA palette (logical 10=Cyan A1h, logical 8=Red 86h) + Mode 1 pixels
      #xA9 #xA1 #x8D #x21 #xFE
      #xA9 #x86 #x8D #x21 #xFE
      #xA9 #xFF #x8D #x00 #x30
      #xA9 #xF0 #x8D #x08 #x30
      ;; 0E1Fh (31..55): DDRA=FFh, DDRB=0Fh, send SN76489 tone (8Ah, 01h, 90h) via JSR $0E70
      #xA9 #xFF #x8D #x43 #xFE
      #xA9 #x0F #x8D #x42 #xFE
      #xA9 #x8A #x20 #x70 #x0E
      #xA9 #x01 #x20 #x70 #x0E
      #xA9 #x90 #x20 #x70 #x0E
      ;; 0E38h (56..80): System VIA PCR=01h (CA1 rising), IER=82h, sentinel $B8->$0300, $00->$0301, CLI, JMP $0E4E
      #xA9 #x01 #x8D #x4C #xFE
      #xA9 #x82 #x8D #x4E #xFE
      #xA9 #xB8 #x8D #x00 #x03
      #xA9 #x00 #x8D #x01 #x03
      #x58 #xEA #x4C #x4E #x0E
      ;; 0E51h..0E5Fh (15 bytes padding)
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      ;; 0E60h (96..106): IRQ handler: PHA; LDA #$02; STA $FE4D; INC $0301; PLA; RTI
      #x48 #xA9 #x02 #x8D #x4D #xFE #xEE #x01 #x03 #x68 #x40
      ;; 0E6Bh..0E6Fh (5 bytes padding)
      0 0 0 0 0
      ;; 0E70h (112..130): SN76489 write subroutine (A -> Port A, strobe IC32 bit 0 high->low->high)
      #x8D #x41 #xFE #xA9 #x08 #x8D #x40 #xFE #xA9 #x00 #x8D #x40 #xFE #xA9 #x08 #x8D #x40 #xFE #x60)))

(define-entry main "main" ()
  (setq *os-size* 0 *srom-size* 0 *audio-on* 0)
  (dotimes (i #x10000) (mem-write 8 (+ +ram+ i) 0))
  (let ((buf (stage-alloc 135)))
    (dotimes (i 135) (mem-write 8 (+ buf i) (aref *bbc-bin* i)))
    (let ((rc (bin-load-bytes buf 135)))
      (declare (type s32 rc))
      (say 0 "bin rc " (udec rc) ", entry " (hex *bin-entry* 4))))
  (bbc-power-on 0)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *bbc-stop* 0)
    (bbc-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mem-read 8 (+ +ram+ #x0300)) 2)
       ", irqs " (udec (mem-read 8 (+ +ram+ #x0301)))
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels cyan " (hex (screen-pixel 0 0) 6)
       " red " (hex (screen-pixel 8 0) 6)
       " bg " (hex (screen-pixel 320 128) 6)))
