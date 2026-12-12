;; our own AGC program (not of the flight software), assembled by AGC-ASSEMBLE at 4000 (fixed-fixed),
;; run from GOJAM until it reaches HALT (TCF HALT). Expected, worked by hand from [M9]'s rules:
;;   - a CCS loop with INDEX sums the table 5 7 11 13 into 0101: 44 (36)
;;   - a TC subroutine (RETURN): MP 6 x 7 into L, LXCH to 0103: 52 (42); DCA 0102 (0, 52), DV by 7
;;     into 0104: 6
;;   - 37777 + 37777 overflows: TS 0105 stores 37776, A becomes +1, the skip passes over TCF HALT,
;;     TS 0106 stores 1
;;   - TS 20 (CYR) of 3 is 40001; CA 20 reads it and re-edits; TS 0107 is 40001; WRITE 10 puts it out
(in-package :isa.agc)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *agc-prog-items*
    '((ca :n) (ts #o100) (ca :zero) (ts #o101)
      :loop
      (ccs #o100) (tcf :body) (tcf :done) (tcf :done) (tcf :done)
      :body
      (ts #o100) (index #o100) (ca :table) (ad #o101) (ts #o101) (tcf :loop)
      :done
      (tc :sub)
      (ca :posmax) (ad :posmax) (ts #o105) (tcf :halt) (ts #o106)
      (ca :three) (ts #o20) (ca #o20) (ts #o107) (extend) (write-ch #o10)
      :halt
      (tcf :halt)
      ;; the subroutine: Q holds the return
      :sub
      (ca :seven) (ts #o110) (ca :six) (extend) (mp :seven) (lxch #o103)
      (extend) (dca #o102) (extend) (dv #o110) (ts #o104)
      (tc 2)
      ;; the constants
      :n (:word 4) :zero (:word 0) :table (:word 5 7 11 13) :six (:word 6) :seven (:word 7)
      :posmax (:word #o37777) :three (:word 3))))

(defmacro agc-prog-consts ()
  (multiple-value-bind (words labels) (agc-assemble #o4000 *agc-prog-items*)
    `(progn
       (defconstant +prog-n+ ,(length words))
       (defconstant +prog-halt+ ,(cdr (assoc :halt labels)))
       (defparameter *prog* (make-array ,(length words) :element-type '(unsigned-byte 16)
                                                         :initial-contents ',words))
       (declaim (type (simple-array (unsigned-byte 16) (,(length words))) *prog*)))))

(agc-prog-consts)

(defvar *cpu* (make-agc))
(declaim (type agc *cpu*))

(defun write-octal (w)
  "W as five octal digits"
  (declare (type (unsigned-byte 16) w))
  (host-write-char 32)
  (let ((shift 12))
    (declare (type (signed-byte 8) shift))
    (loop
      (when (< shift 0) (return))
      (host-write-char (+ 48 (logand (ash w (- shift)) 7)))
      (setq shift (- shift 3)))))

(define-entry main "main" ()
  (let ((cpu *cpu*))
    (dotimes (i +prog-n+) (agc-poke cpu 0 (+ #o4000 i) (aref *prog* i)))
    (agc-reset cpu)
    (host-write-string "agc: ran ")
    (host-write-dec (agc-run cpu +prog-halt+ 10000))
    (host-write-string " steps, ")
    (host-write-dec (agc-mct cpu))
    (host-write-string " MCT; 0101, 0103..0107:")
    (write-octal (agc-peek cpu #o101))
    (let ((k #o103))
      (declare (type (unsigned-byte 16) k))
      (loop (when (> k #o107) (return)) (write-octal (agc-peek cpu k)) (setq k (+ k 1))))
    (host-write-string "; channel 10:")
    (write-octal (aref (agc-chan cpu) #o10))
    (host-newline))
  0)

;; ECL (the oracle of lower_agc) runs the entry here; ctil --eval runs it from run.lisp
#-ctil (main)
