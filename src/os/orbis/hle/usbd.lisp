;;;; usbd.lisp - libSceUsbd (libusb's interface on the console) with no USB device attached.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; No device is attached: the device list is empty ([KYTYPS5] src/libs/libUsbd.cpp gives 0 devices;
;;;; [ANYPS5] core/libs/prx/libSceUsbd/Export.cpp, commit 4c882c3, its empty list when it has no libusb
;;;; context), so the guest has no device or handle that is one. A call on one answers INVALID_ARG when it
;;;; is null (as AnyPS5) and NO_DEVICE otherwise (AnyPS5 stops: "not returned by sceUsbdGetDeviceList";
;;;; libusb's own answer for a device gone, *unverified*). Events never come: a wait with a timeout
;;;; sleeps for it on the guest's clock and answers as libusb on a timeout; one without waits for ever.
;;;; The transfers are the guest's structures, filled as libusb fills them.
;;;;
;;;; Errors are libusb's (-N) as #x80240000 + N (AnyPS5's ToGuestError): INVALID_ARG #x80240002, NO_DEVICE
;;;; #x80240004, NOT_FOUND #x80240005. SceUsbdTimeval: seconds, microseconds (s64). SceUsbdTransfer
;;;; (AnyPS5's include/Api.hpp): deviceHandle at 0, flags at 8, endpoint at 9, type at 10 (0 control, 1
;;;; isochronous, 2 bulk, 3 interrupt), timeout (u32) at 12, status at 16, length at 20, actualLength at
;;;; 24, callback at 32, userData at 40, buffer at 48, numIsoPackets at 56, the packets (length,
;;;; actualLength, status: 12 bytes each) from 60. A control transfer's buffer starts with the 8-byte setup.

(in-package :os.orbis)

(defconstant +usbd-error-invalid-arg+ #x80240002)
(defconstant +usbd-error-no-device+ #x80240004)
(defconstant +usbd-error-not-found+ #x80240005)

(declaim (type u64 *usbd-init* *usbd-empty* *usbd-events*))
(defparameter *usbd-init* 0)       ; Init's count
(defparameter *usbd-empty* 0)      ; the empty device list (a NULL entry)
(defparameter *usbd-events* 0)     ; the thread holding the event lock + 1, 0 none

(defhle "libSceUsbd" "sceUsbdInit" :ret :i32 :args () (setq *usbd-init* (+ *usbd-init* 1)) 0)
(defhle "libSceUsbd" "sceUsbdExit" :ret :void :args () (when (> *usbd-init* 0) (setq *usbd-init* (- *usbd-init* 1))) 0)

(defhle "libSceUsbd" "sceUsbdGetDeviceList" :ret :i64 :args ((list :addr))
  (if (= list 0)
      +usbd-error-invalid-arg+
      (progn (when (= *usbd-empty* 0) (setq *usbd-empty* (kmem-alloc 16 16)))
             (mem-write 64 list *usbd-empty* :le)
             0)))
(defhle "libSceUsbd" "sceUsbdFreeDeviceList" :ret :void :args ((list :addr) (unref :i32)) 0)

;; a call on a device or a handle: none is attached
(defhle "libSceUsbd" "sceUsbdOpen" :ret :i32 :args ((dev :addr) (handle :addr))
  (if (= dev 0) +usbd-error-invalid-arg+ (progn (when (/= handle 0) (mem-write 64 handle 0 :le)) +usbd-error-no-device+)))
(defhle "libSceUsbd" "sceUsbdAttachKernelDriver" :ret :i32 :args ((dev :addr) (interface :i32))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdDetachKernelDriver" :ret :i32 :args ((dev :addr) (interface :i32))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdKernelDriverActive" :ret :i32 :args ((dev :addr) (interface :i32))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdCheckConnected" :ret :i32 :args ((dev :addr))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdClaimInterface" :ret :i32 :args ((dev :addr) (interface :i32))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdReleaseInterface" :ret :i32 :args ((dev :addr) (interface :i32))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdSetInterfaceAltSetting" :ret :i32 :args ((dev :addr) (interface :i32) (alternate :i32))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdResetDevice" :ret :i32 :args ((dev :addr))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdSetConfiguration" :ret :i32 :args ((dev :addr) (configuration :i32))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdGetConfiguration" :ret :i32 :args ((dev :addr) (configuration :addr))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdClearHalt" :ret :i32 :args ((dev :addr) (endpoint :u8))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdControlTransfer" :ret :i32 :args ((dev :addr) (type :u8) (request :u8) (value :u16) (index :u16) (data :addr) (length :u16) (timeout :u32))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdBulkTransfer" :ret :i32 :args ((dev :addr) (endpoint :u8) (data :addr) (length :i32) (transferred :addr) (timeout :u32))
  (if (= dev 0) +usbd-error-invalid-arg+ (progn (when (/= transferred 0) (mem-write 32 transferred 0 :le)) +usbd-error-no-device+)))
(defhle "libSceUsbd" "sceUsbdInterruptTransfer" :ret :i32 :args ((dev :addr) (endpoint :u8) (data :addr) (length :i32) (transferred :addr) (timeout :u32))
  (if (= dev 0) +usbd-error-invalid-arg+ (progn (when (/= transferred 0) (mem-write 32 transferred 0 :le)) +usbd-error-no-device+)))
(defhle "libSceUsbd" "sceUsbdGetStringDescriptor" :ret :i32 :args ((dev :addr) (index :u8) (language :u16) (data :addr) (length :i32))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdGetStringDescriptorAscii" :ret :i32 :args ((dev :addr) (index :u8) (data :addr) (length :i32))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdGetDescriptor" :ret :i32 :args ((dev :addr) (type :u8) (index :u8) (data :addr) (length :i32))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdGetDeviceDescriptor" :ret :i32 :args ((dev :addr) (descriptor :addr))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdGetActiveConfigDescriptor" :ret :i32 :args ((dev :addr) (config :addr))
  (if (= dev 0) +usbd-error-invalid-arg+ (progn (when (/= config 0) (mem-write 64 config 0 :le)) +usbd-error-no-device+)))
(defhle "libSceUsbd" "sceUsbdGetConfigDescriptor" :ret :i32 :args ((dev :addr) (index :u8) (config :addr))
  (if (= dev 0) +usbd-error-invalid-arg+ (progn (when (/= config 0) (mem-write 64 config 0 :le)) +usbd-error-no-device+)))
(defhle "libSceUsbd" "sceUsbdGetConfigDescriptorByValue" :ret :i32 :args ((dev :addr) (value :u8) (config :addr))
  (if (= dev 0) +usbd-error-invalid-arg+ (progn (when (/= config 0) (mem-write 64 config 0 :le)) +usbd-error-no-device+)))
(defhle "libSceUsbd" "sceUsbdGetMaxPacketSize" :ret :i32 :args ((dev :addr) (endpoint :u8))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
(defhle "libSceUsbd" "sceUsbdGetMaxIsoPacketSize" :ret :i32 :args ((dev :addr) (endpoint :u8))
  (if (= dev 0) +usbd-error-invalid-arg+ +usbd-error-no-device+))
;; the device's numbers and speed: 0 (unknown); its handle's device none; a reference the same device
(defhle "libSceUsbd" "sceUsbdGetBusNumber" :ret :u8 :args ((dev :addr)) 0)
(defhle "libSceUsbd" "sceUsbdGetDeviceAddress" :ret :u8 :args ((dev :addr)) 0)
(defhle "libSceUsbd" "sceUsbdGetDeviceSpeed" :ret :i32 :args ((dev :addr)) 0)
(defhle "libSceUsbd" "sceUsbdGetDevice" :ret :addr :args ((handle :addr)) 0)
(defhle "libSceUsbd" "sceUsbdRefDevice" :ret :addr :args ((dev :addr)) dev)
(defhle "libSceUsbd" "sceUsbdUnrefDevice" :ret :void :args ((dev :addr)) 0)
(defhle "libSceUsbd" "sceUsbdClose" :ret :void :args ((handle :addr)) 0)
(defhle "libSceUsbd" "sceUsbdFreeConfigDescriptor" :ret :void :args ((config :addr)) 0)
(defhle "libSceUsbd" "sceUsbdOpenDeviceWithVidPid" :ret :addr :args ((vendor :u16) (product :u16)) 0)

;;; ---- transfers ----------------------------------------------------------------------------------

(defun usbd-transfer-size (n) (declare (type u64 n)) (logand (+ 60 (* 12 n) 15) (lognot 15)))

(defhle "libSceUsbd" "sceUsbdAllocTransfer" :ret :addr :args ((iso :i32))
  (if (logbitp 31 iso)
      0
      (let ((t0 (kmem-alloc (usbd-transfer-size (wrap 32 iso)) 16)))
        (declare (type u64 t0))
        (when (/= t0 0) (mem-write 32 (+ t0 56) iso :le))
        t0)))
;; given back by the size its packets' count says (the count a FillIsoTransfer set is at most the one allocated)
(defhle "libSceUsbd" "sceUsbdFreeTransfer" :ret :void :args ((t0 :addr))
  (when (/= t0 0)
    (let ((n (mem-read 32 (+ t0 56) :le)) (done 0))
      (declare (type u64 n done))
      (dotimes (k 64)
        (when (= done 0) (setq done (kmem-free t0 (usbd-transfer-size (+ n k)) 0))))))
  0)

(defun usbd-fill (t0 dev endpoint type buffer length callback data timeout)
  (declare (type u64 t0 dev endpoint type buffer length callback data timeout))
  (when (/= t0 0)
    (mem-write 64 t0 dev :le) (mem-write 8 (+ t0 9) endpoint) (mem-write 8 (+ t0 10) type)
    (mem-write 32 (+ t0 12) timeout :le) (mem-write 64 (+ t0 48) buffer :le) (mem-write 32 (+ t0 20) length :le)
    (mem-write 64 (+ t0 40) data :le) (mem-write 64 (+ t0 32) callback :le))
  0)

(defhle "libSceUsbd" "sceUsbdFillInterruptTransfer" :ret :void
  :args ((t0 :addr) (dev :addr) (endpoint :u8) (buffer :addr) (length :i32) (callback :addr) (data :addr) (timeout :u32))
  (usbd-fill t0 dev endpoint 3 buffer length callback data timeout))
(defhle "libSceUsbd" "sceUsbdFillBulkTransfer" :ret :void
  :args ((t0 :addr) (dev :addr) (endpoint :u8) (buffer :addr) (length :i32) (callback :addr) (data :addr) (timeout :u32))
  (usbd-fill t0 dev endpoint 2 buffer length callback data timeout))
(defhle "libSceUsbd" "sceUsbdFillIsoTransfer" :ret :void
  :args ((t0 :addr) (dev :addr) (endpoint :u8) (buffer :addr) (length :i32) (n :i32) (callback :addr) (data :addr)
         (timeout :u32))
  (when (/= t0 0) (mem-write 32 (+ t0 56) n :le))
  (usbd-fill t0 dev endpoint 1 buffer length callback data timeout))
(defhle "libSceUsbd" "sceUsbdFillControlTransfer" :ret :void :args ((t0 :addr) (dev :addr) (buffer :addr) (callback :addr) (data :addr) (timeout :u32))
  (usbd-fill t0 dev 0 0 buffer (if (= buffer 0) 0 (+ 8 (mem-read 16 (+ buffer 6) :le))) callback data timeout))
;; the setup packet: requestType, request, value, index, length (little-endian)
(defhle "libSceUsbd" "sceUsbdFillControlSetup" :ret :void :args ((buffer :addr) (type :u8) (request :u8) (value :u16) (index :u16) (length :u16))
  (when (/= buffer 0)
    (mem-write 8 buffer type) (mem-write 8 (+ buffer 1) request) (mem-write 16 (+ buffer 2) value :le)
    (mem-write 16 (+ buffer 4) index :le) (mem-write 16 (+ buffer 6) length :le))
  0)
(defhle "libSceUsbd" "sceUsbdControlTransferGetSetup" :ret :addr :args ((t0 :addr)) (if (= t0 0) 0 (mem-read 64 (+ t0 48) :le)))
(defhle "libSceUsbd" "sceUsbdControlTransferGetData" :ret :addr :args ((t0 :addr))
  (let ((b (if (= t0 0) 0 (mem-read 64 (+ t0 48) :le)))) (declare (type u64 b)) (if (= b 0) 0 (+ b 8))))
(defhle "libSceUsbd" "sceUsbdSetIsoPacketLengths" :ret :void :args ((t0 :addr) (length :u32))
  (when (/= t0 0)
    (dotimes (k (mem-read 32 (+ t0 56) :le)) (mem-write 32 (+ t0 60 (* 12 k)) length :le)))
  0)
;; packet K's place in the buffer: after the lengths of those before it, inside the transfer's length
(defhle "libSceUsbd" "sceUsbdGetIsoPacketBuffer" :ret :addr :args ((t0 :addr) (k :u32))
  (if (= t0 0)
      0
      (let ((n (mem-read 32 (+ t0 56) :le)) (b (mem-read 64 (+ t0 48) :le)) (len (mem-read 32 (+ t0 20) :le))
            (off 0))
        (declare (type u64 n b len off))
        (if (or (logbitp 31 n) (>= (wrap 32 k) n) (= b 0) (logbitp 31 len))
            0
            (progn (dotimes (i (wrap 32 k)) (setq off (+ off (mem-read 32 (+ t0 60 (* 12 i)) :le))))
                   (if (> (+ off (mem-read 32 (+ t0 60 (* 12 (wrap 32 k))) :le)) len) 0 (+ b off)))))))
(defhle "libSceUsbd" "sceUsbdSubmitTransfer" :ret :i32 :args ((t0 :addr))
  (cond ((= t0 0) +usbd-error-invalid-arg+)
        ((= (mem-read 64 t0 :le) 0) +usbd-error-invalid-arg+)
        (t +usbd-error-no-device+)))
;; nothing is in flight
(defhle "libSceUsbd" "sceUsbdCancelTransfer" :ret :i32 :args ((t0 :addr)) +usbd-error-not-found+)

;;; ---- events: none comes ---------------------------------------------------------------------------

(defun usbd-timeout-usec (tv)
  "the SceUsbdTimeval at TV in microseconds; #xFFFFFFFFFFFFFFFF when it is not valid"
  (declare (type u64 tv))
  (let ((s (mem-read 64 tv :le)) (us (mem-read 64 (+ tv 8) :le)))
    (declare (type u64 s us))
    (if (or (logbitp 63 s) (logbitp 63 us) (>= us 1000000) (> s #x7FFFFFFF))
        #xFFFFFFFFFFFFFFFF
        (+ (* s 1000000) us))))

(defun usbd-wait (tv)
  "no event comes: the time at TV slept (0 its result), or for ever when TV is 0"
  (declare (type u64 tv))
  (if (= tv 0)
      (progn (thread-block +wait-sleep+ 0 0) 0)
      (let ((us (usbd-timeout-usec tv)))
        (declare (type u64 us))
        (if (= us #xFFFFFFFFFFFFFFFF) +usbd-error-invalid-arg+ (thread-sleep us)))))

(defhle "libSceUsbd" "sceUsbdHandleEventsTimeout" :ret :i32 :args ((tv :addr)) (if (= tv 0) +usbd-error-invalid-arg+ (usbd-wait tv)))
(defhle "libSceUsbd" "sceUsbdHandleEventsLocked" :ret :i32 :args ((tv :addr)) (usbd-wait tv))
(defhle "libSceUsbd" "sceUsbdHandleEvents" :ret :i32 :args () (usbd-wait 0))
;; libusb_wait_for_event: 1 when the time ran out
(defhle "libSceUsbd" "sceUsbdWaitForEvent" :ret :i32 :args ((tv :addr))
  (let ((r (usbd-wait tv))) (declare (type u64 r)) (if (= r 0) 1 r)))

(defhle "libSceUsbd" "sceUsbdLockEvents" :ret :void :args () (setq *usbd-events* (+ *cur-thread* 1)) 0)
(defhle "libSceUsbd" "sceUsbdUnlockEvents" :ret :void :args () (setq *usbd-events* 0) 0)
;; 0 when the lock is taken, 1 when another thread holds it
(defhle "libSceUsbd" "sceUsbdTryLockEvents" :ret :i32 :args ()
  (if (/= *usbd-events* 0) 1 (progn (setq *usbd-events* (+ *cur-thread* 1)) 0)))
(defhle "libSceUsbd" "sceUsbdEventHandlingOk" :ret :i32 :args () (if (= *usbd-events* (+ *cur-thread* 1)) 1 0))
(defhle "libSceUsbd" "sceUsbdEventHandlerActive" :ret :i32 :args () (if (/= *usbd-events* 0) 1 0))
(defhle "libSceUsbd" "sceUsbdLockEventWaiters" :ret :void :args () 0)
(defhle "libSceUsbd" "sceUsbdUnlockEventWaiters" :ret :void :args () 0)
