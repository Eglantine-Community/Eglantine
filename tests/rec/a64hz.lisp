;;;; a64hz.lisp - what the A64 recompiler (src/rec/a64x86.lisp) takes from Horizon's kernel, for tests/rec/a64diff.lisp.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded after the A64 files and before src/rec, in place of
;;;; src/os/horizon/kernel: its package, OS-RUN (a thread's A64 code up
;;;; to an exception, a jump to 0 or MAX instructions) and OS-CODE-GONE (code
;;;; that went), as thread.lisp has them. The recompiler redefines OS-RUN to
;;;; run blocks, and OS-CODE-GONE to drop them.

(defpackage :os.horizon.kernel
  (:use :cl :core :isa.a64))

(in-package :os.horizon.kernel)

(declaim (notinline os-run))
(defun os-run (cpu max)
  (declare (type a64 cpu) (type (unsigned-byte 32) max))
  (a64-run cpu 0 max))

(declaim (notinline os-code-gone))
(defun os-code-gone (a size)
  (declare (type (unsigned-byte 64) a size) (ignorable a size))
  nil)
