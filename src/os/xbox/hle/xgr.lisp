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
  (setq *xgr-initialised* 0 *app-notify-next* #xA9900001)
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

;;; The same start and end the title's SDK library makes: InitializeApiImpl, with the build and the revision of
;;; the GDK it was made with (and flags, and options: neither is read), is XGameRuntimeInitialize
;;; [BLACKWALL2] (xgameruntime_shim.cpp).
(defxhle "xgameruntime.dll" "InitializeApiImpl"
  (setq *xgr-initialised* 1)
  0)

(defxhle "xgameruntime.dll" "InitializeApiImplEx"
  (setq *xgr-initialised* 1)
  0)

(defxhle "xgameruntime.dll" "InitializeApiImplEx2"
  (setq *xgr-initialised* 1)
  0)

(defxhle "xgameruntime.dll" "UninitializeApiImpl"
  (setq *xgr-initialised* 0)
  0)

;; XErrorReport: the error and its message are said, nothing else is done
(defxhle "xgameruntime.dll" "XErrorReport"
  (progn
    (say 1 "xgr: XErrorReport " (hex (wrap 32 hr) 8) " "
         (text (wrap 32 msg) (if (= msg 0) 0 (cstr-len (wrap 32 msg) 256))))
    0))

;;; The app state notifications (the PLM's suspend, resume and constrain): a registration is a token from
;;; A9900001h up, shared by the two kinds; a null routine or a null out pointer is ERROR_INVALID_PARAMETER
;;; (87); the routine is never called, as no state change is made [BLACKWALL2].
(declaim (type u64 *app-notify-next*))
(defparameter *app-notify-next* #xA9900001)

(defun app-notify-register (routine registration)
  (declare (type u64 routine registration))
  (if (or (= routine 0) (= registration 0))
      87
      (progn (mem-write 64 registration *app-notify-next* :le)
             (setq *app-notify-next* (+ *app-notify-next* 1))
             0)))

(defxhle "xgameruntime.dll" "RegisterAppStateChangeNotification"
  (app-notify-register routine registration))

(defxhle "xgameruntime.dll" "RegisterAppConstrainedChangeNotification"
  (app-notify-register routine registration))

(defxhle "xgameruntime.dll" "UnregisterAppStateChangeNotification"
  0)

(defxhle "xgameruntime.dll" "UnregisterAppConstrainedChangeNotification"
  0)

(defxhle "xgameruntime.dll" "XGameRuntimeIsFeatureAvailable"
  (if (= is-available 0)
      +e-pointer+
      (progn (mem-write 8 is-available (if (<= feature 6) 1 0)) 0)))
