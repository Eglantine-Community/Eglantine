;;;; low.lisp - Vectrex evaluated and lowered to C99: vector beams + AY-3-8912 + VIA Timer IRQ.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.vectrex)

(declaim (type (simple-array u8 (224)) *vec-code*))
(defparameter *vec-code*
  (make-array 224 :element-type 'u8 :initial-contents
    '(;; 0000h: LDS #$CBF0; DDRA=FFh; DDRB=9Fh
      #x10 #xCE #xCB #xF0
      #x86 #xFF #xB7 #xD0 #x03
      #x86 #x9F #xB7 #xD0 #x02
      ;; Program AY-3-8912 via JSR $00B0 (A=reg, B=val): R0=20h, R7=3Eh, R8=0Fh
      #xCC #x00 #x20 #xBD #x00 #xB0
      #xCC #x07 #x3E #xBD #x00 #xB0
      #xCC #x08 #x0F #xBD #x00 #xB0
      ;; Zero beam, set Z=7Fh, Y=+40h, X=+40h
      #x86 #xCC #xB7 #xD0 #x0C
      #x86 #x7F #xB7 #xD0 #x01 #x86 #x84 #xB7 #xD0 #x00 #x86 #x81 #xB7 #xD0 #x00
      #x86 #x40 #xB7 #xD0 #x01 #x86 #x80 #xB7 #xD0 #x00 #x86 #x81 #xB7 #xD0 #x00
      #x86 #x40 #xB7 #xD0 #x01
      ;; Release ZERO + unblank (PCR=EEh), start RAMP (PB=01h), integrate 8 NOPs, stop RAMP + blank
      #x86 #xEE #xB7 #xD0 #x0C
      #x86 #x01 #xB7 #xD0 #x00
      #x12 #x12 #x12 #x12 #x12 #x12 #x12 #x12
      #x86 #x81 #xB7 #xD0 #x00
      #x86 #xCE #xB7 #xD0 #x0C
      ;; Copy 7-byte IRQ handler from 00D0h to C8F0h (LDX #$00D0, LDY #$C8F0, LDB #7)
      #x8E #x00 #xD0 #x10 #x8E #xC8 #xF0 #xC6 #x07
      ;; loop (006Dh): LDA ,X+; STA ,Y+; DECB; BNE -7 (F9h)
      #xA6 #x80 #xA7 #xA0 #x5A #x26 #xF9
      ;; Enable VIA T1 free-run IRQ (ACR=40h, IER=C0h, T1=4000h)
      #x86 #x40 #xB7 #xD0 #x0B
      #x86 #xC0 #xB7 #xD0 #x0E
      #x86 #x00 #xB7 #xD0 #x04
      #x86 #x40 #xB7 #xD0 #x05
      ;; Sentinel 56h -> C800h, CLR C801h, unmask IRQ, idle BRA $FE
      #x86 #x56 #xB7 #xC8 #x00 #x7F #xC8 #x01
      #x1C #xEF
      #x20 #xFE
      ;; Padding to 00B0h (0094h..00AFh = 28 bytes)
      0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
      ;; 00B0h (27 bytes): AY write subroutine (A=reg, B=val)
      #xB7 #xD0 #x01 #x86 #x99 #xB7 #xD0 #x00 #x86 #x81 #xB7 #xD0 #x00
      #xF7 #xD0 #x01 #x86 #x89 #xB7 #xD0 #x00 #x86 #x81 #xB7 #xD0 #x00
      #x39
      ;; Padding 00CBh..00CFh (5 bytes)
      0 0 0 0 0
      ;; 00D0h (7 bytes): IRQ handler (copied to C8F0h): LDA $D004; INC $C801; RTI
      #xB6 #xD0 #x04 #x7C #xC8 #x01 #x3B
      ;; Padding to 224 bytes (9 bytes)
      0 0 0 0 0 0 0 0 0)))

(define-entry main "main" ()
  (setq *bios-size* 0 *audio-on* 0)
  (let ((buf (stage-alloc 224)))
    (declare (type u32 buf))
    (dotimes (i 224) (mem-write 8 (+ buf i) (aref *vec-code* i)))
    (let ((rc (cart-load-bytes buf 224)))
      (declare (type s32 rc))
      (say 0 "cart rc " (udec rc))))
  (vec-power-on 1)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *vec-stop* 0)
    (vec-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mem-read 8 (+ +ram+ 0)) 2)
       ", irqs " (udec (mem-read 8 (+ +ram+ 1)))
       ", draws " (udec *vec-draws*)
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels center " (hex (screen-pixel 128 160) 6)
       " diag " (hex (screen-pixel 136 152) 6)
       " bg " (hex (screen-pixel 0 0) 6)))
