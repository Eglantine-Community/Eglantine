;;;; hooklay.lisp - core's AAPCS32 layout against the Vita NID table's places, for the test vita_hookdecl.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The table (src/sys/vita/gen/nid.lisp) holds each argument's place as tools/isagen/vnidgen.lisp laid it out; the typed
;;;; defvhle forms take theirs from core's HOOK-LAYOUT and HOOK-RET-PLACE (src/core/hook.lisp). Each function
;;;; of the table whose places the two give differently is a line "DIFFER name"; then one line with the count.

(in-package :sys.vita)

(defmacro hooklay-check ()
  (let ((differ nil) (n 0))
    (dolist (d *vnid-decls*)
      (destructuring-bind (nid name family ret ret-place args variadic) d
        (declare (ignore nid family))
        (let ((types (mapcar (lambda (a) (list (first a) (second a))) args)))
          (incf n)
          (unless (and (equal (hook-layout :aapcs32 types variadic) (mapcar #'third args))
                       (equal (hook-ret-place :aapcs32 ret variadic) ret-place))
            (push name differ)))))
    `(progn ,@(mapcar (lambda (x) `(format t "DIFFER ~A~%" ,x)) differ)
            (format t "layout: ~D functions, ~D differ~%" ,n ,(length differ)))))

(hooklay-check)
