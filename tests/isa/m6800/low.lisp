;;;; low.lisp - Motorola MC6800/MC6803 lowered to C99: ALU, DAA, MUL, stack, interrupts.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.m6800)

(declaim (type m6800 *test-cpu*))
(defparameter *test-cpu* (make-m6800))

(declaim (type (simple-array u8 (48)) *m6800-prog*))
(defparameter *m6800-prog*
  (make-array 48 :element-type 'u8 :initial-contents
    '(;; 0400h: LDS #$02FF; CLI
      #x8E #x02 #xFF
      #x0E
      ;; LDAA #$19; LDAB #$28; ABA; DAA -> 47h; STAA $0100
      #x86 #x19 #xC6 #x28 #x1B #x19 #xB7 #x01 #x00
      ;; LDAA #$0D; LDAB #$07; MUL -> D=005Bh; STD $0102
      #x86 #x0D #xC6 #x07 #x3D #xFD #x01 #x02
      ;; LDX #$0100; LDAB #$02; ABX -> X=0102; PSHX; LDX #$0000; PULX; STX $0104
      #xCE #x01 #x00 #xC6 #x02 #x3A #x3C #xCE #x00 #x00 #x38 #xFF #x01 #x04
      ;; LDD #$0080; ASLD -> 0100h; STD $0106
      #xCC #x00 #x80 #x05 #xFD #x01 #x06
      ;; BRA $FE (idle loop)
      #x20 #xFE 0 0 0)))

(define-entry main "main" ()
  (let ((cpu *test-cpu*))
    (declare (type m6800 cpu))
    (dotimes (i #x1000) (mem-write 8 i 0))
    (dotimes (i 48) (mem-write 8 (+ #x0400 i) (aref *m6800-prog* i)))
    ;; IRQ handler at 0500h: INC $0108; RTI
    (mem-write 8 #x0500 #x7C) (mem-write 8 #x0501 #x01) (mem-write 8 #x0502 #x08) (mem-write 8 #x0503 #x3B)
    ;; Vectors
    (mem-write 8 +vec-reset+ #x04) (mem-write 8 (+ +vec-reset+ 1) #x00)
    (mem-write 8 +vec-irq+   #x05) (mem-write 8 (+ +vec-irq+ 1)   #x00)
    (m6800-reset cpu)
    (m6800-run cpu 24)
    (setf (m6800-irq cpu) 1)
    (m6800-step cpu)
    (setf (m6800-irq cpu) 0)
    (m6800-run cpu 2)
    (host-write-string "daa ")   (host-write-hex (mem-read 8 #x0100) 2)
    (host-write-string " mul ")  (host-write-hex (m6800-rd16 #x0102) 4)
    (host-write-string " x ")    (host-write-hex (m6800-rd16 #x0104) 4)
    (host-write-string " asld ") (host-write-hex (m6800-rd16 #x0106) 4)
    (host-write-string " irq ")  (host-write-dec (mem-read 8 #x0108))
    (host-write-string " exc ")  (host-write-dec (m6800-exc cpu))
    (host-newline)))

#-ctil (main)
