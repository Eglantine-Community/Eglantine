;;;; prog.lisp - iAPX 432: our program, F(30) with the operand stack, assembled and written by the run-time writer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The data object (ENV 0, access index 1): a at 0, b at 4, n at 8.
;;;;   loop  ADD I a, b -> stk      the sum pushed
;;;;         MOV O b -> a
;;;;         MOV O stk -> b         the sum popped
;;;;         DEC I n -> n
;;;;         EQZ O n -> stk         a boolean pushed
;;;;         BR F stk, loop         popped; a branch while n is not 0
;;;;         BRK                    the breakpoint fault ends the run
;;;; a = 0, b = 1, n = 30: F(30) = 832040 in a. The program runs two times:
;;;; from the bytes of the assembler (at transpile time), then from the bits
;;;; that the host role's writer (enc.lisp) puts at run time.

(in-package :isa.i432)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *fib-items*
    '((:label loop)
      (add-i (:d 0 1 0) (:d 0 1 4) :s) (mov-o (:d 0 1 4) (:d 0 1 0)) (mov-o :s (:d 0 1 4))
      (dec-i (:d 0 1 8) (:d 0 1 8)) (eqz-o (:d 0 1 8) :s) (br-f :s (:rel loop)) (brk)))

  (defun i432-bytes (fields)
    "FIELDS as bytes, the first bit the low bit of the first byte"
    (let ((bits (loop for (v . k) in fields append (loop for i below k collect (ldb (byte 1 i) v)))))
      (loop for at from 0 below (length bits) by 8
            collect (loop for i below 8 for b = (nth (+ at i) bits) sum (if b (ash b i) 0)))))

  (defparameter *fib-bytes* (i432-bytes (i432-assemble *fib-items*))))

(defmacro fib-n () (length *fib-bytes*))
(defparameter *fib* (make-array (fib-n) :element-type '(unsigned-byte 8) :initial-contents *fib-bytes*))
(declaim (type (simple-array (unsigned-byte 8) (#.(length *fib-bytes*))) *fib*))

(defconstant +code+ #x1000)
(defconstant +data+ #x2000)

(defvar *cpu* (make-gdp))
(declaim (type gdp *cpu*))

(defun fib-setup (cpu)
  (declare (type gdp cpu))
  (setf (gdp-ibase cpu) +code+ (gdp-ilen cpu) 64 (gdp-stkbase cpu) #x3000 (gdp-stklen cpu) 32 (gdp-sp cpu) 0
        (gdp-ip cpu) 0 (gdp-exc cpu) 0)
  (setf (aref (gdp-ad-base cpu) 1) +data+ (aref (gdp-ad-len cpu) 1) 16)
  (i432-store +data+ 4 0) (i432-store (+ +data+ 4) 4 1) (i432-store (+ +data+ 8) 4 30)
  nil)

(defun fib-report (cpu n)
  (declare (type gdp cpu) (type (unsigned-byte 32) n))
  (host-write-dec n)
  (host-write-string (if (= (gdp-exc cpu) +exc-breakpoint+) ", breakpoint" ", no breakpoint"))
  (host-write-string ", a ")
  (host-write-dec (i432-load +data+ 4))
  (host-write-string ", sp ")
  (host-write-dec (gdp-sp cpu))
  (host-newline)
  nil)

(define-entry main "main" ()
  (let ((cpu *cpu*))
    (host-write-string "fib, ")
    (host-write-dec (fib-n))
    (host-write-string " bytes") (host-newline)
    (fib-setup cpu)
    (dotimes (i 64) (i432-store (+ +code+ i) 1 0))
    (dotimes (i (fib-n)) (i432-store (+ +code+ i) 1 (aref *fib* i)))
    (host-write-string "assembled: ran ")
    (fib-report cpu (i432-run cpu 10000))
    ;; the host role: the writer puts the same fields at run time
    (fib-setup cpu)
    (dotimes (i 64) (i432-store (+ +code+ i) 1 0))
    (let ((bits (i432-emit cpu *fib-items* 0)) (same 1))
      (declare (type (unsigned-byte 32) bits) (type (unsigned-byte 8) same))
      (dotimes (i (fib-n)) (unless (= (i432-load (+ +code+ i) 1) (aref *fib* i)) (setq same 0)))
      (host-write-string "written: ")
      (host-write-dec bits)
      (host-write-string (if (= same 1) " bits, the same code, ran " " bits, code differs, ran "))
      (fib-report cpu (i432-run cpu 10000))))
  0)
