;;;; sem.lisp - Sony SPC700 full-ISA, MUL/DIV, 16-bit YA, bit ops & branch tests.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.spc700)

(defparameter *fails* 0)
(defvar *cpu* (make-spc700))

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~4,'0X want ~4,'0X~%" name got want)))

(defun load-bytes (addr bytes)
  (let ((a addr))
    (dolist (b bytes)
      (mem-write 8 (logand a #xFFFF) b)
      (setq a (+ a 1)))))

(defun set-vec (addr target)
  (mem-write 8 addr (logand target #xFF))
  (mem-write 8 (+ addr 1) (logand (ash target -8) #xFF)))

(defun clear-ram ()
  (dotimes (i #x1000) (mem-write 8 i 0))
  (dotimes (i #x40) (mem-write 8 (+ #xFFC0 i) 0)))

(defun run-tests ()
  (clear-ram)
  (set-vec +vec-reset+ #x0200)
  ;; TCALL 2 vector at FFDE - 4 = FFDA -> 0400h
  (set-vec #xFFDA #x0400)
  (load-bytes #x0400
    (spc700-assemble
      '((mov-dp-imm #x30 #xAA)
        (ret))
      #x0400))

  (load-bytes #x0200
    (spc700-assemble
      '((mov-x :imm #xEF)
        (mov-sp-x)
        ;; 1. MUL YA: Y=13h (19), A=17h (23) -> YA = 437 = 01B5h
        (mov-y :imm #x13)
        (mov-a :imm #x17)
        (mul)
        (movw-st #x10)         ; [10..11] = B5 01
        ;; 2. DIV YA,X: 01B5h (437) / 0Ah (10) -> A=43 (2Bh), Y=7 (07h)
        (mov-x :imm #x0A)
        (div)
        (movw-st #x12)         ; [12..13] = 2B 07
        ;; 3. 16-bit ADDW / INCW / DECW / SUBW
        (mov-dp-imm #x14 #xF0)
        (mov-dp-imm #x15 #x00)
        (movw-ld #x10)         ; YA = 01B5h
        (addw #x14)            ; YA = 01B5h + 00F0h = 02A5h
        (movw-st #x16)
        (incw #x16)            ; [16..17] = 02A6h
        (decw #x16)            ; [16..17] = 02A5h
        ;; 4. SET1 / CLR1 / BBS / BBC
        (mov-dp-imm #x20 #x00)
        (set1 #x20 5)          ; [20] = 20h
        (bbs #x20 5 bit_ok)
        (mov-dp-imm #x21 #xFF)
        bit_ok
        (clr1 #x20 5)          ; [20] = 00h
        (bbc #x20 5 bit_ok2)
        (mov-dp-imm #x21 #xEE)
        bit_ok2
        (mov-dp-imm #x21 #x55)
        ;; 5. TSET1 / TCLR1 and 13-bit MOV1 / NOT1
        (mov-dp-imm #x22 #x0F)
        (mov-a :imm #xF0)
        (tset1 #x0022)         ; [22] = FFh
        (mov-a :imm #x03)
        (tclr1 #x0022)         ; [22] = FCh
        (setc)
        (mov1-m #x0023 3)      ; [23] = 08h
        (not1 #x0023 0)        ; [23] = 09h
        ;; 6. XCN A & DAA & DAS
        (mov-a :imm #x3A)
        (xcn)                  ; A = A3h
        (st-a :dp #x24)
        (clrc)
        (mov-a :imm #x19)
        (adc-a #x28)
        (daa)                  ; A = 47h
        (st-a :dp #x25)
        ;; 7. DBNZ Y loop + MOV (X)+,A: fill [40h..43h] with 77h
        (mov-x :imm #x40)
        (mov-y :imm 4)
        (mov-a :imm #x77)
        fill_loop
        (st-a :x+)
        (dbnz-y fill_loop)
        ;; 8. Direct Page P=1 test: write 0150h via dp=50h
        (setp)
        (mov-dp-imm #x50 #xC3)
        (clrp)
        ;; 9. TCALL 2
        (tcall 2)
        (stop))
      #x0200))

  (spc700-reset *cpu*)
  (spc700-run *cpu* 200)

  (chk "stopped"  (spc700-stopped *cpu*) 1)
  (chk "mul-ya"   (spc-rd16 #x10) #x01B5)
  (chk "div-q"    (mem-read 8 #x12) #x2B)
  (chk "div-r"    (mem-read 8 #x13) #x07)
  (chk "addw"     (spc-rd16 #x16) #x02A5)
  (chk "set-clr"  (mem-read 8 #x20) #x00)
  (chk "bbs-bbc"  (mem-read 8 #x21) #x55)
  (chk "tset-clr" (mem-read 8 #x22) #xFC)
  (chk "mov1-not" (mem-read 8 #x23) #x09)
  (chk "xcn"      (mem-read 8 #x24) #xA3)
  (chk "daa"      (mem-read 8 #x25) #x47)
  (chk "fill-40"  (mem-read 8 #x40) #x77)
  (chk "fill-43"  (mem-read 8 #x43) #x77)
  (chk "dp-p1"    (mem-read 8 #x0150) #xC3)
  (chk "tcall2"   (mem-read 8 #x30) #xAA)
  (chk "exc-0"    (spc700-exc *cpu*) 0)

  (format t "spc700_sem: ~D failures~%" *fails*)
  (when (> *fails* 0) (error "spc700_sem failed")))

(run-tests)
