;;;; low.lisp - Sony SPC700 lowered to C99: MUL, DIV, 16-bit ADDW, bit ops & DBNZ.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.spc700)

(declaim (type spc700 *test-cpu*))
(defparameter *test-cpu* (make-spc700))

(declaim (type (simple-array u8 (48)) *spc-prog*))
(defparameter *spc-prog*
  (make-array 48 :element-type 'u8 :initial-contents
    '(;; 0200h: MOV Y,#13h; MOV A,#17h; MUL YA -> 01B5h; MOVW $10,YA
      #x8D #x13 #xE8 #x17 #xCF #xDA #x10
      ;; MOV X,#0Ah; DIV YA,X -> A=2Bh, Y=07h; MOVW $12,YA
      #xCD #x0A #x9E #xDA #x12
      ;; MOV $14,#F0h; MOV $15,#00h; MOVW YA,$10; ADDW YA,$14 -> 02A5h; MOVW $16,YA
      #x8F #xF0 #x14 #x8F #x00 #x15 #xBA #x10 #x7A #x14 #xDA #x16
      ;; SET1 $20.5; MOV A,#3Ah; XCN A -> A3h; MOV $24,A
      #xA2 #x20 #xE8 #x3A #x9F #xC4 #x24
      ;; MOV X,#40h; MOV Y,#04h; MOV A,#77h; loop: MOV (X)+,A; DBNZ Y,loop(-3=FDh); STOP
      #xCD #x40 #x8D #x04 #xE8 #x77 #xAF #xFE #xFD #xFF
      0 0 0 0 0 0 0)))

(define-entry main "main" ()
  (let ((cpu *test-cpu*))
    (declare (type spc700 cpu))
    (dotimes (i #x0400) (mem-write 8 i 0))
    (dotimes (i 48) (mem-write 8 (+ #x0200 i) (aref *spc-prog* i)))
    (mem-write 8 +vec-reset+ #x00)
    (mem-write 8 (+ +vec-reset+ 1) #x02)
    (spc700-reset cpu)
    (spc700-run cpu 80)
    (host-write-string "mul ")  (host-write-hex (spc-rd16 #x10) 4)
    (host-write-string " div ") (host-write-hex (spc-rd16 #x12) 4)
    (host-write-string " addw ") (host-write-hex (spc-rd16 #x16) 4)
    (host-write-string " set1 ") (host-write-hex (mem-read 8 #x20) 2)
    (host-write-string " xcn ") (host-write-hex (mem-read 8 #x24) 2)
    (host-write-string " fill ") (host-write-hex (mem-read 8 #x43) 2)
    (host-write-string " exc ") (host-write-dec (spc700-exc cpu))
    (host-newline)))

#-ctil (main)
