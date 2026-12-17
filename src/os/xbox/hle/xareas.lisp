;;;; xareas.lisp - the API areas of QueryApiImpl whose methods are flat exports: ApiImpl, XGame, XSystem, XUser, XFeature, XGameEvent.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (xgr_api_tables.cpp, xgameruntime_shim.cpp's ApiImpl): the ids, the accepted
;;;; interface ids and the slot orders (xcom.lisp). ApiImpl 073B7DCB is XAsync, XTaskQueue and XThread: its
;;;; slots 6, 12, 16, 17 and 29 are confirmed by a title's calls, the rest placed by the shape of their
;;;; arguments *(unverified)*; slots 8, 30 and 31 are not identified. The XSystem console id is always 39
;;;; bytes (the string padded with "0" to 38 characters, and the NUL); the sandbox id needs 16. The XUser table
;;;; is XUser.h's declaration order; the gamertag has its own 4-slot interface that takes a component, the
;;;; 15th slot of the main one does not (the classic one) and each checks its buffer against the component's
;;;; largest size (16, 97, 15, 101). The feature table says every feature up to 21 is there (the flat
;;;; XGameRuntimeIsFeatureAvailable says 0 to 6). XGameEventWrite is S_OK for a user and an event name, and
;;;; sends nothing.

(in-package :os.xbox)

(defxarea :apiimpl ("073B7DCB-1FCF-4030-94BE-E3C9EB623428")
  "XAsyncGetStatus" "XAsyncGetResultSize" "XAsyncCancel" "XAsyncRun" "XAsyncBegin" nil "XAsyncSchedule"
  "XAsyncComplete" "XAsyncGetResult" "XTaskQueueCreate" "XTaskQueueCreateComposite" "XTaskQueueGetPort"
  "XTaskQueueDuplicateHandle" "XTaskQueueDispatch" "XTaskQueueCloseHandle" "XTaskQueueSubmitCallback"
  "XTaskQueueSubmitDelayedCallback" "XTaskQueueRegisterWaiter" "XTaskQueueUnregisterWaiter"
  "XTaskQueueTerminate" "XTaskQueueRegisterMonitor" "XTaskQueueUnregisterMonitor"
  "XTaskQueueGetCurrentProcessTaskQueue" "XTaskQueueSetCurrentProcessTaskQueue" "XThreadSetTimeSensitive"
  "XThreadIsTimeSensitive" "XThreadAssertNotTimeSensitive" nil nil)

(defxarea :game ("973A344E-24BF-4D0F-8457-56C534892B29" "2549F142-6419-4A06-97B5-931AAB7C2F34")
  "XGameGetXboxTitleId")

(defxarea :system ("E349BD1A-FC20-4E40-B99C-4178CC6B409F" "67CE4BFC-B1D1-4AC7-BC3A-CB9219A97A85")
  (:method "GetConsoleId" ((size :usize) (buffer :addr) (used :addr))
    (cond ((= buffer 0) +e-pointer+)
          ((< size 39) +e-not-sufficient-buffer+)
          (t (put-literal buffer "XSPE.CONSOLE.0001")
             (dotimes (i 21) (mem-write 8 (+ buffer 17 i) 48))
             (mem-write 8 (+ buffer 38) 0)
             (unless (= used 0) (mem-write 64 used 39 :le))
             0)))
  (:method "GetXboxLiveSandboxId" ((size :usize) (buffer :addr) (used :addr))
    (cond ((= buffer 0) +e-pointer+)
          ((< size 16) +e-not-sufficient-buffer+)
          (t (string-out "RETAIL" size buffer used)))))

(defxarea :user ("01ACD177-91F9-4763-A38E-CCBB55CE32E0" "079415E3-6727-437F-8E9D-8F8F9B2439F7")
  "XUserDuplicateHandle" "XUserCloseHandle" "XUserCompare" "XUserGetMaxUsers" "XUserAddAsync" "XUserAddResult"
  "XUserGetLocalId" "XUserFindUserByLocalId" "XUserGetId" "XUserFindUserById" "XUserGetIsGuest" "XUserGetState"
  (:method "GetGamertag" ((user :addr) (size :usize) (gamertag :addr) (used :addr))
    (gamertag-checked user 0 size gamertag used))
  "XUserGetGamerPictureAsync" "XUserGetGamerPictureResultSize" "XUserGetGamerPictureResult"
  "XUserGetAgeGroup" "XUserCheckPrivilege" "XUserResolvePrivilegeWithUiAsync" "XUserResolvePrivilegeWithUiResult"
  "XUserGetTokenAndSignatureAsync" "XUserGetTokenAndSignatureResultSize" "XUserGetTokenAndSignatureResult"
  "XUserGetTokenAndSignatureUtf16Async" "XUserGetTokenAndSignatureUtf16ResultSize"
  "XUserGetTokenAndSignatureUtf16Result" "XUserResolveIssueWithUiAsync" "XUserResolveIssueWithUiResult"
  "XUserResolveIssueWithUiUtf16Async" "XUserResolveIssueWithUiUtf16Result" "XUserRegisterForChangeEvent"
  "XUserUnregisterForChangeEvent" "XUserGetSignOutDeferral" "XUserCloseSignOutDeferralHandle")

(defun gamertag-checked (user component size buf used)
  "the gamertag's COMPONENT with the interface's buffer check (the component's largest size) -> an HRESULT"
  (declare (type u64 user component size buf used))
  (unless (= used 0) (mem-write 64 used 0 :le))
  (cond ((> component 3) +e-invalidarg+)
        ((< size (case component (0 16) (1 97) (2 15) (otherwise 101))) +e-not-sufficient-buffer+)
        (t (user-gamertag user component size buf used))))

(defxarea :user-gamertag ("CEF4FAC0-7676-4A94-A119-4C43F9EB5B74" (:api "01ACD177-91F9-4763-A38E-CCBB55CE32E0"))
  (:method "GetGamertagComponent" ((user :addr) (component :u32) (size :usize) (gamertag :addr) (used :addr))
    (gamertag-checked user component size gamertag used)))

(defxarea :feature ("8836FE87-EDB9-4FE3-8DAD-05F0D2CD5B40")
  (:method "FeatureIsAvailable" ((feature :u32) (available :addr))
    (if (= available 0)
        +e-pointer+
        (progn (mem-write 8 available (if (<= feature 21) 1 0)) 0))))

(defxarea :game-event ("BBFBDCC7-BFE7-409B-A5CA-EDF054960B4D")
  (:method "GameEventWrite" ((user :addr) (service-config-id :addr) (play-session-id :addr) (event-name :addr)
                             (dimensions-json :addr) (measurements-json :addr))
    (if (or (= user 0) (= event-name 0)) +e-invalidarg+ 0)))
