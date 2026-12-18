;;;; sysinfo.lisp - the system, process, thread and token information, the time, KUSER_SHARED_DATA.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A placeholder: the system calls of this area are to come (README.md, "The Unix boundary").

(in-package :os.win32)

(defun kuser-init ()
  "KUSER_SHARED_DATA filled (its system call fields are syscall.lisp's)"
  nil)
