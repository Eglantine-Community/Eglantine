;;;; low.lisp - Texas Instruments TMS9900 lowered to C99: MPY, DIV, BLWP/RTWP, CRU, IRQ.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.tms9900)

(declaim (type tms9900 *test-cpu*))
(defparameter *test-cpu* (make-tms9900))

(declaim (type (simple-array u16 (28)) *tms-prog*))
(defparameter *tms-prog*
  (make-array 28 :element-type 'u16 :initial-contents
    '(;; 0100h: LI R1, 0123h; LI R2, 0456h; MPY R1, R2 -> R2:R3 = 0004EF62h
      #x0201 #x0123 #x0202 #x0456 #x3881
      ;; LI R4, 0100h; DIV R4, R2 -> R2=04EFh, R3=0062h
      #x0204 #x0100 #x3C84
      ;; LI R12, 0020h; LI R5, 5A00h; LDCR R5, 8; CLR R6; STCR R6, 8
      #x020C #x0020 #x0205 #x5A00 #x3205 #x04C6 #x3606
      ;; BLWP @0180h (WP=0240h, PC=0190h -> writes BEEFh to @0400h, RTWP)
      #x0420 #x0180
      ;; LIMI 1; IDLE
      #x0300 #x0001 #x0340
      ;; After IRQ1 wakes up: LI R7, 9900h; IDLE
      #x0207 #x9900 #x0340
      0 0 0)))

(define-entry main "main" ()
  (let ((cpu *test-cpu*))
    (declare (type tms9900 cpu))
    (dotimes (i #x0600) (mem-write 8 i 0))
    (dotimes (i 512) (setf (aref *tms9900-cru-bits* i) 0))
    ;; Reset vector: WP=0200h, PC=0100h
    (tms9900-write16 #x0000 #x0200)
    (tms9900-write16 #x0002 #x0100)
    ;; IRQ1 vector: WP=0280h, PC=01A0h
    (tms9900-write16 #x0004 #x0280)
    (tms9900-write16 #x0006 #x01A0)
    ;; BLWP vector at 0180h: WP=0240h, PC=0190h
    (tms9900-write16 #x0180 #x0240)
    (tms9900-write16 #x0182 #x0190)
    ;; Main program at 0100h
    (dotimes (i 28)
      (tms9900-write16 (+ #x0100 (* i 2)) (aref *tms-prog* i)))
    ;; BLWP subroutine at 0190h: LI R0, BEEFh; MOV R0, @0400h; RTWP
    (tms9900-write16 #x0190 #x0200)
    (tms9900-write16 #x0192 #xBEEF)
    (tms9900-write16 #x0194 #xC800)
    (tms9900-write16 #x0196 #x0400)
    (tms9900-write16 #x0198 #x0380)
    ;; IRQ1 ISR at 01A0h: INC @0402h; RTWP
    (tms9900-write16 #x01A0 #x05A0)
    (tms9900-write16 #x01A2 #x0402)
    (tms9900-write16 #x01A4 #x0380)
    (tms9900-reset cpu)
    (tms9900-run cpu 32)
    (tms9900-irq cpu 1)
    (tms9900-step cpu)
    (tms9900-run cpu 16)
    (host-write-string "div ") (host-write-hex (tms9900-reg-read cpu 2) 4)
    (host-write-string " rem ") (host-write-hex (tms9900-reg-read cpu 3) 4)
    (host-write-string " cru ") (host-write-hex (tms9900-reg-read cpu 6) 4)
    (host-write-string " blwp ") (host-write-hex (tms9900-read16 #x0400) 4)
    (host-write-string " irq ") (host-write-dec (tms9900-read16 #x0402))
    (host-write-string " r7 ") (host-write-hex (tms9900-reg-read cpu 7) 4)
    (host-write-string " exc ") (host-write-dec (tms9900-exc cpu))
    (host-newline)))

#-ctil (main)
