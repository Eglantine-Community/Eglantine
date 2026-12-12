;;;; low.lisp - TRS-80 MC-10 evaluated & lowered: MC6803 CPU + OCF timer IRQ + MC6847 VDG + DAC.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.mc10)

(declaim (type (simple-array u8 (96)) *mc10-prog*))
(defparameter *mc10-prog*
  (make-array 96 :element-type 'u8 :initial-contents
    '(;; 4200h (0..12): MC6803 OCF IRQ handler (FFF4h -> 4200h)
      ;; LDAA $08; LDD $0B; ADDD #$2000; STD $0B; INC $0081; RTI
      #x96 #x08 #xDC #x0B #xC3 #x20 #x00 #xDD #x0B #x7C #x00 #x81 #x3B
      ;; 420Dh..421Fh (19 bytes padding)
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      ;; 4220h (32..87): Main entry
      ;; LDS #$00FF; LDAA #$10; STAA $80; CLR $0081
      #x8E #x00 #xFF #x86 #x10 #x97 #x80 #x7F #x00 #x81
      ;; LDAA #$0D; LDAB #$07; MUL -> D=005Bh; STD $82
      #x86 #x0D #xC6 #x07 #x3D #xDD #x82
      ;; LDAA #$80; STAA $BFFF (SG4 mode + 1-bit sound DAC ON)
      #x86 #x80 #xB7 #xBF #xFF
      ;; SG4 colour blocks in VRAM 4000h: yellow (9Fh), blue (AFh), red (BFh), buff at 4020h (CFh)
      #x86 #x9F #xB7 #x40 #x00
      #x86 #xAF #xB7 #x40 #x01
      #x86 #xBF #xB7 #x40 #x02
      #x86 #xCF #xB7 #x40 #x20
      ;; Arm MC6803 Output Compare: LDD #$2000; STD $0B; LDAA #$08; STAA $08
      #xCC #x20 #x00 #xDD #x0B #x86 #x08 #x97 #x08
      ;; CLI; WAI; BRA -3
      #x0E #x3E #x20 #xFD
      ;; 4258h..425Fh (8 bytes padding to 96)
      0 0 0 0 0 0 0 0)))

(define-entry main "main" ()
  (setq *audio-on* 0 *rom-size* 0 *entry-addr* #x4220)
  (mc10-power-on 1)
  (dotimes (i 96) (mem-write 8 (+ +ram+ #x0200 i) (aref *mc10-prog* i)))
  (m6800-reset *cpu*)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *mc10-stop* 0)
    (mc10-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mc10-read8 #x0080) 2)
       ", irqs " (udec (mc10-read8 #x0081))
       ", mul " (hex (logior (ash (mc10-read8 #x0082) 8) (mc10-read8 #x0083)) 4)
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels y " (hex (screen-pixel 2 2) 6)
       " b " (hex (screen-pixel 10 2) 6)
       " r " (hex (screen-pixel 18 2) 6)
       " w " (hex (screen-pixel 2 14) 6)))
