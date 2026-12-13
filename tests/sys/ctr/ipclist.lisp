;;;; ipclist.lisp - the 3DS IPC table's commands and word counts, for the test ctr_ipclist.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; One line for each command declared with a prototype (src/sys/ctr/ipc/iface.lisp):
;;;; "INTERFACE<TAB>ID<TAB>NAME<TAB>NORMAL<TAB>TRANSLATE<TAB>REPLY-NORMAL<TAB>REPLY-TRANSLATE", sorted, as
;;;; tools/ipclist/ipclist.py --ctr-sizes prints them from the Lisp files without Lisp
;;;; (tests/os/horizon/ipclist.cmake compares the two).

(in-package :sys.ctr.hle)

(defmacro ctr-ipclist-lines ()
  (let ((lines nil))
    (dolist (f *ctr-ifaces*)
      (dolist (c (getf (second f) :commands))
        (let ((p (nthcdr 3 c)))
          (push (format nil "~A	~D	~A	~D	~D	~D	~D" (first f) (first c) (third c) (getf p :normal)
                        (getf p :translate) (getf p :reply-normal) (getf p :reply-translate))
                lines))))
    `(progn ,@(mapcar (lambda (l) `(format t "~A~%" ,l)) (sort lines #'string<)))))

(ctr-ipclist-lines)
