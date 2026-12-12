;;;; low.lisp - Signetics 2650 lowered to C99: banking, DAR, indexed loop, call & IRQ.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.s2650)

(declaim (type s2650 *test-cpu*))
(defparameter *test-cpu* (make-s2650))

(declaim (type (simple-array u8 (48)) *s2650-prog*))
(defparameter *s2650-prog*
  (make-array 48 :element-type 'u8 :initial-contents
    '(;; 0000h: LODI,0 19h; ADDI,0 66h; ADDI,0 28h; DAR,0; STRA,0 0200h
      #x04 #x19 #x84 #x66 #x84 #x28 #x94 #xCC #x02 #x00
      ;; Bank test: LODI,1 11h; PPSL 10h; LODI,1 22h; STRA,1 0201h; CPSL 10h; STRA,1 0202h
      #x05 #x11 #x77 #x10 #x05 #x22 #xCD #x02 #x01 #x75 #x10 #xCD #x02 #x02
      ;; Indexed fill: LODI,1 0; LODI,2 4; LODI,0 5Ah; loop(24): STRA,1 0300h,+R1; BDRR,2 -5(7Bh)
      #x05 #x00 #x06 #x04 #x04 #x5A #xCD #x23 #x00 #xFA #x7B
      ;; BSTA,3 0050h; CPSU 20h; HALT; LODI,3 AAh; STRA,3 0204h; HALT
      #x3F #x00 #x50 #x74 #x20 #x40 #x07 #xAA #xCF #x02 #x04 #x40
      0)))

(define-entry main "main" ()
  (let ((cpu *test-cpu*))
    (declare (type s2650 cpu))
    (dotimes (i #x0400) (mem-write 8 i 0))
    (dotimes (i 48) (mem-write 8 i (aref *s2650-prog* i)))
    ;; Subroutine at 0050h: LODI,0 EEh; STRA,0 0203h; RETC,3
    (mem-write 8 #x50 #x04) (mem-write 8 #x51 #xEE)
    (mem-write 8 #x52 #xCC) (mem-write 8 #x53 #x02) (mem-write 8 #x54 #x03)
    (mem-write 8 #x55 #x17)
    ;; ISR at 0038h: LODI,0 77h; STRA,0 0205h; RETE,3
    (mem-write 8 #x38 #x04) (mem-write 8 #x39 #x77)
    (mem-write 8 #x3A #xCC) (mem-write 8 #x3B #x02) (mem-write 8 #x3C #x05)
    (mem-write 8 #x3D #x37)
    (s2650-reset cpu)
    (s2650-run cpu 64)
    (s2650-raise-irq cpu #x38)
    (s2650-step cpu)
    (s2650-run cpu 16)
    (host-write-string "dar ") (host-write-hex (mem-read 8 #x0200) 2)
    (host-write-string " b1 ") (host-write-hex (mem-read 8 #x0201) 2)
    (host-write-string " b0 ") (host-write-hex (mem-read 8 #x0202) 2)
    (host-write-string " fill ") (host-write-hex (mem-read 8 #x0304) 2)
    (host-write-string " sub ") (host-write-hex (mem-read 8 #x0203) 2)
    (host-write-string " irq ") (host-write-hex (mem-read 8 #x0205) 2)
    (host-write-string " post ") (host-write-hex (mem-read 8 #x0204) 2)
    (host-write-string " exc ") (host-write-dec (s2650-exc cpu))
    (host-newline)))

#-ctil (main)
