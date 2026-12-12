;;;; low.lisp - Intel MCS-48 lowered to C99: ALU, DA A, DJNZ, MOVX, Timer & External IRQ.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.mcs48)

(declaim (type mcs48 *test-cpu*))
(defparameter *test-cpu* (make-mcs48))

(declaim (type (simple-array u8 (48)) *mcs48-prog*))
(defparameter *mcs48-prog*
  (make-array 48 :element-type 'u8 :initial-contents
    '(;; 000h: JMP 010h (04 10), NOP
      #x04 #x10 #x00
      ;; 003h: External IRQ: MOV R0,#20h; INC @R0; RETR
      #xB8 #x20 #x10 #x93
      ;; 007h: Timer IRQ: MOV R1,#21h; INC @R1; RETR
      #xB9 #x21 #x11 #x93
      0 0 0 0 0
      ;; 010h: MOV A,#19h; ADD A,#28h; DA A; MOV R2,A (47h)
      #x23 #x19 #x03 #x28 #x57 #xAA
      ;; CLR A; MOV R4,#05h; loop(019h): ADD A,R4; DJNZ R4,019h -> A=0Fh; MOV R5,A
      #x27 #xBC #x05 #x6C #xEC #x19 #xAD
      ;; MOV R0,#10h; MOV A,#BEh; MOVX @R0,A; CLR A; MOVX A,@R0; MOV R6,A
      #xB8 #x10 #x23 #xBE #x90 #x27 #x80 #xAE
      ;; MOV A,#FFh; MOV T,A; EN TCNTI; EN I; STRT T; JMP 02Bh (idle)
      #x23 #xFF #x62 #x25 #x05 #x55 #x04 #x2B
      0 0 0)))

(define-entry main "main" ()
  (let ((cpu *test-cpu*))
    (declare (type mcs48 cpu))
    (dotimes (i #x1100) (mem-write 8 i 0))
    (dotimes (i 48) (mem-write 8 i (aref *mcs48-prog* i)))
    (mcs48-reset cpu #x7F)
    (mcs48-run cpu 60)
    (setf (mcs48-irq cpu) 1)
    (mcs48-step cpu)
    (setf (mcs48-irq cpu) 0)
    (mcs48-run cpu 6)
    (host-write-string "daa ")   (host-write-hex (mcs48-reg-read cpu 2) 2)
    (host-write-string " sum ")  (host-write-hex (mcs48-reg-read cpu 5) 2)
    (host-write-string " movx ") (host-write-hex (mcs48-reg-read cpu 6) 2)
    (host-write-string " irq ")  (host-write-dec (mcs48-ram-read cpu #x20))
    (host-write-string " tirq ") (host-write-dec (if (>= (mcs48-ram-read cpu #x21) 1) 1 0))
    (host-write-string " exc ")  (host-write-dec (mcs48-exc cpu))
    (host-newline)))

#-ctil (main)
