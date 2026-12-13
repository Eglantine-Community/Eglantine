;;;; run.lisp - helpers of the UNIVAC 1219 tests: a program at an address, steps, checks in octal.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.u1219)

(defvar *fails* 0)
(defvar *checks* 0)
(defvar *m* (make-u1219) "a state for the words of memory, which every state shares")

(defun want (what got expected)
  (incf *checks*)
  (let ((*print-pretty* nil))
    (format t "~44A ~{~O~^ ~}~:[  WRONG, want ~{~O~^ ~}~;~]~%" what got (equal got expected) expected))
  (unless (equal got expected) (incf *fails*)))

(defun clear-words (from n)
  (dotimes (i n) (u1219-set-word *m* (+ from i) 0)))

(defun fresh ()
  "a computer with the control memory (0 to 0177) and the test areas cleared"
  (clear-words 0 #o400)
  (clear-words #o1000 #o200)
  (clear-words #o7500 #o100)
  (make-u1219))

(defun run-at (cpu program &key (at #o1000) (steps 1))
  "PROGRAM assembled at AT, P there, STEPS steps -> CPU"
  (u1219-load cpu (u1219-assemble program at))
  (u1219-start cpu at)
  (dotimes (i steps) (u1219-step cpu))
  cpu)

(defun w (a) (u1219-word *m* a))
(defun set-w (a v) (u1219-set-word *m* a v))
(defun a36 (cpu) (logior (ash (u1219-au cpu) 18) (u1219-al cpu)))
(defun set-a36 (cpu v) (setf (u1219-au cpu) (ldb (byte 18 18) v) (u1219-al cpu) (ldb (byte 18 0) v)))
(defun des-bit (cpu bit) (if (= (logand (u1219-des cpu) bit) 0) 0 1))

(defun run-until (cpu pc max)
  "steps until P is PC, at most MAX -> the steps"
  (let ((n 0))
    (loop while (and (/= (u1219-pc cpu) pc) (< n max)) do (u1219-step cpu) (incf n))
    n))

(defmacro with-run ((cpu program &key (at #o1000) (steps 1)) setup &body checks)
  `(let ((,cpu (fresh)))
     (declare (ignorable ,cpu))
     ,@setup
     (run-at ,cpu ',program :at ,at :steps ,steps)
     ,@checks))

(defun summary () (format t "~D checks, ~D wrong~%" *checks* *fails*))
