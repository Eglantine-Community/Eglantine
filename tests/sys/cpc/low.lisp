;;;; low.lisp - Amstrad CPC evaluated and lowered to C: Gate Array Mode 1 + PPI/AY8912 + 52-line IRQ.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cpc)

;; Synthetic 148-byte Z80 binary loaded at 4000h:
;; - Programs Gate Array pens 0=blue(04h), 1=yellow(0Ah), 3=red(0Ch), border=blue, Mode 1
;; - Fills Mode 1 VRAM cell (0,0) with FFh (pen 3 = red) and cell (2,0) with F0h (pen 1 = yellow)
;; - Programs AY-3-8912 via i8255 PPI: R0=28h, R7=3Eh, R8=0Fh
;; - Copies 8-byte IM 1 handler to 0038h (increments 8001h), writes sentinel 3Ch to 8000h, EI, HALT loop
(declaim (type (simple-array u8 (176)) *cpc-bin*))
(defparameter *cpc-bin*
  (make-array 176 :element-type 'u8 :initial-contents
    '(;; 4000h (0..2): DI; IM 1
      #xF3 #xED #x56
      ;; 4003h (3..31): Gate Array pens & Mode 1 via BC=7F00h
      #x01 #x00 #x7F
      #x3E #x00 #xED #x79 #x3E #x44 #xED #x79 ; pen 0 = blue (04h)
      #x3E #x01 #xED #x79 #x3E #x4A #xED #x79 ; pen 1 = yellow (0Ah)
      #x3E #x03 #xED #x79 #x3E #x4C #xED #x79 ; pen 3 = red (0Ch)
      #x3E #x8D #xED #x79                     ; Mode 1, ROMs off
      ;; 4020h (32..53): Write FFh at C000h..F800h (step 0800h) and F0h at +2
      #x21 #x00 #xC0 #x11 #x00 #x08 #x06 #x08
      #x36 #xFF #x23 #x23 #x36 #xF0 #x2B #x2B #x19 #x10 #xF5
      ;; 4033h (51..114): AY-3-8912 via PPI (R0=28h, R7=3Eh, R8=0Fh)
      ;; R0 = 28h
      #x01 #x00 #xF4 #x3E #x00 #xED #x79 #x06 #xF6 #x3E #xC0 #xED #x79 #xAF #xED #x79
      #x06 #xF4 #x3E #x28 #xED #x79 #x06 #xF6 #x3E #x80 #xED #x79 #xAF #xED #x79
      ;; R7 = 3Eh
      #x06 #xF4 #x3E #x07 #xED #x79 #x06 #xF6 #x3E #xC0 #xED #x79 #xAF #xED #x79
      #x06 #xF4 #x3E #x3E #xED #x79 #x06 #xF6 #x3E #x80 #xED #x79 #xAF #xED #x79
      ;; R8 = 0Fh
      #x06 #xF4 #x3E #x08 #xED #x79 #x06 #xF6 #x3E #xC0 #xED #x79 #xAF #xED #x79
      #x06 #xF4 #x3E #x0F #xED #x79 #x06 #xF6 #x3E #x80 #xED #x79 #xAF #xED #x79
      ;; Copy 8-byte IM 1 IRQ handler from 40A8h (offset 168) to 0038h
      #x21 #xA8 #x40 #x11 #x38 #x00 #x01 #x08 #x00 #xED #xB0
      ;; Sentinel 8000h = 3Ch, IRQ count 8001h = 0, EI, HALT loop
      #x3E #x3C #x32 #x00 #x80 #xAF #x32 #x01 #x80
      #xFB #x76 #x18 #xFD
      ;; 40A8h (168..175): 8-byte IM 1 handler: PUSH AF; LD HL,8001h; INC (HL); POP AF; EI; RET
      #xF5 #x21 #x01 #x80 #x34 #xF1 #xFB #xC9)))

(define-entry main "main" ()
  (setq *lrom-size* 0 *urom-size* 0 *audio-on* 0)
  (let ((buf (stage-alloc 176)))
    (dotimes (i 176) (mem-write 8 (+ buf i) (aref *cpc-bin* i)))
    (let ((rc (cpc-load-bytes buf 176)))
      (declare (type s32 rc))
      (say 0 "load rc " (udec rc))))
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *cpc-stop* 0)
    (cpc-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mem-read 8 (+ +ram+ #x8000)) 2)
       ", irqs " (udec (mem-read 8 (+ +ram+ #x8001)))
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels red " (hex (screen-pixel 0 0) 6)
       " yel " (hex (screen-pixel 16 0) 6)
       " bg " (hex (screen-pixel 400 100) 6)))
