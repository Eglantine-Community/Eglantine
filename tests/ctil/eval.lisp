;;;; eval.lisp - ctil in Lisp's evaluator (tools/ctil/src) against btil's ctil --eval
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; For each file of *EV-FILES* (tests/ctil/rdcmp.cmake loads their list before this file), this prints
;;;; what ctil --eval prints for it: what the file prints, then btil's message when the read or the
;;;; evaluation stops. It needs tests/ctil/read.lisp's messages of the reader, loaded before it.

(in-package :ctil)

(defvar *ev-files* nil)
(defvar *ev-start* nil "the files ctil --eval loads first: the prelude, then the symbols' file")

(defun evt-text (path)
  "PATH's bytes as the text to read"
  (ev-new-text)
  (with-open-file (s path :element-type '(unsigned-byte 8))
    (let* ((n (file-length s)) (b (make-array n :element-type '(unsigned-byte 8))))
      (read-sequence b s)
      (dotimes (i n) (rd-text-byte (aref b i))))))

(defun evt-file (path)
  "PATH evaluated, as ctil --eval evaluates it: after the start files, in COMMON-LISP-USER"
  (ev-reset)
  (let* ((paths (append *ev-start* (list path))) (r 0) (id 0))
    (dolist (p paths)
      (when (= r 0)
        (incf id)
        (when (= id (length paths)) (ev-user-package))
        (evt-text p)
        (setq r (ev-load id))))
    (let* ((n (pr-length)) (start (if (= r 2) (ev-err-start) n)))
      (dotimes (j start) (write-char (code-char (pr-out-byte j))))
      (cond ((= r 1)
             (format t "ctil: ~A:~D: read error: ~A~%" (nth (1- id) paths) (rd-fail-line)
                     (rdt-message (rd-failed) (rd-fail-arg) (rd-fail-arg2))))
            ((= r 2)
             (format t "ctil: ")
             (when (/= (ev-err-line) 0) (format t "~A:~D: " (nth (1- (ev-err-file)) paths) (ev-err-line)))
             (loop for j from start below n do (write-char (code-char (pr-out-byte j))))
             (terpri))))))

(dolist (f *ev-files*) (evt-file f))
