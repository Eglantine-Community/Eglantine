;;;; kalias.lisp - libkernel's second names on the PS5: each runs the function of its plain name.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The PS5's libkernel exports some POSIX functions a second time under NIDs of their own (fstat,
;;;; pwrite, inet_pton, getpeername, recvmsg, sendmsg below); each such NID runs the HLE function of the
;;;; plain name. AnyPS5's "_nid_postfix" names are NOT second names: they have the plain name's NID
;;;; (AnyPS5's nid_patcher), so the functions AnyPS5 gives with them are defined under the plain name.
;;;; (defhle-named lib "#NID" "name" ...) defines a function by its NID with NAME in the call log.

(in-package :os.orbis)

(defmacro defhle-alias (lib nid name)
  "LIB's export NID (\"#\" and eleven characters) runs the HLE function of NAME (its plain NID's, else
the one defhle-named gave that name)"
  (let ((base (or (find (compute-orbis-nid name) *hle-defs* :key #'hd-nid)
                  (find-if (lambda (h) (let ((n (hd-name h)))
                                         (and (stringp n) (>= (length n) (+ 2 (length name)))
                                              (string= (concatenate 'string name " #") (subseq n 0 (+ 2 (length name)))))))
                           *hle-defs*)))
        (d (register-hle lib nid nil)))
    (unless base (error "defhle-alias: no HLE function ~A" name))
    (setf (hd-name d) (format nil "~A ~A" name nid))
    `(defun ,(hd-sym d) (cpu)
       (declare (type isa.x86:x86 cpu))
       (,(hd-sym base) cpu))))

(defmacro defhle-aliases (lib &rest pairs)
  "defhle-alias of each (NID NAME) of PAIRS"
  `(progn ,@(mapcar (lambda (p) `(defhle-alias ,lib ,(first p) ,(second p))) pairs)))

(defmacro defhle-named (lib nid name &rest proto-and-body)
  "defhle of LIB's export NID, NAME its name in the call log; its prototype (a plist) or its params, then its body"
  (setf (hd-name (register-hle lib nid nil)) (format nil "~A ~A" name nid))
  `(defhle ,lib ,nid ,@proto-and-body))

(defmacro defposix-named (lib nid name params &body body)
  "defhle-named of a POSIX call: BODY's kernel result through posix-ret"
  `(defhle-named ,lib ,nid ,name ,params (posix-ret (progn ,@body))))

(defhle-aliases "libkernel"
  ("#az8ZP4xCtiI" "fstat")
  ("#btp08smQ0Ng" "pwrite")
  ("#z1ByGRxKLIo" "inet_pton")
  ("#dWWGe4uRhwo" "getpeername")
  ("#LvWuSJQCRxY" "recvmsg")
  ("#XkQldRHo3SE" "sendmsg"))
