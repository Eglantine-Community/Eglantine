;;;; settings.lisp - a program's entry takes the settings' options (src/core/setting.lisp): what it was given.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A program with no parse of its own (tests/core/settings.cmake): its entry hands --fs-root DIR, the option of
;;;; core's FS_ROOT, to the platform before its body runs, and leaves the other arguments to the program; an option
;;;; with no value ends it with status 2, its body not run. The body says what the platform holds.

(in-package :core)

(define-entry main "main" ()
  (if (= (host-setting-given "FS_ROOT") 0)
      (host-write-string "fs-root: none")
      (let ((k 0))
        (declare (type u32 k))
        (host-write-string "fs-root: ")
        (loop
          (let ((c (host-setting-byte "FS_ROOT" k)))
            (declare (type s32 c))
            (when (< c 0) (return))
            (host-write-char c)
            (setq k (+ k 1))))))
  (host-newline)
  nil)
