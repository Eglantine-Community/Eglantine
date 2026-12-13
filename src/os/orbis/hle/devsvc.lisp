;;;; devsvc.lisp - device services with nothing attached: Bluetooth HID, the device service, keycodes.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; No Bluetooth HID device is attached and none ever connects: the library initializes, takes a
;;;; callback (never called) and the devices a game asks for. The checks and error codes are [ANYPS5]'s
;;;; core/libs/prx/libSceBluetoothHid/Export.cpp (commit 4c882c3: NOT_INITIALIZED #x81540004, INVALID_ARG
;;;; #x81540001, NO_CALLBACK #x81540006, the debug version #x1E); [KYTYPS5] src/libs/libBluetoothHid.cpp
;;;; (commit d3e3251) answers 0 to each without a check. SceBluetoothHidParam (16 bytes): threadParam* at
;;;; 0, reserved (u32, must be 0) at 8. SceBluetoothHidThreadParam (24): priority (s32) at 0, affinity mask
;;;; at 8, reserved (u32) at 16.
;;;;
;;;; The device service (library libSceMbus): initialized, no event pending (0), no device of any class
;;;; ([KYTYPS5] src/libs/libDeviceService.cpp answers 0; the parameter checks, INVALID_ARGUMENT #x809B0080
;;;; and the 112-byte information size are [ANYPS5] core/libs/prx/libSceMbus/Export.cpp). SceDeviceServiceInitParam
;;;; (16): size (u32, 16) at 0, reserved (u32, 0) at 4, threadParam* at 8. The usage filter (6): page,
;;;; minimum, maximum usage (u16 each).
;;;;
;;;; The keyboard type of the input method: 0 for every user ([KYTYPS5] src/libs/libConvertKeycode.cpp;
;;;; AnyPS5 asks the user service for the user's settings, whose keyboard is the default one here).

(in-package :os.orbis)

(defconstant +bthid-error-invalid-arg+ #x81540001)
(defconstant +bthid-error-not-initialized+ #x81540004)
(defconstant +bthid-error-no-callback+ #x81540006)

(declaim (type u8 *bthid-init* *bthid-callback*))
(defparameter *bthid-init* 0)
(defparameter *bthid-callback* 0)

(defhle "libSceBluetoothHid" "sceBluetoothHidInit" :ret :i32 :args () (setq *bthid-init* 1) 0)
(defhle "libSceBluetoothHid" "sceBluetoothHidDebugGetVersion" :ret :i32 :args () #x1E)

;; the parameter's reserved words must be 0 (AnyPS5 stops at a thread parameter of the game's own: its
;; worker's scheduling is not modelled, nor here, where the callback is never called)
(defhle "libSceBluetoothHid" "sceBluetoothHidRegisterCallback" :ret :i32
  :args ((callback :addr) (data :addr) (param :addr))
  (cond ((= *bthid-init* 0) +bthid-error-not-initialized+)
        ((= callback 0) +bthid-error-invalid-arg+)
        ((and (/= param 0) (/= (mem-read 32 (+ param 8) :le) 0)) +bthid-error-invalid-arg+)
        ((and (/= param 0) (/= (mem-read 64 param :le) 0) (/= (mem-read 32 (+ (mem-read 64 param :le) 16) :le) 0))
         +bthid-error-invalid-arg+)
        (t (setq *bthid-callback* 1) 0)))
(defhle "libSceBluetoothHid" "sceBluetoothHidUnregisterCallback" :ret :i32 :args ()
  (cond ((= *bthid-init* 0) +bthid-error-not-initialized+)
        ((= *bthid-callback* 0) +bthid-error-no-callback+)
        (t (setq *bthid-callback* 0) 0)))
;; the device is looked for; none comes
(defhle "libSceBluetoothHid" "sceBluetoothHidRegisterDevice" :ret :i32 :args ((vendor :u16) (product :u16))
  (cond ((= *bthid-init* 0) +bthid-error-not-initialized+)
        ((= *bthid-callback* 0) +bthid-error-no-callback+)
        (t 0)))
(defhle "libSceBluetoothHid" "sceBluetoothHidUnregisterDevice" :ret :i32 :args ((vendor :u16) (product :u16))
  (if (= *bthid-init* 0) +bthid-error-not-initialized+ 0))

(defhle "libSceBluetoothHid" "sceBluetoothHidParamInitialize" :ret :i32 :args ((param :addr) (thread :addr))
  (if (= param 0)
      +bthid-error-invalid-arg+
      (progn (mem-write 64 param thread :le) (mem-write 32 (+ param 8) 0 :le) 0)))
(defhle "libSceBluetoothHid" "sceBluetoothHidThreadParamInitialize" :ret :i32
  :args ((param :addr) (priority :i32) (affinity :u64))
  (if (= param 0)
      +bthid-error-invalid-arg+
      (progn (mem-write 32 param priority :le) (mem-write 64 (+ param 8) affinity :le)
             (mem-write 32 (+ param 16) 0 :le) 0)))

;;; ---- the device service ------------------------------------------------------------------------------

(defconstant +devsvc-error-invalid-argument+ #x809B0080)

(defun devsvc-answer (infos max count size)
  "no device: COUNT 0 when the information array is well formed"
  (declare (type u64 infos max count size))
  (cond ((or (/= size 112) (logbitp 63 max) (and (/= max 0) (= infos 0))) +devsvc-error-invalid-argument+)
        (t (when (/= count 0) (mem-write 32 count 0 :le)) 0)))

(defhle "libSceMbus" "sceDeviceServiceInitialize" :ret :i32 :args ((mode :i32) (param :addr))
  (if (and (/= param 0) (or (/= (mem-read 32 param :le) 16) (/= (mem-read 32 (+ param 4) :le) 0)))
      +devsvc-error-invalid-argument+
      0))
(defhle "libSceMbus" "sceDeviceServiceTerminate" :ret :i32 :args () 0)
(defhle "libSceMbus" "sceDeviceServiceGetEventState" :ret :i32 :args ((clear :i32)) 0)
(defhle "libSceMbus" "sceDeviceServiceGetGeneration" :ret :i32 :args () 0)
;; the known classes take no filter but #x8001, whose usage range must be ordered; no device: count 0
(defhle "libSceMbus" "sceDeviceServiceQueryDeviceInfo_" :ret :i32
  :args ((class :i32) (filter :addr) (arg2 :i32) (infos :addr) (max :i32) (count :addr) (reserved :addr)
         (size :u32))
  (cond ((= class #x8001)
         (if (or (= filter 0) (> (mem-read 16 (+ filter 2) :le) (mem-read 16 (+ filter 4) :le)))
             +devsvc-error-invalid-argument+
             (devsvc-answer infos max count size)))
        ((or (= class #x1001) (= class #x2001) (= class #x3001) (= class #x4001) (= class #x4002)
             (= class #x5001) (= class #x6001) (= class #x7001) (= class #x9001))
         (if (/= filter 0) +devsvc-error-invalid-argument+ (devsvc-answer infos max count size)))
        (t +devsvc-error-invalid-argument+)))

;;; ---- keycodes --------------------------------------------------------------------------------------------

(defhle "libSceConvertKeycode" "sceConvertKeycodeGetImeKeyboardType" :ret :i32 :args ((user :i32) (type :addr))
  (cond ((= type 0) #x80BC0031)
        ((logbitp 63 user) #x80BC0010)
        (t (mem-write 32 type 0 :le) 0)))

;;; ---- the USB keyboard: none is connected -------------------------------------------------------------
;;; As [KYTYPS5] src/libs/libPad.cpp (namespace Keyboard): a port opens (handle 1, any user, type 0, index 0
;;; or 1) but its keyboard is not connected: a state is all 0 (connected false), a read gives no record, a
;;; key gives no character. GetHandle, GetConnection, DebugGetDeviceId and DisconnectAll as [ANYPS5]
;;; core/libs/prx/libSceKeyboard/src/keyboard_impl.cpp. SceKeyboardData (96 bytes): timestamp, intercepted,
;;; connected at 16, length, led, modifier, 16 key codes, 32 reserved bytes. SceKeyboardCharData (20).

(defconstant +kbd-error-invalid-arg+ #x80DA0001)
(defconstant +kbd-error-invalid-handle+ #x80DA0003)
(defconstant +kbd-error-not-initialized+ #x80DA0005)
(defconstant +kbd-error-no-handle+ #x80DA0008)
(declaim (type u8 *kbd-init* *kbd-open*) (type u32 *kbd-user*))
(defparameter *kbd-init* 0)
(defparameter *kbd-open* 0)            ; bit i: index i opened
(defparameter *kbd-user* 0)

(defun kbd-handle-ok (handle)
  "1 when HANDLE (a sign-extended s32) is a handle KytyPS5 takes (above 0)"
  (declare (type u64 handle))
  (if (or (= handle 0) (logbitp 63 handle)) 0 1))

(defhle "libSceKeyboard" "sceKeyboardInit" :ret :i32 :args () (setq *kbd-init* 1) 0)
(defhle "libSceKeyboard" "sceKeyboardOpen" :ret :i32 :args ((user :i32) (type :i32) (index :i32) (param :addr))
  (if (or (/= type 0) (> index 1))      ; a negative index is above 1 as a u64
      +kbd-error-invalid-arg+
      (progn (setq *kbd-open* (logior *kbd-open* (ash 1 index)) *kbd-user* (wrap 32 user)) 1)))
(defhle "libSceKeyboard" "sceKeyboardClose" :ret :i32 :args ((handle :i32))
  (if (= (kbd-handle-ok handle) 0) +kbd-error-invalid-handle+ (progn (setq *kbd-open* 0) 0)))
(defhle "libSceKeyboard" "sceKeyboardRead" :ret :i32 :args ((handle :i32) (data :addr) (num :i32))
  (cond ((= (kbd-handle-ok handle) 0) +kbd-error-invalid-handle+)
        ((or (= data 0) (= num 0) (> num 16)) +kbd-error-invalid-arg+)
        (t (guest-zero (wrap 32 data) (* 96 num)) 0)))
(defhle "libSceKeyboard" "sceKeyboardReadState" :ret :i32 :args ((handle :i32) (data :addr))
  (cond ((= (kbd-handle-ok handle) 0) +kbd-error-invalid-handle+)
        ((= data 0) +kbd-error-invalid-arg+)
        (t (guest-zero (wrap 32 data) 96) 0)))
(defhle "libSceKeyboard" "sceKeyboardGetKey2Char" :ret :i32
  :args ((handle :i32) (arrange :i32) (led :u8) (modifier :u8) (code :u16) (out :addr))
  (cond ((= (kbd-handle-ok handle) 0) +kbd-error-invalid-handle+)
        ((or (= out 0) (> arrange 1)) +kbd-error-invalid-arg+)
        (t (guest-zero (wrap 32 out) 20) 0)))
(defhle "libSceKeyboard" "sceKeyboardGetHandle" :ret :i32 :args ((user :i32) (type :i32) (index :i32))
  (cond ((= *kbd-init* 0) +kbd-error-not-initialized+)
        ((and (= type 0) (<= index 1) (logbitp index *kbd-open*) (= (wrap 32 user) *kbd-user*)) 1)
        (t +kbd-error-no-handle+)))
(defhle "libSceKeyboard" "sceKeyboardGetConnection" :ret :i32 :args ((handle :i32) (connected :addr))
  (cond ((= *kbd-init* 0) +kbd-error-not-initialized+)
        ((or (= *kbd-open* 0) (/= handle 1)) +kbd-error-invalid-handle+)
        ((= connected 0) +kbd-error-invalid-arg+)
        (t (mem-write 8 connected 0) 0)))
(defhle "libSceKeyboard" "sceKeyboardDebugGetDeviceId" :ret :i32 :args ((handle :i32) (id :addr))
  (cond ((= *kbd-init* 0) +kbd-error-not-initialized+)
        ((= id 0) +kbd-error-invalid-arg+)
        (t (mem-write 32 id #xFFFFFFFF :le) +kbd-error-invalid-handle+)))
(defhle "libSceKeyboard" "sceKeyboardDisconnectAll" :ret :i32 :args () 0)
