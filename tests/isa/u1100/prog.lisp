;;;; prog.lisp - UNIVAC 1100: our program, F(30) by a JMGI loop, assembled and written by the run-time encoders.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; At 01000:  LX X1,02002        X1 = 777776 000035: Xi -1, Xm 29
;;;;   loop     LA A0,02000        A0 = a
;;;;            AA A0,02001        A0 = a + b
;;;;            LA A1,02001        A1 = b
;;;;            SA A1,02000        a = b
;;;;            SA A0,02001        b = a + b
;;;;            JMGI X1,loop       30 times through the loop
;;;;            HJ 01007           the halt: the exception :halt
;;;; Data: 02000 a = 0, 02001 b = 1. F(30) = 832040 = 03127050 at 02000.
;;;; The program runs on each model of the build two times: from the words
;;;; of the assembler (at transpile time), then from the words that the
;;;; host role's encoders (enc.lisp) write at run time.

(in-package :isa.u1100)

(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; (name f j a x u): j nil for a code of f alone, then the instruction's own j is 0
  (defparameter *fib-items*
    '((lx #o27 nil 1 0 #o2002) (la #o10 nil 0 0 #o2000) (aa #o14 nil 0 0 #o2001) (la #o10 nil 1 0 #o2001)
      (sa #o01 nil 1 0 #o2000) (sa #o01 nil 0 0 #o2001) (jmgi #o74 #o12 1 0 #o1001) (hj #o74 5 0 0 #o1007)))

  (defun u11-assemble (item)
    (destructuring-bind (name f j a x u) item
      (declare (ignore name))
      (logior (ash f 30) (ash (or j 0) 26) (ash a 22) (ash x 18) u)))

  (defparameter *fib-words* (mapcar #'u11-assemble *fib-items*))

  (defun u11-emit-form (isa item at)
    "ITEM as a call of ISA's run-time encoder, stored at AT"
    (destructuring-bind (name f j a x u) item
      (declare (ignore f))
      (let ((vals (list :j (or j 0) :a a :x x :h 0 :i 0 :u u)))
        `(u1100-emit cpu ,at (,(u1100-encoder-name isa name)
                              ,@(mapcar (lambda (fl) (getf vals (intern (symbol-name (first fl)) :keyword)))
                                        (insn-fields (find-insn isa name)))))))))

(defmacro fib-n () (length *fib-words*))
(defparameter *fib* (make-array (fib-n) :element-type '(unsigned-byte 64) :initial-contents *fib-words*))
(declaim (type (simple-array (unsigned-byte 64) (#.(length *fib-words*))) *fib*))

(defmacro fib-emit (isa)
  "-> the words that ISA's encoders wrote (8 when none was refused)"
  `(+ ,@(loop for i in *fib-items* for k from #o1000 collect (u11-emit-form isa i k))))

(defvar *cpu* (make-u1100))
(declaim (type u1100 *cpu*))

(defun fib-data (cpu)
  (declare (type u1100 cpu))
  (dotimes (i 128) (setf (aref (u1100-cr cpu) i) 0))
  (u1100-set-word cpu #o2000 0) (u1100-set-word cpu #o2001 1) (u1100-set-word cpu #o2002 #o777776000035)
  (setf (u1100-pc cpu) #o1000 (u1100-exc cpu) 0 (u1100-psr cpu) 0)
  nil)

(defun fib-report (cpu n)
  (declare (type u1100 cpu) (type (unsigned-byte 32) n))
  (host-write-dec n)
  (host-write-string (if (= (u1100-exc cpu) +exc-halt+) ", halt" ", no halt"))
  (host-write-string ", (02000) ")
  (host-write-dec (u1100-word cpu #o2000))
  (host-newline)
  nil)

(defmacro run-on-models ()
  `(progn
     ,@(mapcar (lambda (m)
                 (let ((isa (u1100-model-isa m)))
                   `(let ((cpu *cpu*))
                      (fib-data cpu)
                      (dotimes (i (fib-n)) (u1100-set-word cpu (+ #o1000 i) (aref *fib* i)))
                      (host-write-string ,(format nil "~(~A~): ran " m))
                      (fib-report cpu (,(u1100-sym isa "RUN") cpu 10000))
                      ;; the host role: the encoders write the program again
                      (fib-data cpu)
                      (dotimes (i (fib-n)) (u1100-set-word cpu (+ #o1000 i) 0))
                      (let ((n (fib-emit ,isa)) (same 1))
                        (declare (type (unsigned-byte 8) same))
                        (dotimes (i (fib-n))
                          (unless (= (u1100-word cpu (+ #o1000 i)) (aref *fib* i)) (setq same 0)))
                        (host-write-string ,(format nil "~(~A~) encoders: " m))
                        (host-write-dec n)
                        (host-write-string (if (= same 1) " words, the same code, ran " " words, code differs, ran "))
                        (fib-report cpu (,(u1100-sym isa "RUN") cpu 10000))))))
               (u1100-models))))

(define-entry main "main" ()
  (run-on-models)
  0)
