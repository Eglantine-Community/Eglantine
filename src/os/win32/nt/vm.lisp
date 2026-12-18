;;;; vm.lisp - the virtual memory and the sections of the process.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A placeholder: the system calls of this area are to come (README.md, "The Unix boundary").

(in-package :os.win32)

(defun vm-note-image (base size)
  "an image mapped at BASE (SIZE bytes) by the loader, known to NtQueryVirtualMemory"
  (declare (type u64 base size) (ignorable base size))
  nil)

(defun section-release (payload) (declare (type u32 payload) (ignorable payload)) nil)
