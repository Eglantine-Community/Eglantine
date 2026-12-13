;;;; vr2.lisp - libSceHmd2 and libSceVrTracker2: the PS VR2 headset and its tracker, none attached.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; No headset is attached: [KYTYPS5] src/libs/libHmd2.cpp and libVrTracker2.cpp with its VR mode off.
;;;; The library initializes; the device information says NOT_DETECTED (status 2, the rest 0); a port opens
;;;; (handle #x0F000001) for the user logged in; the field of view is KytyPS5's headset's; reprojection
;;;; initializes and takes its timing, render configuration and parameters, but VR mode is refused
;;;; (VideoOut's NO_DEVICE #x80290018); its status is all 0; the gaze tracker is DISABLE (-1), its gaze
;;;; straight ahead (0, 0, -1). Errors #x8A72xxxx (KytyPS5 libHmd2.cpp, hmd2.h).
;;;;
;;;; The tracker takes its memory (KytyPS5's request: 32 MiB, 64 KiB aligned) and its devices, and tracks
;;;; nothing: a result is not connected and not tracking (KytyPS5 reports a registered device tracking at
;;;; the origin, from its OpenXR runtime). No play area boundary (NOT_AVAILABLE_IN_CURRENT_PLAY_AREA_MODE).
;;;; Errors #x8A74xxxx.
;;;;
;;;; Sizes and offsets (KytyPS5's static_asserts): SceHmd2DeviceInformation 28 bytes; SceHmd2FieldOfView 16
;;;; (tan out, in, top, bottom); SceHmd2ReprojectionInitializeParam 72 (reprojection buffer 0, display
;;;; buffer 8, see-through buffer #x28, timing (s32) #x30); SceHmd2ReprojectionParam: settings at 0;
;;;; SceHmd2ReprojectionStatus 104; SceHmd2GazeGetResultParam 16 (size, handle); SceHmd2GazeResult 56
;;;; (size, status, timestamp at 8, gaze direction at 20); ...ForFoveatedRendering 24 (direction at 8).
;;;; SceVrTracker2QueryMemoryResult 32 (size, memory size, alignment); SceVrTracker2InitializeParam 72
;;;; (memory at #x20); SceVrTracker2GetResultParam 48 (handle 4, prediction time #x10, flipArg #x20);
;;;; SceVrTracker2ResultData #x1A8 (handle 0, timestamp #x10, flipArg #x58);
;;;; SceVrTracker2PlayAreaBoundaryGeometryData #xC08 (its size at 0, the number of points at 4).

(in-package :os.orbis)

(defconstant +hmd2-error-already-initialized+ #x8A720001)
(defconstant +hmd2-error-not-initialized+ #x8A720002)
(defconstant +hmd2-error-handle-invalid+ #x8A720003)
(defconstant +hmd2-error-parameter-null+ #x8A720008)
(defconstant +hmd2-error-parameter-invalid+ #x8A720009)
(defconstant +hmd2-error-reprojection-not-initialized+ #x8A72000B)
(defconstant +hmd2-error-reprojection-already-initialized+ #x8A72000C)
(defconstant +hmd2-handle+ #x0F000001)
(defconstant +hmd2-videoout-error-invalid-value+ #x80290001)
(defconstant +hmd2-videoout-error-no-device+ #x80290018)
(declaim (type u8 *hmd2-init* *hmd2-repro*) (type u32 *hmd2-timing*))
(defparameter *hmd2-init* 0)
(defparameter *hmd2-repro* 0)          ; reprojection initialized
(defparameter *hmd2-timing* 3000)      ; its timing, microseconds

(defhle "libSceHmd2" "sceHmd2Initialize" :ret :i32 :args ((param :addr))
  (cond ((= param 0) +hmd2-error-parameter-null+)
        ((/= *hmd2-init* 0) +hmd2-error-already-initialized+)
        (t (setq *hmd2-init* 1) 0)))
(defun hmd2-info (info)
  (declare (type u64 info))
  (cond ((= info 0) +hmd2-error-parameter-null+)
        (t (guest-zero (wrap 32 info) 28)
           (if (= *hmd2-init* 0)
               +hmd2-error-not-initialized+
               (progn (mem-write 32 info 2 :le) 0)))))   ; NOT_DETECTED
(defhle "libSceHmd2" "sceHmd2GetDeviceInformation" :ret :i32 :args ((info :addr)) (hmd2-info info))
(defhle "libSceHmd2" "sceHmd2GetDeviceInformationByHandle" :ret :i32 :args ((handle :i32) (info :addr))
  (if (/= handle +hmd2-handle+) +hmd2-error-handle-invalid+ (hmd2-info info)))
;; KytyPS5's headset (hmd2.h): tan out 1.4281480312, in 0.9163311720, top and bottom 1.2437491417
(defhle "libSceHmd2" "sceHmd2GetFieldOfViewWithoutHandle" :ret :i32 :args ((fov :addr))
  (cond ((= *hmd2-init* 0) +hmd2-error-not-initialized+)
        ((= fov 0) +hmd2-error-parameter-null+)
        (t (mem-write 32 fov #x3FB6CD8E :le) (mem-write 32 (+ fov 4) #x3F6A94AE :le)
           (mem-write 32 (+ fov 8) #x3F9F332C :le) (mem-write 32 (+ fov 12) #x3F9F332C :le)
           0)))
(defhle "libSceHmd2" "sceHmd2Open" :ret :i32 :args ((user :i32) (type :i32) (index :i32) (param :addr))
  (cond ((= *hmd2-init* 0) +hmd2-error-not-initialized+)
        ((or (/= user +user-id+) (/= type 0) (/= index 0) (/= param 0)) +hmd2-error-parameter-invalid+)
        (t +hmd2-handle+)))
;; a headset not connected takes any frequency
(defhle "libSceHmd2" "sceHmd2SetVibration" :ret :i32 :args ((handle :i32) (level :u32))
  (if (/= handle +hmd2-handle+) +hmd2-error-handle-invalid+ 0))

;; reprojection: a see-through buffer is refused (KytyPS5 stops there)
(defhle "libSceHmd2" "sceHmd2ReprojectionInitialize" :ret :i32 :args ((param :addr) (reserved :addr))
  (cond ((/= *hmd2-repro* 0) +hmd2-error-reprojection-already-initialized+)
        ((or (= param 0) (= (mem-read 64 param :le) 0) (= (mem-read 64 (+ param 8) :le) 0)) +hmd2-error-parameter-null+)
        ((/= (mem-read 64 (+ param #x28) :le) 0)
         (say 1 "hmd2: a see-through reprojection buffer is not modelled, refused")
         +hmd2-error-parameter-invalid+)
        (t (let ((timing (mem-read 32 (+ param #x30) :le)))
             (setq *hmd2-timing* (if (= timing 0) 3000 timing) *hmd2-repro* 1))
           0)))
(defhle "libSceHmd2" "sceHmd2ReprojectionEnableVrMode" :ret :i32 :args ((mode :u64))
  (cond ((= *hmd2-repro* 0) +hmd2-error-reprojection-not-initialized+)
        ((and (/= mode #x2000C) (/= mode #x2000F)) +hmd2-videoout-error-invalid-value+)
        (t +hmd2-videoout-error-no-device+)))
;; 2000..7000 microseconds, rounded up to 100 (KytyPS5 stops on another; refused here)
(defhle "libSceHmd2" "sceHmd2ReprojectionSetTiming" :ret :i32 :args ((timing :i32))
  (cond ((= *hmd2-repro* 0) +hmd2-error-reprojection-not-initialized+)
        ((or (< timing 2000) (> timing 7000)) +hmd2-error-parameter-invalid+)  ; a negative one is above 7000
        (t (setq *hmd2-timing* (* (floor (+ timing 99) 100) 100)) 0)))
(defhle "libSceHmd2" "sceHmd2ReprojectionBeginFrame" :ret :i32 :args ((frame :u64)) 0)
;; the frame is shown one refresh (90 Hz: 11122 microseconds) after it begins, on the process clock
(defhle "libSceHmd2" "sceHmd2ReprojectionGetPredictedDisplayTime" :ret :i32 :args ((frame :u64) (time :addr))
  (if (= time 0) +hmd2-error-parameter-null+ (progn (mem-write 64 time (+ (guest-usec) 11122) :le) 0)))
;; the configuration is passed by value (16 bytes, two registers), the option third
(defhle "libSceHmd2" "sceHmd2ReprojectionSetRenderConfig" :ret :i32 :args ((flags :u64) (reserved :u64) (option :u64))
  (cond ((= *hmd2-repro* 0) +hmd2-error-reprojection-not-initialized+)
        ((/= option 0) +hmd2-error-parameter-invalid+)
        (t 0)))
(defhle "libSceHmd2" "sceHmd2ReprojectionSetParam" :ret :i32
  :args ((index :u32) (frame :u64) (param :addr) (option :u64))
  (cond ((= *hmd2-repro* 0) +hmd2-error-reprojection-not-initialized+)
        ((or (= param 0) (= (mem-read 64 param :le) 0)) +hmd2-error-parameter-null+)
        ((/= option 0) +hmd2-error-parameter-invalid+)
        (t 0)))
(defhle "libSceHmd2" "sceHmd2ReprojectionGetStatus" :ret :i32 :args ((status :addr))
  (cond ((= *hmd2-repro* 0) +hmd2-error-reprojection-not-initialized+)
        ((= status 0) +hmd2-error-parameter-null+)
        (t (guest-zero (wrap 32 status) 104) 0)))

(defun hmd2-gaze (param result size dir)
  "a gaze result of SIZE bytes: DISABLE, the direction (0, 0, -1) at DIR"
  (declare (type u64 param result size dir))
  (cond ((or (= param 0) (= result 0)) +hmd2-error-parameter-null+)
        ((or (/= (mem-read 32 param :le) 16) (/= (mem-read 32 result :le) size)) +hmd2-error-parameter-invalid+)
        ((/= (mem-read 32 (+ param 4) :le) +hmd2-handle+) +hmd2-error-handle-invalid+)
        (t (guest-zero (wrap 32 result) size)
           (mem-write 32 result size :le)
           (mem-write 32 (+ result 4) #xFFFFFFFF :le)
           (mem-write 32 (+ result dir 8) #xBF800000 :le)
           0)))
(defhle "libSceHmd2" "sceHmd2GazeGetResult" :ret :i32 :args ((param :addr) (result :addr))
  (let ((e (hmd2-gaze param result 56 20)))
    (declare (type u64 e))
    (when (= e 0) (mem-write 64 (+ result 8) (guest-usec) :le))
    e))
(defhle "libSceHmd2" "sceHmd2GazeGetResultForFoveatedRendering" :ret :i32 :args ((param :addr) (result :addr))
  (hmd2-gaze param result 24 8))

;;; ---- the tracker ----------------------------------------------------------------------------------------

(defconstant +vrt2-error-not-init+ #x8A740001)
(defconstant +vrt2-error-already-initialized+ #x8A740002)
(defconstant +vrt2-error-argument-invalid+ #x8A740006)
(defconstant +vrt2-error-not-available-in-play-area-mode+ #x8A740021)
(declaim (type u8 *vrt2-init*) (type u32 *vrt2-coords*))
(defparameter *vrt2-init* 0)
(defparameter *vrt2-coords* 0)         ; the coordinate system: 0 local floor, 1 local, 2 stage

(defhle "libSceVrTracker2" "sceVrTracker2QueryMemory" :ret :i32 :args ((param :addr) (result :addr))
  (if (or (= param 0) (= result 0))
      +vrt2-error-argument-invalid+
      (progn (mem-write 32 (+ result 4) #x2000000 :le) (mem-write 32 (+ result 8) #x10000 :le) 0)))
(defhle "libSceVrTracker2" "sceVrTracker2Initialize" :ret :i32 :args ((param :addr))
  (cond ((or (= param 0) (= (mem-read 64 (+ param #x20) :le) 0)) +vrt2-error-argument-invalid+)
        ((/= *vrt2-init* 0) +vrt2-error-already-initialized+)
        (t (setq *vrt2-init* 1) 0)))
;; device types 0 (the headset), 1 and 2 (the controllers); the device never tracks
(defhle "libSceVrTracker2" "sceVrTracker2RegisterDevice" :ret :i32 :args ((type :u32) (handle :i32))
  (cond ((= *vrt2-init* 0) +vrt2-error-not-init+)
        ((or (> type 2) (logbitp 63 handle)) +vrt2-error-argument-invalid+)
        (t 0)))
(defhle "libSceVrTracker2" "sceVrTracker2GetResult" :ret :i32 :args ((param :addr) (result :addr))
  (cond ((or (= param 0) (= result 0)) +vrt2-error-argument-invalid+)
        ((= *vrt2-init* 0) +vrt2-error-not-init+)
        (t (let ((at (mem-read 64 (+ param #x10) :le)))
             (guest-zero (wrap 32 result) #x1A8)
             (mem-write 32 result (mem-read 32 (+ param 4) :le) :le)
             (mem-write 64 (+ result #x10) (if (= at 0) (guest-usec) at) :le)
             (mem-write 64 (+ result #x58) (mem-read 64 (+ param #x20) :le) :le))
           0)))
(defhle "libSceVrTracker2" "sceVrTracker2SetCoordinateSystem" :ret :i32 :args ((type :i32))
  (cond ((= *vrt2-init* 0) +vrt2-error-not-init+)
        ((> (wrap 32 type) 2) +vrt2-error-argument-invalid+)
        (t (setq *vrt2-coords* (wrap 32 type)) 0)))
(defhle "libSceVrTracker2" "sceVrTracker2GetPlayAreaBoundaryGeometry" :ret :i32 :args ((geometry :addr))
  (cond ((= *vrt2-init* 0) +vrt2-error-not-init+)
        ((or (= geometry 0) (/= (mem-read 32 geometry :le) #xC08)) +vrt2-error-argument-invalid+)
        (t (guest-zero (wrap 32 geometry) #xC08) (mem-write 32 geometry #xC08 :le)
           +vrt2-error-not-available-in-play-area-mode+)))
