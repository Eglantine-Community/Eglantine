;;;; dispatch.lisp - the HLE's dispatch, made once every function of the console's DLLs is loaded.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The last file of the area (files.cmake): the HLE's state reset at a
;;;; boot (each body file's), then (define-xbox-dispatch) (hle.lisp): the
;;;; table's stubs, the keys, HLE-RESOLVE, HLE-CALL, HLE-NAME.

(in-package :os.xbox)

(defun hle-state-reset ()
  (xmem-reset)
  (xgr-reset)
  (xtask-reset)
  (xmemid-reset)
  (xsys-reset)
  (xuserx-reset)
  (xapi-reset)
  (xsave-reset)
  (xpack-reset)
  (xmisc-reset)
  (xsapi-reset)
  (xwinrt-reset)
  (apuhal-reset)
  (xaud2-reset)
  (xapush-reset)
  (xchad-reset)
  (xginput-reset)
  (xgxs-reset)
  (xcurl-reset)
  (xhttp-reset)
  (xdstor-reset)
  (xbink-reset)
  (xffx-reset)
  (xbvh-reset)
  (xd3d12-reset)
  (xd3r-reset)
  (xwnet-reset)
  (xwreg-reset)
  (xfile-reset)
  nil)

(defun hle-slice ()
  (xgr-pump)
  nil)

(defun hle-loaded ()
  (xmem-loaded)
  (xmemid-loaded)
  nil)

(define-xbox-dispatch)
