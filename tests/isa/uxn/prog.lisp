;; Uxn as a guest: programs of ours assembled at transpile time (src/isa/uxn/asm.lisp), run by the
;; interpreter (uxn-eval). The same file is evaluated (uxn_prog: ctil --eval, run.lisp calling main)
;; and lowered to C (lower_uxn): both must print the same. The device hook writes port #18
;; (Varvara's Console/write, [VARVARA]) to the output, as a machine does.
;;
;;   hello  a string printed by a loop over its bytes: LDAk, a JCI on the byte, INC2
;;   fib    the Fibonacci numbers below 1000 as 4 hex digits each: shorts, a subroutine (JSR2,
;;          JMP2r), the return stack (STH2, STH2r), SFT, DIV, a byte compare
;;   sieve  the primes below 100 by Eratosthenes' sieve in the zero page: STZ, LDZ, MUL, a nested loop
(in-package :isa.uxn)

(defun uxn-device-out (cpu port)
  (declare (type uxn cpu) (type (unsigned-byte 8) port) (ignore cpu))
  (when (= port #x18) (host-write-char (uxn-dev8 #x18)))
  nil)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *uxn-lib* "
@print-hex ( short* -- ) SWP print-byte
@print-byte ( byte -- ) DUP #04 SFT print-digit
@print-digit ( byte -- ) #0f AND DUP #09 GTH #27 MUL ADD LIT \"0 ADD #18 DEO JMP2r
@print-str ( str* -- ) &l LDAk DUP ?{ POP POP2 JMP2r } #18 DEO INC2 !&l
@print-dec ( byte -- ) DUP #0a DIV DUP ?{ POP !&d } print-dec &d #0a DIVk MUL SUB LIT \"0 ADD #18 DEO JMP2r
")
  (defun rom-of (text)
    (let ((r (uxn-assemble (concatenate 'string text *uxn-lib*))))
      (make-array (length r) :element-type '(unsigned-byte 8) :initial-contents (coerce r 'list)))))

(defmacro defrom (name text)
  (let ((r (rom-of text)))
    `(progn (defparameter ,name ,r)
            (declaim (type (simple-array (unsigned-byte 8) (,(length r))) ,name)))))

(defrom *hello* "|100 ;msg print-str BRK @msg \"Hello, 20 \"Uxn! 0a 00")
(defrom *fib* "|100 #0000 #0001
  &l OVR2 print-hex #20 #18 DEO
     SWP2 OVR2 ADD2 DUP2 #03e8 LTH2 ?&l
  POP2 POP2 #0a #18 DEO BRK")
(defrom *sieve* "|100
  #02 &i DUP DUP MUL #64 LTH ?{ POP !&out }
    DUP LDZ ?{ DUP DUP MUL &j DUP #01 SWP STZ OVR ADD DUP #64 LTH ?&j POP }
    INC !&i
  &out #02 &p DUP LDZ ?{ DUP print-dec #20 #18 DEO } INC DUP #64 LTH ?&p POP
  #0a #18 DEO BRK")

(defvar *cpu* (make-uxn))
(declaim (type uxn *cpu*))

(defmacro run-rom (name rom)
  `(progn
     (host-write-string ,name) (host-newline)
     (uxn-reset *cpu*)
     (dotimes (i #x10000) (uxn-set-ram8 i 0))
     (dotimes (i (length ,rom)) (uxn-set-ram8 (+ #x100 i) (aref ,rom i)))
     (let ((n (uxn-eval *cpu* #x100 1000000)))
       (host-write-string "  ran ") (host-write-dec n)
       (host-write-string " wsp ") (host-write-dec (uxn-wsp *cpu*))
       (host-write-string " rsp ") (host-write-dec (uxn-rsp *cpu*))
       (host-newline))))

(define-entry main "main" ()
  (run-rom "hello" *hello*)
  (run-rom "fib" *fib*)
  (run-rom "sieve" *sieve*)
  0)
