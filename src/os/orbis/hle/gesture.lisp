;;;; gesture.lisp - libSceSystemGesture: touch pad gestures, none ever recognized.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; As [KYTYPS5] src/libs/libSystemService.cpp (namespace SystemGesture): the touch pad (input type 0)
;;;; opens with handle 1; recognizers are taken (a new or reset one is all 0) and find nothing: no
;;;; primitive touch event and no touch event (0 of them; one asked for by index or id is not found, the
;;;; event written as 0). Errors: INVALID_ARGUMENT #x80890001, EVENT_DATA_NOT_FOUND #x80890005,
;;;; INVALID_HANDLE #x80890006. Sizes: SceSystemGesturePrimitiveTouchEvent 80 bytes,
;;;; SceSystemGestureTouchRecognizer 2888, SceSystemGestureTouchRecognizerInformation 296,
;;;; SceSystemGestureTouchEvent 168.

(in-package :os.orbis)

(defconstant +sgst-error-invalid-argument+ #x80890001)
(defconstant +sgst-error-event-data-not-found+ #x80890005)
(defconstant +sgst-error-invalid-handle+ #x80890006)

(defun sgst-call (handle ptr)
  "the checks of a call on a recognizer: the handle, then PTR not null -> 0 or the error"
  (declare (type u64 handle ptr))
  (cond ((/= handle 1) +sgst-error-invalid-handle+)
        ((= ptr 0) +sgst-error-invalid-argument+)
        (t 0)))
(defun sgst-none (handle recognizer event size)
  "an event looked for and not found: EVENT (SIZE bytes) written as 0"
  (declare (type u64 handle recognizer event size))
  (let ((e (sgst-call handle recognizer)))
    (declare (type u64 e))
    (cond ((/= e 0) e)
          (t (when (/= event 0) (guest-zero (wrap 32 event) size)) +sgst-error-event-data-not-found+))))
(defun sgst-events (handle recognizer buffer capacity count size)
  "the events of a call: 0 of them, the first slot of BUFFER written as 0"
  (declare (type u64 handle recognizer buffer capacity count size))
  (let ((e (sgst-call handle (if (= recognizer 0) 0 count))))
    (declare (type u64 e))
    (when (= e 0)
      (mem-write 32 count 0 :le)
      (when (and (/= buffer 0) (/= capacity 0)) (guest-zero (wrap 32 buffer) size)))
    e))

(defhle "libSceSystemGesture" "sceSystemGestureOpen" :ret :i32 :args ((input :i32) (param :addr))
  (if (/= input 0) +sgst-error-invalid-argument+ 1))
(defhle "libSceSystemGesture" "sceSystemGestureClose" :ret :i32 :args ((handle :i32))
  (if (/= handle 1) +sgst-error-invalid-handle+ 0))
(defhle "libSceSystemGesture" "sceSystemGestureInitializePrimitiveTouchRecognizer" :ret :i32 :args () 0)
(defhle "libSceSystemGesture" "sceSystemGestureFinalizePrimitiveTouchRecognizer" :ret :i32 :args () 0)
(defhle "libSceSystemGesture" "sceSystemGestureResetPrimitiveTouchRecognizer" :ret :i32 :args ((handle :i32))
  (if (/= handle 1) +sgst-error-invalid-handle+ 0))
(defhle "libSceSystemGesture" "sceSystemGestureUpdatePrimitiveTouchRecognizer" :ret :i32
  :args ((handle :i32) (input :addr))
  (if (/= handle 1) +sgst-error-invalid-handle+ 0))
(defhle "libSceSystemGesture" "sceSystemGestureGetPrimitiveTouchEvents" :ret :i32
  :args ((handle :i32) (buffer :addr) (capacity :u32) (count :addr))
  (sgst-events handle 1 buffer capacity count 80))
(defhle "libSceSystemGesture" "sceSystemGestureGetPrimitiveTouchEventsCount" :ret :i32 :args ((handle :i32))
  (if (/= handle 1) +sgst-error-invalid-handle+ 0))
(defhle "libSceSystemGesture" "sceSystemGestureGetPrimitiveTouchEventByIndex" :ret :i32
  :args ((handle :i32) (index :u32) (event :addr))
  (sgst-none handle 1 event 80))
(defhle "libSceSystemGesture" "sceSystemGestureGetPrimitiveTouchEventByPrimitiveID" :ret :i32
  :args ((handle :i32) (id :u16) (event :addr))
  (sgst-none handle 1 event 80))

(defhle "libSceSystemGesture" "sceSystemGestureCreateTouchRecognizer" :ret :i32
  :args ((handle :i32) (recognizer :addr) (type :i32) (rectangle :addr) (param :addr))
  (let ((e (sgst-call handle recognizer)))
    (declare (type u64 e))
    (when (= e 0) (guest-zero (wrap 32 recognizer) 2888))
    e))
(defhle "libSceSystemGesture" "sceSystemGestureAppendTouchRecognizer" :ret :i32
  :args ((handle :i32) (recognizer :addr))
  (sgst-call handle recognizer))
(defhle "libSceSystemGesture" "sceSystemGestureRemoveTouchRecognizer" :ret :i32
  :args ((handle :i32) (recognizer :addr))
  (sgst-call handle recognizer))
(defhle "libSceSystemGesture" "sceSystemGestureResetTouchRecognizer" :ret :i32
  :args ((handle :i32) (recognizer :addr))
  (let ((e (sgst-call handle recognizer)))
    (declare (type u64 e))
    (when (= e 0) (guest-zero (wrap 32 recognizer) 2888))
    e))
(defhle "libSceSystemGesture" "sceSystemGestureGetTouchRecognizerInformation" :ret :i32
  :args ((handle :i32) (recognizer :addr) (info :addr))
  (let ((e (sgst-call handle (if (= recognizer 0) 0 info))))
    (declare (type u64 e))
    (when (= e 0) (guest-zero (wrap 32 info) 296))
    e))
(defhle "libSceSystemGesture" "sceSystemGestureUpdateTouchRecognizer" :ret :i32
  :args ((handle :i32) (recognizer :addr))
  (sgst-call handle recognizer))
(defhle "libSceSystemGesture" "sceSystemGestureUpdateAllTouchRecognizer" :ret :i32 :args ((handle :i32))
  (if (/= handle 1) +sgst-error-invalid-handle+ 0))
(defhle "libSceSystemGesture" "sceSystemGestureUpdateTouchRecognizerRectangle" :ret :i32
  :args ((handle :i32) (recognizer :addr) (rectangle :addr))
  (sgst-call handle (if (= recognizer 0) 0 rectangle)))
(defhle "libSceSystemGesture" "sceSystemGestureGetTouchEvents" :ret :i32
  :args ((handle :i32) (recognizer :addr) (buffer :addr) (capacity :u32) (count :addr))
  (sgst-events handle recognizer buffer capacity count 168))
(defhle "libSceSystemGesture" "sceSystemGestureGetTouchEventsCount" :ret :i32
  :args ((handle :i32) (recognizer :addr))
  (sgst-call handle recognizer))
(defhle "libSceSystemGesture" "sceSystemGestureGetTouchEventByIndex" :ret :i32
  :args ((handle :i32) (recognizer :addr) (index :u32) (event :addr))
  (sgst-none handle recognizer event 168))
(defhle "libSceSystemGesture" "sceSystemGestureGetTouchEventByEventID" :ret :i32
  :args ((handle :i32) (recognizer :addr) (id :u32) (event :addr))
  (sgst-none handle recognizer event 168))
;; [ANYPS5] libSceSystemGesture/Export.cpp: the version #x6A00; a touch area taken (not kept: nothing is
;; recognized in it)
(defhle "libSceSystemGesture" "sceSystemGestureDebugGetVersion" :ret :i32 :args () #x6A00)
(defhle "libSceSystemGesture" "sceSystemGestureSetTouchAreaInformation" :ret :i32
  :args ((handle :i32) (info :addr))
  (cond ((= info 0) +sgst-error-invalid-argument+)
        ((/= handle 1) +sgst-error-invalid-handle+)
        (t 0)))
