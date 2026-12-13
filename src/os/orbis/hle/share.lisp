;;;; share.lisp - libSceShare: the console's screenshots, video clips and sharing menu, disabled.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Nothing is captured and nothing is shared: a capture or the share menu
;;;; is not supported (its request id -1), no feature is recording or
;;;; running, and the game's settings (features permitted or prohibited, the
;;;; capture source, the content parameters, an overlay image, a content
;;;; event callback) are taken and kept nowhere. A feature flag set must not
;;;; be 0. ShareCurrentStatus (16 bytes): the 2K and 4K recording statuses
;;;; (u32 each) then 8 reserved bytes, all 0. ShareScreenshotParamExtended
;;;; (24 bytes) and ShareVideoClipParamExtended (40 bytes) each begin with
;;;; their size (u64). Arguments, checks and error codes as [KYTYPS5]
;;;; src/libs/libShare.cpp and [ANYPS5] core/libs/prx/libSceShare (Export.cpp).

(in-package :os.orbis)

(defconstant +share-error-invalid-param+ #x81960002)
(defconstant +share-error-not-supported+ #x81960007)

(defhle "libSceShare" "sceShareInitialize" :ret :i32 :args ((heap :usize) (priority :i32) (affinity :u64)) 0)
(defhle "libSceShare" "sceShareTerminate" :ret :i32 :args () 0)

(defmacro define-share-flags (name params &body body)
  "a call taking a feature flag set first: 0 refused"
  `(defhle "libSceShare" ,name (flags ,@params)
     (if (= (wrap 32 flags) 0) +share-error-invalid-param+ (progn ,@body))))
(define-share-flags "sceShareFeaturePermit" () 0)
(define-share-flags "sceShareFeatureProhibit" () 0)
(define-share-flags "sceShareSetCaptureSource" (tap) 0)
(define-share-flags "sceShareGetCurrentStatus" (status)
  (if (= status 0) +share-error-invalid-param+ (progn (guest-zero (wrap 32 status) 16) 0)))

(defhle "libSceShare" "sceShareGetRunningStatus" :ret :i32 :args ((status :addr))
  (if (= status 0) +share-error-invalid-param+ (progn (mem-write 32 status 0 :le) 0)))
(defhle "libSceShare" "sceShareSetContentParam" :ret :i32 :args ((param :addr)) (if (= param 0) +share-error-invalid-param+ 0))
(defhle "libSceShare" "sceShareSetContentParamForApplicationTitle" :ret :i32 :args ((title :addr))
  (if (or (= title 0) (= (mem-read 8 title) 0)) +share-error-invalid-param+ 0))
(defhle "libSceShare" "sceShareSetScreenshotOverlayImage" :ret :i32 :args ((path :addr) (x :i32) (y :i32) (origin :i32)) 0)
(defhle "libSceShare" "sceShareRegisterContentEventCallback" :ret :i32 :args ((callback :addr) (data :addr)) 0)
(defhle "libSceShare" "sceShareOpenMenuForContent" :ret :i32 :args ((content :addr)) +share-error-not-supported+)

;; captures: (param *request_id) -> not supported, the request id -1; an extended parameter's size checked
(defmacro define-share-capture (name size)
  `(defhle "libSceShare" ,name (param req)
     (cond ((and (> ,size 0) (or (= param 0) (/= (mem-read 64 param :le) ,size))) +share-error-invalid-param+)
           (t (when (/= req 0) (mem-write 32 req #xFFFFFFFF :le))
              +share-error-not-supported+))))
(define-share-capture "sceShareCaptureScreenshot" 0)
(define-share-capture "sceShareCaptureVideoClip" 0)
(define-share-capture "sceShareCaptureScreenshotExtended" 24)
(define-share-capture "sceShareCaptureVideoClipExtended" 40)

;; the feature flags of the extended set: as the first set ([ANYPS5] Export.cpp)
(defhle "libSceShare" "sceShareFeatureExPermit" :ret :i32 :args ((flags :u32))
  (if (= flags 0) +share-error-invalid-param+ 0))
(defhle "libSceShare" "sceShareFeatureExProhibit" :ret :i32 :args ((flags :u32))
  (if (= flags 0) +share-error-invalid-param+ 0))
(defhle "libSceShare" "sceShareUnregisterContentEventCallback" :ret :i32 :args ((callback :addr)) 0)

;; upload callbacks: kept (never called: nothing is uploaded); one registered twice, or one not registered
;; given back, is refused ([ANYPS5] Export.cpp); at most 8
(defconstant +share-uploads+ 8)
(declaim (type (simple-array u64 (8)) *share-upload*))
(defparameter *share-upload* (make-array 8 :element-type 'u64 :initial-element 0))
(defun share-upload-find (callback)
  "the slot holding CALLBACK, or 8"
  (declare (type u64 callback))
  (let ((found +share-uploads+))
    (declare (type u64 found))
    (dotimes (i +share-uploads+)
      (when (and (= found +share-uploads+) (= (aref *share-upload* i) callback)) (setq found i)))
    found))
(defhle "libSceShare" "sceShareRegisterUploadCallback" :ret :i32 :args ((callback :addr) (data :addr))
  (if (or (= callback 0) (< (share-upload-find callback) +share-uploads+))
      +share-error-invalid-param+
      (let ((i (share-upload-find 0)))
        (declare (type u64 i))
        (if (= i +share-uploads+)
            +share-error-invalid-param+
            (progn (setf (aref *share-upload* i) callback) 0)))))
(defhle "libSceShare" "sceShareUnregisterUploadCallback" :ret :i32 :args ((callback :addr))
  (let ((i (if (= callback 0) +share-uploads+ (share-upload-find callback))))
    (declare (type u64 i))
    (if (= i +share-uploads+) +share-error-invalid-param+ (progn (setf (aref *share-upload* i) 0) 0))))

;;; ---- libSceSharePlay: no session, no visitor ----------------------------------------------------------
;;; Initialize, Terminate and the connection information as [KYTYPS5] src/libs/libSharePlay.cpp; the other
;;; calls and the controller and prohibition checks as [ANYPS5] core/libs/prx/libSceSharePlay/Export.cpp:
;;; NOT_INITIALIZED for the calls of a session that cannot exist. SceSharePlayConnectionInfo (56 bytes):
;;; status, mode, the host's and visitor's online ids, host user id at 48, visitor's at 52; the A form (72)
;;; adds the two account ids, its user ids at 64 and 68. No connection: all 0, the user ids -1.

(defconstant +shareplay-error-invalid-args+ #x810E0001)
(defconstant +shareplay-error-already-initialized+ #x810E0003)
(defconstant +shareplay-error-not-initialized+ #x810E0004)
(declaim (type u8 *shareplay-init*))
(defparameter *shareplay-init* 0)

(defhle "libSceSharePlay" "sceSharePlayInitialize" :ret :i32 :args ((heap :addr) (size :usize))
  (cond ((/= *shareplay-init* 0) +shareplay-error-already-initialized+)
        ((and (/= heap 0) (< size #x1800)) +shareplay-error-invalid-args+)
        (t (setq *shareplay-init* 1) 0)))
(defhle "libSceSharePlay" "sceSharePlayTerminate" :ret :i32 :args ()
  (if (= *shareplay-init* 0) +shareplay-error-not-initialized+ (progn (setq *shareplay-init* 0) 0)))

(defun shareplay-info (info size users)
  "no connection written to INFO (SIZE bytes, the user ids at USERS)"
  (declare (type u64 info size users))
  (cond ((= *shareplay-init* 0) +shareplay-error-not-initialized+)
        ((= info 0) +shareplay-error-invalid-args+)
        (t (guest-zero (wrap 32 info) size)
           (mem-write 32 (+ info users) #xFFFFFFFF :le) (mem-write 32 (+ info users 4) #xFFFFFFFF :le)
           0)))
(defhle "libSceSharePlay" "sceSharePlayGetCurrentConnectionInfo" :ret :i32 :args ((info :addr))
  (shareplay-info info 56 48))
(defhle "libSceSharePlay" "sceSharePlayGetCurrentConnectionInfoA" :ret :i32 :args ((info :addr))
  (shareplay-info info 72 64))
(defhle "libSceSharePlay" "sceSharePlayProhibitController" :ret :i32 :args ((prohibited :u8))
  (cond ((= *shareplay-init* 0) +shareplay-error-not-initialized+)
        ((> prohibited 1) +shareplay-error-invalid-args+)
        (t 0)))
(defhle "libSceSharePlay" "sceSharePlaySetProhibition" :ret :i32 :args ((mode :i32))
  (cond ((= *shareplay-init* 0) +shareplay-error-not-initialized+)
        ((> mode 2) +shareplay-error-invalid-args+)  ; a negative mode is above 2 as a u64
        (t 0)))

(defhle "libSceSharePlay" "sceSharePlayCrashDaemon" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "sceSharePlayGetCurrentInfo" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "sceSharePlayGetEvent" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "sceSharePlayNotifyDialogOpen" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "sceSharePlayNotifyForceCloseForCdlg" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "sceSharePlayResumeScreenForCdlg" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "sceSharePlayServerLock" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "sceSharePlayServerUnLock" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "sceSharePlaySetMode" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "sceSharePlaySetProhibitionModeWithAppId" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "sceSharePlaySetShareScreenStatus" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "sceSharePlayStartStandby" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "sceSharePlayStartStreaming" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "sceSharePlayStopStandby" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "sceSharePlayStopStreaming" :ret :i32 :args () +shareplay-error-not-initialized+)
;; unnamed: the first answers 1, the others NOT_INITIALIZED ([ANYPS5] Export.cpp)
(defhle "libSceSharePlay" "#6egMR0eB8RU" :ret :i32 :args () 1)
(defhle "libSceSharePlay" "#891hmdoV7UQ" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "#LpPA6mprZ8Q" :ret :i32 :args () +shareplay-error-not-initialized+)
(defhle "libSceSharePlay" "#wcI2co2I4Xc" :ret :i32 :args () +shareplay-error-not-initialized+)
