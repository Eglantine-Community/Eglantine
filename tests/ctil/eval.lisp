;;;; eval.lisp - ctil in Lisp's evaluator (tools/ctil/src) against btil's ctil --eval
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; For each file of *EV-FILES* (tests/ctil/rdcmp.cmake loads their list before this file), this prints
;;;; what ctil --eval prints for it: what the file prints, then btil's message when the read or the
;;;; evaluation stops. It needs tests/ctil/read.lisp's messages of the reader, loaded before it.

(in-package :ctil)

(defvar *ev-files* nil)

(defun evt-file (path)
  "PATH evaluated, as ctil --eval evaluates it"
  (ev-reset)
  (with-open-file (s path :element-type '(unsigned-byte 8))
    (let* ((n (file-length s)) (b (make-array n :element-type '(unsigned-byte 8))))
      (read-sequence b s)
      (dotimes (i n) (rd-text-byte (aref b i)))))
  (let* ((r (ev-load)) (n (pr-length)) (start (if (= r 2) (ev-err-start) n)))
    (dotimes (j start) (write-char (code-char (pr-out-byte j))))
    (cond ((= r 1)
           (format t "ctil: ~A:~D: read error: ~A~%" path (rd-fail-line)
                   (rdt-message (rd-failed) (rd-fail-arg) (rd-fail-arg2))))
          ((= r 2)
           (format t "ctil: ")
           (when (/= (ev-err-line) 0) (format t "~A:~D: " path (ev-err-line)))
           (loop for j from start below n do (write-char (code-char (pr-out-byte j))))
           (terpri)))))

(dolist (f *ev-files*) (evt-file f))
