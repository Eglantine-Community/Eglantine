;;;; hookdecl.lisp - the HLE declarations' table, for the tests orbis_hookdecl, vita_hookdecl, xsx_hookdecl, ps1_hookdecl.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded after a machine's HLE area, so that ctil has read and expanded each of its declarations (a
;;;; malformed prototype stops the load). One line for each declaration of ABI :sysv-x86-64, :aapcs32, :win64 or :mips-o32 in
;;;; core's table (src/core/hook.lisp): "ABI<TAB>NAME<TAB>RET<TAB>TYPES<TAB>VIA<TAB>INSTALL", sorted, as
;;;; tools/ipclist/ipclist.py --hle prints the literal forms; hookdecl.cmake checks that each of the
;;;; collector's lines is here (the forms that macros make are only here).

(in-package :core)

(defmacro hookdecl-lines ()
  (let ((lines nil))
    (dolist (abi '(:sysv-x86-64 :aapcs32 :win64 :mips-o32))
      (dolist (d (hook-decls-of abi))
        (let ((p (second d)) (types ""))
          (dolist (a (getf p :args))
            (setq types (if (string= types "")
                            (format nil ":~A" (string-downcase (symbol-name (second a))))
                            (format nil "~A,:~A" types (string-downcase (symbol-name (second a)))))))
          (push (format nil ":~A	~A	:~A	~A	:~A	:~A" (string-downcase (symbol-name abi)) (first d)
                        (string-downcase (symbol-name (getf p :ret))) types
                        (string-downcase (symbol-name (getf p :via)))
                        (string-downcase (symbol-name (or (getf p :install) :thunk))))
                lines))))
    `(progn ,@(mapcar (lambda (l) `(format t "~A~%" ,l)) (remove-duplicates (sort lines #'string<) :test #'string=)))))

(hookdecl-lines)
