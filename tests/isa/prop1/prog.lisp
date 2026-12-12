;; our own Propeller 1 program, assembled by PROP1-ASSEMBLE, put in the hub at $0000 and booted into cog 0
;; (PAR $40). Expected, worked by hand from [P1MAN]'s rules:
;;   - a DJNZ loop sums 10 + 9 + ... + 1 into SUM: 37 (55)
;;   - the sum to the hub at PAR + 4 with WRLONG, read back with RDLONG into BACK: 37
;;   - AND #$FF of 37 with WC: C = the parity of 37 (3 bits: 1); MUXC $F0 into FLAGS: F0
;;   - a subroutine (JMPRET / JMP) doubles SUM with SHL: 6E
(in-package :isa.prop1)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *prop1-prog-items*
    '((mov :n (:imm 10))
      :loop
      (add :sum :n) (djnz :n (:imm :loop))
      (mov :addr #x1F0) (add :addr (:imm 4)) (wrlong :sum :addr) (rdlong :back :addr)
      (mov :tmp :sum) (and :tmp (:imm #xFF) :wc) (muxc :flags (:imm #xF0))
      (jmpret :dbl-ret (:imm :dbl))
      :halt (jmp (:imm :halt))
      :dbl (shl :sum (:imm 1))
      :dbl-ret (jmp (:imm 0))
      :n (:long 0) :sum (:long 0) :addr (:long 0) :back (:long 0) :tmp (:long 0) :flags (:long 0))))

(defmacro prop1-prog-consts ()
  (multiple-value-bind (longs labels) (prop1-assemble 0 *prop1-prog-items*)
    `(progn
       (defconstant +prog-n+ ,(length longs))
       (defconstant +prog-halt+ ,(cdr (assoc :halt labels)))
       (defconstant +prog-sum+ ,(cdr (assoc :sum labels)))
       (defconstant +prog-back+ ,(cdr (assoc :back labels)))
       (defconstant +prog-flags+ ,(cdr (assoc :flags labels)))
       (defparameter *prog* (make-array ,(length longs) :element-type '(unsigned-byte 32)
                                                        :initial-contents ',longs))
       (declaim (type (simple-array (unsigned-byte 32) (,(length longs))) *prog*)))))

(prop1-prog-consts)

(defvar *cpu* (make-prop1))
(declaim (type prop1 *cpu*))

(define-entry main "main" ()
  (let* ((cpu *cpu*) (mem (prop1-hub-mem (prop1-hub cpu))))
    (dotimes (i +prog-n+)
      (let ((w (aref *prog* i)))
        (dotimes (k 4) (setf (aref mem (+ (* 4 i) k)) (ldb (byte 8 (* 8 k)) w)))))
    (prop1-boot cpu 0 #x40)
    (host-write-string "prop1: ran ")
    (host-write-dec (prop1-run cpu +prog-halt+ 1000))
    (host-write-string " steps, ")
    (host-write-dec (prop1-cnt cpu))
    (host-write-string " clocks; sum ")
    (host-write-hex (aref (prop1-ram cpu) +prog-sum+) 8)
    (host-write-string " back ")
    (host-write-hex (aref (prop1-ram cpu) +prog-back+) 8)
    (host-write-string " flags ")
    (host-write-hex (aref (prop1-ram cpu) +prog-flags+) 8)
    (host-write-string " hub[44] ")
    (host-write-hex (aref mem #x44) 2)
    (host-newline))
  0)

;; ECL (the oracle of lower_prop1) runs the entry here; ctil --eval runs it from run.lisp
#-ctil (main)
