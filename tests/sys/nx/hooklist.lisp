;;;; hooklist.lisp - the nn hooks' table, for the test nx_hooklist.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; One line for each declaration (src/os/horizon/nn/hook.lisp):
;;;; "SYMBOL<TAB>HANDLER<TAB>RET<TAB>ARGS<TAB>KEY<TAB>LO<TAB>HI<TAB>VIA", sorted, as tools/ipclist/ipclist.py --hooks
;;;; prints them from the Lisp files without Lisp (tests/os/horizon/ipclist.cmake compares the two).

(in-package :os.horizon.nn)

(defmacro hooklist-lines ()
  (let ((lines nil))
    (dolist (d (hook-decl-list))
      (let ((p (second d)))
        (push (format nil "~A	~A	:~A	~D	:~A	~D	~D	:~A" (first d) (string-downcase (symbol-name (getf p :handler)))
                      (string-downcase (symbol-name (getf p :ret))) (length (getf p :args))
                      (string-downcase (symbol-name (getf p :key))) (getf p :lo) (getf p :hi)
                      (string-downcase (symbol-name (getf p :via))))
              lines)))
    `(progn ,@(mapcar (lambda (l) `(format t "~A~%" ,l)) (sort lines #'string<)))))

(hooklist-lines)
