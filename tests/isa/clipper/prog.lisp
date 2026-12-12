;; our own CLIPPER program, assembled by CLIPPER-ASSEMBLE at 1000 and run until HALT. Expected, worked by
;; hand from [IS85]'s rules and IEEE 754:
;;   - a loop sums the words 3 5 7 11 13 of TABLE into R2: 27 (39)
;;   - a subroutine (CALL, RET on R15) multiplies R2 by 3 and divides by 4 (signed): 1D (29), kept in R9
;;   - CMPC of "CLIP" (R1) and "CLAP" (R2): R0 = 2 bytes left, the flags of 'A' - 'I': C and N (9)
;;   - doubles: 1.5 * 4.0 + 0.25 = 6.25, stored at RESULT (4019000000000000), then CNVTDW: 6
(in-package :isa.clipper)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *clipper-prog-items*
    '((loadi #x7000 15) (loada-pc32 (:rel :table) 1) (loadq 5 3) (loadq 0 2)
      :loop
      (loadw 1 4) (addw 4 2) (addq 4 1) (subq 1 3) (b-pc16 (:rel :loop) 6)  ; bcne
      (call-pc32 (:rel :sub) 15)
      (movw 2 9) (loada-pc32 (:rel :s1) 1) (loada-pc32 (:rel :s2) 2) (loadq 4 0) (cmpc)
      (movpw 0 10)
      (loadd-pc32 (:rel :one-half) 1) (loadd-pc32 (:rel :four) 2) (loadd-pc32 (:rel :quarter) 3)
      (muld 2 1) (addd 3 1) (stord-pc32 (:rel :result) 1) (cnvtdw 1 11)
      (b-pc16 (:rel :halt) 0)
      :sub
      (movw 2 7) (addw 7 2) (addw 7 2) (loadq 4 8) (divw 8 2) (ret 15)
      :halt (noop 0)
      :table (:word 3 5 7 11 13)
      :s1 (:parcel #x4c43 #x5049) :s2 (:parcel #x4c43 #x5041)
      :one-half (:word 0 #x3FF80000) :four (:word 0 #x40100000) :quarter (:word 0 #x3FD00000)
      :result (:word 0 0))))

(defmacro clipper-prog-consts ()
  (multiple-value-bind (ps labels) (clipper-assemble #x1000 *clipper-prog-items*)
    `(progn
       (defconstant +prog-n+ ,(length ps))
       (defconstant +prog-halt+ ,(cdr (assoc :halt labels)))
       (defconstant +prog-result+ ,(cdr (assoc :result labels)))
       (defparameter *prog* (make-array ,(length ps) :element-type '(unsigned-byte 16)
                                                     :initial-contents ',ps))
       (declaim (type (simple-array (unsigned-byte 16) (,(length ps))) *prog*)))))

(clipper-prog-consts)

(defvar *cpu* (make-clipper))
(declaim (type clipper *cpu*))

(define-entry main "main" ()
  (let ((cpu *cpu*))
    (with-isa (clipper)
      (dotimes (i +prog-n+) (set-mem 16 (+ #x1000 (* 2 i)) (aref *prog* i))))
    (setf (clipper-pc cpu) #x1000)
    (host-write-string "clipper: ran ")
    (host-write-dec (clipper-run cpu +prog-halt+ 1000))
    (host-write-string " steps; exc ")
    (host-write-dec (clipper-exc cpu))
    (host-write-string "; R9 ")
    (host-write-hex (aref (clipper-r cpu) 9) 8)
    (host-write-string " R0 ")
    (host-write-hex (aref (clipper-r cpu) 0) 8)
    (host-write-string " PSW after CMPC ")
    (host-write-hex (aref (clipper-r cpu) 10) 8)
    (host-write-string " result ")
    (host-write-hex (with-isa (clipper) (mem 64 +prog-result+)) 16)
    (host-write-string " R11 ")
    (host-write-hex (aref (clipper-r cpu) 11) 8)
    (host-newline))
  0)

;; ECL (the oracle of lower_clipper) runs the entry here; ctil --eval runs it from run.lisp
#-ctil (main)
