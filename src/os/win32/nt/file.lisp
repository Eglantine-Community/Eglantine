;;;; file.lisp - the files: NT paths on the host, the file objects, their I/O.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A placeholder: the system calls of this area are to come (README.md, "The Unix boundary").

(in-package :os.win32)

(defun file-release (payload) (declare (type u32 payload) (ignorable payload)) nil)

(defun file-host-path (payload dst)
  "the host path of the file object PAYLOAD written at DST -> its length, 0 when none"
  (declare (type u32 payload dst) (ignorable payload dst))
  0)
