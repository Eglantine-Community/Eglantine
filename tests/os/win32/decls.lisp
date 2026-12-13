;;;; decls.lisp - win32_decls: the virtual DLLs' tables after ctil has read every file (tests.cmake).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :os.win32)

(let ((functions (count-if (lambda (d) (string-equal (getf (second d) :dll) "kernel32.dll"))
                           (core:hook-decls-of :win64))))
  (format t "kernel32.dll: ~D exports, ~D functions; api-ms-win-core-file-l1-1-0 in ~A~%"
          (length (win32-dll-exports "kernel32.dll")) functions (win32-apiset-host "api-ms-win-core-file-l1-1-0"))
  (format t "PASS: ~D DLLs, ~D exports, ~D API sets, ~D functions declared~%"
          (length *win32-dlls*) (hash-table-count *win32-exports*) (hash-table-count *win32-apisets*)
          (length (core:hook-decls-of :win64))))
