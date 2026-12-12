;; the F8 as a guest: our own program, assembled from the description (src/isa/f8/asm.lisp), run on each
;; model by M-run. The same file is evaluated (f8_prog: ctil --eval, run.lisp calls main) and lowered to C
;; (lower_f8): both must print the same.
;;
;; The program (ours):
;;   - a subroutine (PI, POP) multiplies H'1D' by H'2B' with shifts and adds in the scratchpad: 29 x 43 =
;;     1247 = H'04DF', stored at H'0800' and H'0801' (DCI, ST)
;;   - a decimal add 47 + 38 = 85 (AI H'66', ASD), stored at H'0802'
;;   - XDC between two buffers: on f3853 the second ST goes to H'0900', on f3851 (no DC1) to H'0803'
(in-package :isa.f8)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *f8-prog-items*
    '((dci #x0900) (xdc)                    ; DC1 = 0900 (f3853)
      (dci #x0800)
      (pi-aaaa :mul)
      (lr-a-r 3) (st) (lr-a-r 4) (st)       ; the high byte first
      (li #x47) (ai #x66) (lr-r-a 6) (li #x38) (asd 6) (st)
      (xdc) (li #xEE) (st)
      (jmp :halt)
      ;; multiply r2 (multiplier) by r1:r0 (multiplicand), product in r3:r4
      :mul
      (li #x1D) (lr-r-a 0) (lis 0) (lr-r-a 1) (lr-r-a 3) (lr-r-a 4)
      (li #x2B) (lr-r-a 2) (lis 8) (lr-r-a 5)
      :loop
      (lr-a-r 2) (ni 1) (bt 4 :skip)
      (lr-a-r 4) (as 0) (lr-r-a 4) (lr-a-r 3) (lnk) (as 1) (lr-r-a 3)
      :skip
      (lr-a-r 2) (sr1) (lr-r-a 2)
      (lr-a-r 0) (as 0) (lr-r-a 0) (lr-a-r 1) (lnk) (as 1) (lr-r-a 1)
      (ds 5) (bf 4 :loop)
      (pop-pc)
      :halt
      (nop))))

(defmacro f8-prog-consts ()
  (multiple-value-bind (bytes labels) (f8-assemble #x0100 *f8-prog-items*)
    `(progn
       (defconstant +prog-n+ ,(length bytes))
       (defconstant +prog-halt+ ,(cdr (assoc :halt labels)))
       (defparameter *prog* (make-array ,(length bytes) :element-type '(unsigned-byte 8)
                                                         :initial-contents ',bytes))
       (declaim (type (simple-array (unsigned-byte 8) (,(length bytes))) *prog*)))))
(f8-prog-consts)

(defvar *cpu* (make-f8))
(declaim (type f8 *cpu*))

(defun show (cpu addr)
  (declare (type f8 cpu) (type (unsigned-byte 16) addr))
  (host-write-string " ")
  (host-write-hex (f8-peek cpu addr) 2))

(defmacro run-on-models ()
  `(progn
     ,@(mapcar (lambda (m)
                 `(let ((cpu *cpu*))
                    (dotimes (i 16) (f8-poke cpu (+ #x0800 i) 0) (f8-poke cpu (+ #x0900 i) 0))
                    (dotimes (i +prog-n+) (f8-poke cpu (+ #x0100 i) (aref *prog* i)))
                    (,(f8-sym m 'reset) cpu)
                    (setf (f8-pc0 cpu) #x0100 (f8-npc cpu) #x0100)
                    (host-write-string ,(format nil "~(~A~): ran " m))
                    (host-write-dec (,(f8-sym m 'run) cpu +prog-halt+ 10000))
                    (host-write-string " steps, 0800..0803")
                    (show cpu #x0800) (show cpu #x0801) (show cpu #x0802) (show cpu #x0803)
                    (host-write-string ", 0900")
                    (show cpu #x0900)
                    (host-newline)))
               (f8-models))))

(define-entry main "main" ()
  (run-on-models)
  0)

;; ECL (the oracle of lower_f8) runs the entry here; ctil --eval runs it from run.lisp
#-ctil (main)
