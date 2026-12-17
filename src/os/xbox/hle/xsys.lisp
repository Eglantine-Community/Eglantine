;;;; xsys.lisp - XSystem, XPackage, XUser (offline), XThread: what the console says of itself (xgameruntime.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL] (xgameruntime_abi.h: the prototypes, XVersion's
;;;; four u16, XSystemAnalyticsInfo {osVersion, hostingOsVersion,
;;;; family[64], form[64]}, XSystemRuntimeInfo {runtimeVersion,
;;;; availableVersion}, the device types (types.h: XboxScarlettLockhart 6,
;;;; the Series S; XboxScarlettAnaconda 7, the Series X), the XUser enums;
;;;; the behaviour as its xgameruntime shim gives it):
;;;; - A string is copied whole with its NUL: the size it needs to *USED
;;;;   when USED is not null, E_NOT_SUFFICIENT_BUFFER (8007007Ah) for a null
;;;;   or small buffer. The sandbox of a retail console is "RETAIL".
;;;;   XSystemGetConsoleType is the device type; XSystemGetProcessHandle the
;;;;   process's pseudo handle (-1, GetCurrentProcess's) *(the value: from
;;;;   memory, [WIN32MEM]'s family of pages, unverified)*.
;;;; - XUser offline: one local user, signed in (state 0), an adult (age
;;;;   group 3), not a guest, its local id 1; XUserAddAsync gives it (a
;;;;   handle, counted); XUserAddResult waits and gives the handle; a null
;;;;   handle or pointer is E_INVALIDARG (XUserGetMaxUsers: E_POINTER, 16
;;;;   users); XUserFindUserByLocalId and ById find it (E_FAIL for another);
;;;;   XUserCheckPrivilege: every privilege, deny reason none; a change
;;;;   event never comes.
;;;; - XPackageGetUserLocale(size, locale): E_POINTER for a null buffer, the
;;;;   locale copied as above (no size out). XGameGetXboxTitleId(&id):
;;;;   E_POINTER for a null pointer.
;;;;
;;;; Ours, not the console's (a console's values are its own): the versions
;;;; 10.0.0.0, the family "Xbox" and form "Xbox Series X", the device id
;;;; "XSPE-DEVICE-0001", the console id "XSPE.CONSOLE.0001", the locale
;;;; "en-US", the user's xuid 0009000000000001h and gamertag "xspe", the
;;;; title id 58535045h ("XSPE"). The main thread's id is 1.

(in-package :os.xbox)

(defconstant +device-type+ +xbox-device-type+) ; profile.lisp: 7 Series X, 2 Xbox One
(defconstant +user-handle+ (+ +hobj-base+ #x3000))
(defconstant +user-xuid+ #x0009000000000001)
(defconstant +title-id+ #x58535045)
(defconstant +hle-op-user-add+ 1)

(declaim (type u32 *user-refs*))
(defparameter *user-refs* 0)

(defun xsys-reset ()
  (setq *user-refs* 0)
  nil)

;; the literal string S copied out with its NUL as the GDK's string results are -> an HRESULT
(defmacro string-out (s size dst used)
  (let ((n (+ (length s) 1)))
    `(progn
       (unless (= ,used 0) (mem-write 64 ,used ,n :le))
       (if (or (= ,dst 0) (< ,size ,n))
           +e-not-sufficient-buffer+
           (progn (put-literal ,dst ,s) (mem-write 8 (+ ,dst ,(length s)) 0) 0)))))

;;; ---- XSystem ---------------------------------------------------------------------------------

(defun put-version (a)
  "XVersion 10.0.0.0 at A"
  (declare (type u64 a))
  (mem-write 16 a 10 :le) (mem-write 16 (+ a 2) 0 :le) (mem-write 16 (+ a 4) 0 :le) (mem-write 16 (+ a 6) 0 :le)
  nil)

(defxhle "xgameruntime.dll" "XSystemGetDeviceType" +device-type+)

(defxhle "xgameruntime.dll" "XSystemGetConsoleType" +device-type+)

(defmacro put-xbox-form (dst)
  `(put-literal ,dst ,*xbox-form-name*))

(defxhle "xgameruntime.dll" "XSystemGetAnalyticsInfo"
  (guest-zero (wrap 32 ret-buf) 144)
  (put-version ret-buf)
  (put-version (+ ret-buf 8))
  (put-literal (+ ret-buf 16) "Xbox")
  (put-xbox-form (+ ret-buf 80))
  ret-buf)

(defxhle "xgameruntime.dll" "XSystemGetRuntimeInfo"
  (put-version ret-buf)
  (put-version (+ ret-buf 8))
  ret-buf)

(defxhle "xgameruntime.dll" "XSystemGetAppSpecificDeviceId"
  (string-out "XSPE-DEVICE-0001" app-specific-device-id-size app-specific-device-id app-specific-device-id-used))

(defxhle "xgameruntime.dll" "XSystemGetConsoleId"
  (string-out "XSPE.CONSOLE.0001" console-id-size console-id console-id-used))

(defxhle "xgameruntime.dll" "XSystemGetXboxLiveSandboxId"
  (string-out "RETAIL" sandbox-id-size sandbox-id sandbox-id-used))

(defun user-p (h) (declare (type u64 h)) (and (= h +user-handle+) (> *user-refs* 0)))

(defxhle "xgameruntime.dll" "XSystemIsHandleValid"
  (if (or (>= (q-of handle) 0) (user-p handle)) 1 0))

(defxhle "xgameruntime.dll" "XSystemGetProcessHandle" #xFFFFFFFFFFFFFFFF)

;;; ---- XPackage, the title ---------------------------------------------------------------------

(defxhle "xgameruntime.dll" "XPackageGetUserLocale"
  (if (= locale 0) +e-pointer+ (string-out "en-US" locale-size locale 0)))

(defxhle "xgameruntime.dll" "XGameGetXboxTitleId"
  (if (= title-id 0) +e-pointer+ (progn (mem-write 32 title-id +title-id+ :le) 0)))

;;; ---- XThread ---------------------------------------------------------------------------------

(defxhle "xgameruntime.dll" "XThreadGetCurrentThreadId" 1)

(defxhle "xgameruntime.dll" "XThreadIsTimeSensitive" 0)

(defxhle "xgameruntime.dll" "XThreadSetTimeSensitive" 0)

;; asserts that the calling thread is not time sensitive: nothing is checked [BLACKWALL2]
(defxhle "xgameruntime.dll" "XThreadAssertNotTimeSensitive" 0)

;;; ---- XUser, offline --------------------------------------------------------------------------

(defun user-take ()
  "the local user's handle, one more reference"
  (setq *user-refs* (+ *user-refs* 1))
  +user-handle+)

(defun xgr-hle-work (s)
  "the DoWork of HLE operation S (xtask.lisp): its result, its completion"
  (declare (type u32 s))
  (case (aref *as-op* s)
    (1 (setf (aref *as-result* s) (user-take))
       (async-complete s 0 8))
    (otherwise (async-complete s +e-not-supported+ 0)))
  nil)

(defxhle "xgameruntime.dll" "XUserAddAsync"
  (hle-async async +hle-op-user-add+))

(defxhle "xgameruntime.dll" "XUserAddResult"
  (if (or (= async 0) (= new-user 0))
      +e-invalidarg+
      (let ((st (hle-async-result async)))
        (mem-write 64 new-user (if (= st 0) *xgr-result* 0) :le)
        st)))

(defxhle "xgameruntime.dll" "XUserDuplicateHandle"
  (if (or (not (user-p handle)) (= duplicated-handle 0))
      +e-invalidarg+
      (progn (mem-write 64 duplicated-handle (user-take) :le) 0)))

(defxhle "xgameruntime.dll" "XUserCloseHandle"
  (when (user-p user) (setq *user-refs* (- *user-refs* 1)))
  0)

(defxhle "xgameruntime.dll" "XUserCompare"
  (cond ((= user1 user2) 0)
        ((and (user-p user1) (not (user-p user2))) 1)
        ((and (user-p user2) (not (user-p user1))) #xFFFFFFFF)
        (t 0)))

(defxhle "xgameruntime.dll" "XUserGetId"
  (if (or (not (user-p user)) (= user-id 0)) +e-invalidarg+ (progn (mem-write 64 user-id +user-xuid+ :le) 0)))

(defxhle "xgameruntime.dll" "XUserGetLocalId"
  (if (or (not (user-p user)) (= user-local-id 0)) +e-invalidarg+ (progn (mem-write 64 user-local-id 1 :le) 0)))

(defxhle "xgameruntime.dll" "XUserGetDefaultXuid"
  (if (= out-xuid 0) +e-invalidarg+ (progn (mem-write 64 out-xuid +user-xuid+ :le) 0)))

(defxhle "xgameruntime.dll" "XUserFindUserByLocalId"
  (cond ((= handle 0) +e-invalidarg+)
        ((= user-local-id 1) (mem-write 64 handle (user-take) :le) 0)
        (t (mem-write 64 handle 0 :le) +e-fail+)))

(defxhle "xgameruntime.dll" "XUserFindUserById"
  (cond ((= handle 0) +e-invalidarg+)
        ((= user-id +user-xuid+) (mem-write 64 handle (user-take) :le) 0)
        (t (mem-write 64 handle 0 :le) +e-fail+)))

(defxhle "xgameruntime.dll" "XUserGetGamertag"
  (cond ((not (user-p user)) +e-invalidarg+)
        ((> gamertag-component 3) +e-invalidarg+)
        ((= gamertag-component 2) (string-out "" gamertag-size gamertag gamertag-used))
        (t (string-out "xspe" gamertag-size gamertag gamertag-used))))

(defxhle "xgameruntime.dll" "XUserGetState"
  (if (or (not (user-p user)) (= state 0)) +e-invalidarg+ (progn (mem-write 32 state 0 :le) 0)))

(defxhle "xgameruntime.dll" "XUserGetAgeGroup"
  (if (or (not (user-p user)) (= age-group 0)) +e-invalidarg+ (progn (mem-write 32 age-group 3 :le) 0)))

(defxhle "xgameruntime.dll" "XUserGetIsGuest"
  (if (or (not (user-p user)) (= is-guest 0)) +e-invalidarg+ (progn (mem-write 8 is-guest 0) 0)))

(defxhle "xgameruntime.dll" "XUserGetMaxUsers"
  (if (= max-users 0) +e-pointer+ (progn (mem-write 32 max-users 16 :le) 0)))

(defxhle "xgameruntime.dll" "XUserCheckPrivilege"
  (if (or (not (user-p user)) (= has-privilege 0))
      +e-invalidarg+
      (progn (mem-write 8 has-privilege 1)
             (unless (= reason 0) (mem-write 32 reason 0 :le))
             0)))

(defxhle "xgameruntime.dll" "XUserRegisterForChangeEvent"
  (if (or (= callback 0) (= token 0)) +e-invalidarg+ (progn (mem-write 64 token 1 :le) 0)))

(defxhle "xgameruntime.dll" "XUserUnregisterForChangeEvent" 1)
