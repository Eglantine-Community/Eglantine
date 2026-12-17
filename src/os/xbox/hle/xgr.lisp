;;;; xgr.lisp - XGameRuntime: the runtime's initialisation and its features (xgameruntime.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL] (xgameruntime_abi.h: XGameRuntimeInit.h's
;;;; functions, the XGameRuntimeFeature values 0-6, the HRESULTs; the
;;;; behaviour as its xgameruntime shim gives it):
;;;; - XGameRuntimeInitialize(): S_OK; the runtime is initialised (the
;;;;   process's task queue made). XGameRuntimeInitializeWithOptions(options)
;;;;   is the same, the options not read.
;;;; - XGameRuntimeUninitialize(): the runtime is not initialised.
;;;; - XGameRuntimeIsFeatureAvailable(feature, &available): E_POINTER
;;;;   (80004003h) when the pointer is null; the bool true for XTaskQueue 0,
;;;;   XAsync 1, XUser 2, XGameSave 3, XSystem 4, XMem 5, XThread 6, else
;;;;   false; S_OK.

(in-package :os.xbox)

(declaim (type u8 *xgr-initialised*))
(defparameter *xgr-initialised* 0)

(defun xgr-reset ()
  (setq *xgr-initialised* 0)
  nil)

(defxhle "xgameruntime.dll" "XGameRuntimeInitialize"
  (setq *xgr-initialised* 1)
  0)

(defxhle "xgameruntime.dll" "XGameRuntimeInitializeWithOptions"
  (setq *xgr-initialised* 1)
  0)

(defxhle "xgameruntime.dll" "XGameRuntimeUninitialize"
  (setq *xgr-initialised* 0)
  0)

(defxhle "xgameruntime.dll" "XGameRuntimeIsFeatureAvailable"
  (if (= is-available 0)
      +e-pointer+
      (progn (mem-write 8 is-available (if (<= feature 6) 1 0)) 0)))
