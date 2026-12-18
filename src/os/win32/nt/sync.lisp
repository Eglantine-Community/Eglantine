;;;; sync.lisp - events, mutants, semaphores, timers, keyed events, completion ports and the waits.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A placeholder: the system calls of this area are to come (README.md, "The Unix boundary").

(in-package :os.win32)

(defun sync-release (kind payload) (declare (type u32 kind payload) (ignorable kind payload)) nil)
