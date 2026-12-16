;;;; fileout.lisp - the files a test's evaluation makes, printed on stdout for the script that ran it to write
;;;; (tests/fileout.c, xspe_files_from_out in tests/caches.cmake): ctil's run cache keeps no run that opens a file
;;;; for writing, and keeps one that prints (docs/ctil.md, "The run cache"). A file is a line of its own,
;;;;   #xspe-file NAME HEX
;;;; NAME a file's name alone, HEX its bytes, two hex digits each. The scripts load this before the test's files.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(defun file-out-start (name)
  (fresh-line)
  (format t "#xspe-file ~A " name))

(defun file-out-words (name words)
  "the file NAME: WORDS (a sequence of 32-bit words), each little-endian"
  (file-out-start name)
  (map nil (lambda (w)
             (format t "~2,'0X~2,'0X~2,'0X~2,'0X" (ldb (byte 8 0) w) (ldb (byte 8 8) w) (ldb (byte 8 16) w)
                     (ldb (byte 8 24) w)))
       words)
  (terpri))

(defun file-out-bytes (name bytes &optional (end (length bytes)))
  "the file NAME: the first END of BYTES (a sequence of octets)"
  (file-out-start name)
  (dotimes (i end) (format t "~2,'0X" (elt bytes i)))
  (terpri))

(defun file-out-text (name text)
  "the file NAME: the characters of TEXT, one byte each"
  (file-out-start name)
  (loop for c across text do (format t "~2,'0X" (char-code c)))
  (terpri))
