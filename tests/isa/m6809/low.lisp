;;;; low.lisp - Motorola MC6809 lowered to C99: arithmetic, indexed modes, stack, interrupts.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.m6809)

(declaim (type m6809 *test-cpu*))
(defparameter *test-cpu* (make-m6809))

(declaim (type (simple-array u8 (48)) *m6809-prog*))
(defparameter *m6809-prog*
  (make-array 48 :element-type 'u8 :initial-contents
    '(;; 0400h: LDS #$0300; ANDCC #$AF
      #x10 #xCE #x03 #x00
      #x1C #xAF
      ;; LDA #$19; ADDA #$28; DAA -> 47h; STA $0100
      #x86 #x19 #x8B #x28 #x19 #xB7 #x01 #x00
      ;; LDA #$0D; LDB #$07; MUL -> D=005Bh; STD $0102
      #x86 #x0D #xC6 #x07 #x3D #xFD #x01 #x02
      ;; LDX #$0100; LDY #$0102; EXG X,Y -> X=0102, Y=0100
      #x8E #x01 #x00 #x10 #x8E #x01 #x02 #x1E #x12
      ;; LDD ,X++ -> D=005B, X=0104; PSHS D; LDD #$0000; PULS D; STD $0104
      #xEC #x81 #x34 #x06 #xCC #x00 #x00 #x35 #x06 #xFD #x01 #x04
      ;; BRA $FE (idle loop)
      #x20 #xFE 0 0 0 0)))

(define-entry main "main" ()
  (let ((cpu *test-cpu*))
    (declare (type m6809 cpu))
    (dotimes (i #x1000) (mem-write 8 i 0))
    (dotimes (i 48) (mem-write 8 (+ #x0400 i) (aref *m6809-prog* i)))
    ;; IRQ handler at 0500h: INC $0106; RTI
    (mem-write 8 #x0500 #x7C) (mem-write 8 #x0501 #x01) (mem-write 8 #x0502 #x06) (mem-write 8 #x0503 #x3B)
    ;; Vectors
    (mem-write 8 +vec-reset+ #x04) (mem-write 8 (+ +vec-reset+ 1) #x00)
    (mem-write 8 +vec-irq+   #x05) (mem-write 8 (+ +vec-irq+ 1)   #x00)
    (m6809-reset cpu)
    (m6809-run cpu 20)
    (setf (m6809-irq cpu) 1)
    (m6809-step cpu)
    (setf (m6809-irq cpu) 0)
    (m6809-run cpu 2)
    (host-write-string "daa ")   (host-write-hex (mem-read 8 #x0100) 2)
    (host-write-string " mul ")  (host-write-hex (m6809-rd16 #x0102) 4)
    (host-write-string " stack ") (host-write-hex (m6809-rd16 #x0104) 4)
    (host-write-string " x ")    (host-write-hex (m6809-x cpu) 4)
    (host-write-string " irq ")  (host-write-dec (mem-read 8 #x0106))
    (host-write-string " exc ")  (host-write-dec (m6809-exc cpu))
    (host-newline)))

#-ctil (main)
