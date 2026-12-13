;;;; ipclist.lisp - the IPC table's commands and raw sizes, for the test horizon_ipclist.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; One line for each command of the compile-time table (src/os/horizon/ipc/iface.lisp):
;;;; "INTERFACE<TAB>ID<TAB>NAME<TAB>IN<TAB>OUT", sorted, as tools/ipclist/ipclist.py --sizes prints them from
;;;; the Lisp files without Lisp (tests/os/horizon/ipclist.cmake compares the two).

(in-package :os.horizon.ipc)

(defmacro ipclist-lines ()
  (let ((lines nil))
    (dolist (f *ipc-ifaces*)
      (dolist (c (getf (second f) :commands))
        (push (format nil "~A	~D	~A	~D	~D" (first f) (first c) (third c) (getf (nthcdr 3 c) :in-size)
                      (getf (nthcdr 3 c) :out-size))
              lines)))
    `(progn ,@(mapcar (lambda (l) `(format t "~A~%" ,l)) (sort lines #'string<)))))

(ipclist-lines)
