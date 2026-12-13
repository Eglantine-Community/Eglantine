;;;; voice.lisp - libSceVoice: ports made, connected, muted and paused, with no microphone and no voice.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; No microphone or headset is attached: a port reads nothing (size 0), what is written to one is
;;;; taken and dropped, and a device port's customer data answers PORT_WITHOUT_DEVICE. Facts from
;;;; [KYTYPS5] src/libs/libVoice.cpp (the error codes, the 128 ports and their ids handed out round
;;;; the ring, Init, CreatePort, the connections, DeletePort, End, Start, Stop, ReadFromOPort,
;;;; WriteToIPort, GetPortInfo, GetPortAttr, GetBitRate, Set/GetVolume) and [ANYPS5]
;;;; core/libs/prx/libSceVoice/Export.cpp and core/libs/SceTypes.hpp (the port types, the mute and
;;;; pause flags, the bitrates a voice port takes, the resource counts of each application type, the
;;;; error of GetMemorySize, the VAD calls). No code taken.
;;;;
;;;;   InitParam (32)  {s32 app type, u64 on event, *user data, reserved}
;;;;   PortParam       {s32 type #x0, u16 threshold #x4, u16 mute #x6, f32 volume #x8, s32 bitrate #xC}
;;;;   PortInfo (32)   {s32 type, s32 state, *edge #x8, u32 bytes #x10, frame size #x14, u16 edges #x18}
;;;;   StartParam (32) {*container, u32 memory size #x8}
;;;;   ResourceInfo    {u16 voice in, voice out, device in, device out}
;;;;
;;;; Port types (AnyPS5): 0 device in, 1 PCM in, 2 voice in, 3 PCM out, 4 voice out, 5 device out.

(in-package :os.orbis)

(defconstant +voice-not-init+ #x804E0801)
(defconstant +voice-initialized+ #x804E0802)
(defconstant +voice-port-without-device+ #x804E0803)
(defconstant +voice-port-invalid+ #x804E0804)
(defconstant +voice-argument-invalid+ #x804E0805)
(defconstant +voice-topology+ #x804E0807)
(defconstant +voice-resource-insufficient+ #x804E0808)
(defconstant +voice-memory-size-version+ #x804E080F)
(defconstant +voice-ports+ 128)
(defconstant +voice-one+ #x3F800000)                   ; 1.0f

;; per port: type + 1 (0 free), bitrate, connections, volume's bits, flags (1 muted, 2 paused)
(declaim (type (simple-array u32 (128)) *voice-type* *voice-rate* *voice-edges* *voice-vol* *voice-flags*))
(defparameter *voice-type* (make-array 128 :element-type 'u32 :initial-element 0))
(defparameter *voice-rate* (make-array 128 :element-type 'u32 :initial-element 0))
(defparameter *voice-edges* (make-array 128 :element-type 'u32 :initial-element 0))
(defparameter *voice-vol* (make-array 128 :element-type 'u32 :initial-element 0))
(defparameter *voice-flags* (make-array 128 :element-type 'u32 :initial-element 0))
(declaim (type u64 *voice-init* *voice-started* *voice-next* *voice-app* *voice-muted-all*))
(defparameter *voice-init* 0)
(defparameter *voice-started* 0)
(defparameter *voice-next* 0)
(defparameter *voice-app* 0)
(defparameter *voice-muted-all* 0)

(defun voice-port-p (id)
  (declare (type u64 id))
  (and (< id +voice-ports+) (/= (aref *voice-type* id) 0)))
;; the checks AnyPS5 makes before a port's call: initialised, an id below 128, a port made
(defun voice-port-check (id)
  (declare (type u64 id))
  (cond ((= *voice-init* 0) +voice-not-init+)
        ((>= id +voice-ports+) +voice-port-invalid+)
        ((not (voice-port-p id)) +voice-topology+)
        (t 0)))
;; the bitrates a voice port takes [ANYPS5]
(defun voice-rate-p (r)
  (declare (type u64 r))
  (or (= r 3850) (= r 4650) (= r 5700) (= r 7300) (= r 11800) (= r 12200) (= r 14400) (= r 16000) (= r 22533)))
(defun voice-voice-port-p (id)
  (declare (type u64 id))
  (or (= (aref *voice-type* id) 3) (= (aref *voice-type* id) 5)))
;; a float's bits finite: not all of its exponent set
(defun voice-finite-p (bits)
  (declare (type u64 bits))
  (/= (logand bits #x7F800000) #x7F800000))

(defun voice-init (param)
  (declare (type u64 param))
  (cond ((/= *voice-init* 0) +voice-initialized+)
        ((= param 0) +voice-argument-invalid+)
        (t (setq *voice-init* 1 *voice-app* (mem-read 32 param :le)) 0)))
;; (InitParam *, version); KytyPS5 exports the HQ form as the same call
(defhle "libSceVoice" "sceVoiceInit" :ret :i32 :args ((param :addr) (version :i32)) (voice-init param))
(defhle "libSceVoice" "sceVoiceInitHQ" :ret :i32 :args ((param :addr) (version :i32)) (voice-init param))

(defhle "libSceVoice" "sceVoiceSetThreadsParams" :ret :i32 :args ((params :addr)) 0)

(defhle "libSceVoice" "sceVoiceCreatePort" :ret :i32 :args ((out :addr) (param :addr))
  (cond ((= *voice-init* 0) +voice-not-init+)
        ((or (= out 0) (= param 0)) +voice-argument-invalid+)
        (t (let ((id +voice-ports+))
             (dotimes (i +voice-ports+)
               (let ((n *voice-next*))
                 (when (= id +voice-ports+)
                   (setq *voice-next* (mod (+ n 1) +voice-ports+))
                   (when (= (aref *voice-type* n) 0) (setq id n)))))
             (if (= id +voice-ports+)
                 +voice-resource-insufficient+
                 (let ((type (mem-read 32 param :le)) (vol (mem-read 32 (+ param 8) :le))
                       (rate (mem-read 32 (+ param #xC) :le)))
                   (setf (aref *voice-type* id) (wrap 32 (+ type 1))
                         (aref *voice-rate* id) (if (and (= type 2) (not (logbitp 31 rate)) (/= rate 0)) rate 48000)
                         (aref *voice-edges* id) 0
                         (aref *voice-vol* id) (if (or (logbitp 31 vol) (= vol 0)) +voice-one+ vol)
                         (aref *voice-flags* id) 0)
                   (mem-write 32 out id :le)
                   0))))))

(defun voice-connect (in out n)
  (declare (type u64 in out n))
  (when (voice-port-p in) (setf (aref *voice-edges* in) n))
  (when (voice-port-p out) (setf (aref *voice-edges* out) n))
  0)
(defhle "libSceVoice" "sceVoiceConnectIPortToOPort" :ret :i32 :args ((in :u32) (out :u32)) (voice-connect in out 1))
(defhle "libSceVoice" "sceVoiceDisconnectIPortFromOPort" :ret :i32 :args ((in :u32) (out :u32)) (voice-connect in out 0))

(defhle "libSceVoice" "sceVoiceDeletePort" :ret :i32 :args ((id :u32))
  (let ((r (voice-port-check id)))
    (when (= r 0) (setf (aref *voice-type* id) 0))
    r))

(defhle "libSceVoice" "sceVoiceEnd" :ret :i32 :args ()
  (if (= *voice-init* 0)
      +voice-not-init+
      (progn (dotimes (i +voice-ports+) (setf (aref *voice-type* i) 0))
             (setq *voice-next* 0 *voice-init* 0 *voice-started* 0 *voice-app* 0 *voice-muted-all* 0)
             0)))

;; (StartParam *): KytyPS5 checks the container only (AnyPS5 also the memory size, Kyty wins)
(defhle "libSceVoice" "sceVoiceStart" :ret :i32 :args ((param :addr))
  (cond ((= *voice-init* 0) +voice-not-init+)
        ((or (= param 0) (= (mem-read 64 param :le) 0)) +voice-argument-invalid+)
        (t (setq *voice-started* 1) 0)))
(defhle "libSceVoice" "sceVoiceStop" :ret :i32 :args () (setq *voice-started* 0) 0)

;; nothing comes out: the buffer zeroed, its size 0
(defhle "libSceVoice" "sceVoiceReadFromOPort" :ret :i32 :args ((id :u32) (data :addr) (size :addr))
  (if (= size 0)
      +voice-argument-invalid+
      (let ((n (mem-read 32 size :le)))
        (when (/= data 0) (dotimes (i n) (mem-write 8 (+ data i) 0)))
        (mem-write 32 size 0 :le)
        0)))
;; what goes in is dropped, its size left as it is
(defhle "libSceVoice" "sceVoiceWriteToIPort" :ret :i32 :args ((id :u32) (data :addr) (size :addr) (gaps :i16))
  (if (= size 0) +voice-argument-invalid+ 0))

(defhle "libSceVoice" "sceVoiceGetPortInfo" :ret :i32 :args ((id :u32) (info :addr))
  (if (= info 0)
      +voice-argument-invalid+
      (let ((p (voice-port-p id)))
        (mem-write 32 info (if p (- (aref *voice-type* id) 1) #xFFFFFFFF) :le)
        (mem-write 32 (+ info 4) *voice-started* :le)
        (mem-write 32 (+ info #x10) 0 :le)
        (mem-write 32 (+ info #x14) 1 :le)
        (mem-write 16 (+ info #x18) (if p (aref *voice-edges* id) 0) :le)
        (mem-write 16 (+ info #x1A) 0 :le)
        (mem-write 32 (+ info #x1C) 0 :le)
        0)))

;; (port, attribute, value, size): 1001 true, anything else zero
(defhle "libSceVoice" "sceVoiceGetPortAttr" :ret :i32 :args ((id :u32) (attr :i32) (value :addr) (size :i32))
  (if (or (= value 0) (logbitp 31 size) (= (wrap 32 size) 0))
      +voice-argument-invalid+
      (progn (dotimes (i (wrap 32 size)) (mem-write 8 (+ value i) 0))
             (when (= (wrap 32 attr) 1001) (mem-write 8 value 1))
             0)))

(defhle "libSceVoice" "sceVoiceGetBitRate" :ret :i32 :args ((id :u32) (rate :addr))
  (cond ((= *voice-init* 0) +voice-not-init+)
        ((>= id +voice-ports+) +voice-port-invalid+)
        ((= rate 0) +voice-argument-invalid+)
        ((not (voice-port-p id)) +voice-topology+)
        (t (mem-write 32 rate (aref *voice-rate* id) :le) 0)))

;; a voice port's bitrate, one of AnyPS5's; another port or bitrate is refused
(defhle "libSceVoice" "sceVoiceSetBitRate" :ret :i32 :args ((id :u32) (rate :u32))
  (let ((r (voice-port-check id)))
    (cond ((/= r 0) r)
          ((or (not (voice-voice-port-p id)) (not (voice-rate-p rate))) +voice-argument-invalid+)
          (t (setf (aref *voice-rate* id) rate) 0))))

(defhle "libSceVoice" "sceVoiceSetVolume" :ret :i32 :args ((id :u32) (volume :f32))
  (when (voice-port-p id) (setf (aref *voice-vol* id) (wrap 32 volume)))
  0)
(defhle "libSceVoice" "sceVoiceGetVolume" :ret :i32 :args ((id :u32) (volume :addr))
  (if (= volume 0)
      +voice-argument-invalid+
      (progn (mem-write 32 volume (if (voice-port-p id) (aref *voice-vol* id) +voice-one+) :le) 0)))

(defhle "libSceVoice" "sceVoiceSetMuteFlag" :ret :i32 :args ((id :u32) (muted :u8))
  (let ((r (voice-port-check id)))
    (when (= r 0)
      (setf (aref *voice-flags* id)
            (if (= muted 0) (logand (aref *voice-flags* id) 2) (logior (aref *voice-flags* id) 1))))
    r))
(defhle "libSceVoice" "sceVoiceGetMuteFlag" :ret :i32 :args ((id :u32) (muted :addr))
  (cond ((= *voice-init* 0) +voice-not-init+)
        ((>= id +voice-ports+) +voice-port-invalid+)
        ((= muted 0) +voice-argument-invalid+)
        ((not (voice-port-p id)) +voice-topology+)
        (t (mem-write 8 muted (if (or (logbitp 0 (aref *voice-flags* id)) (/= *voice-muted-all* 0)) 1 0)) 0)))
(defhle "libSceVoice" "sceVoiceSetMuteFlagAll" :ret :i32 :args ((muted :bool))
  (if (= *voice-init* 0)
      +voice-not-init+
      (progn (setq *voice-muted-all* (if (= muted 0) 0 1)) 0)))

(defhle "libSceVoice" "sceVoicePausePort" :ret :i32 :args ((id :u32))
  (let ((r (voice-port-check id)))
    (when (= r 0) (setf (aref *voice-flags* id) (logior (aref *voice-flags* id) 2)))
    r))
(defhle "libSceVoice" "sceVoiceResumePort" :ret :i32 :args ((id :u32))
  (let ((r (voice-port-check id)))
    (when (= r 0) (setf (aref *voice-flags* id) (logand (aref *voice-flags* id) 1)))
    r))
(defhle "libSceVoice" "sceVoicePausePortAll" :ret :i32 :args () (if (= *voice-init* 0) +voice-not-init+ 0))
(defhle "libSceVoice" "sceVoiceResumePortAll" :ret :i32 :args () (if (= *voice-init* 0) +voice-not-init+ 0))
;; no device to reset
(defhle "libSceVoice" "sceVoiceResetPort" :ret :i32 :args ((id :u32)) (voice-port-check id))

;; (port, PortParam *): the type must stay; a voice port's bitrate one of AnyPS5's
(defhle "libSceVoice" "sceVoiceUpdatePort" :ret :i32 :args ((id :u32) (param :addr))
  (let ((r (voice-port-check id)))
    (cond ((/= r 0) r)
          ((= param 0) +voice-argument-invalid+)
          ((/= (wrap 32 (+ (mem-read 32 param :le) 1)) (aref *voice-type* id)) +voice-argument-invalid+)
          ((and (voice-voice-port-p id) (not (voice-rate-p (mem-read 32 (+ param #xC) :le)))) +voice-argument-invalid+)
          (t (let ((vol (mem-read 32 (+ param 8) :le)))
               (setf (aref *voice-flags* id)
                     (logior (logand (aref *voice-flags* id) 2) (if (= (mem-read 16 (+ param 6) :le) 0) 0 1)))
               (setf (aref *voice-vol* id) (if (voice-finite-p vol) vol 0))
               (when (voice-voice-port-p id) (setf (aref *voice-rate* id) (mem-read 32 (+ param #xC) :le)))
               0)))))

;; the ports each application type has [ANYPS5]; another type is refused
(defhle "libSceVoice" "sceVoiceGetResourceInfo" :ret :i32 :args ((info :addr))
  (let ((v (cond ((= *voice-app* 4) #x0005000400000000)
                 ((or (= *voice-app* #x08000000) (= *voice-app* #x10000000)) #x000400040004000F)
                 ((= *voice-app* #x20000000) #x0004000400040007)
                 (t 0))))
    (cond ((= *voice-init* 0) +voice-not-init+)
          ((or (= info 0) (= v 0)) +voice-argument-invalid+)
          (t (mem-write 64 info v :le) 0))))

;; [ANYPS5]: the size written 0 and this version's error answered
(defhle "libSceVoice" "sceVoiceGetMemorySize" :ret :i32
    :args ((count1 :u32) (count2 :u32) (count3 :u32) (count4 :u32) (count5 :u32) (count6 :u32) (count7 :u32)
           (count8 :u32) (count9 :u32) (size :addr))
  (cond ((= *voice-init* 0) +voice-not-init+)
        ((= size 0) +voice-argument-invalid+)
        (t (mem-write 32 size 0 :le) +voice-memory-size-version+)))

;; (port, data, size, gain *): no device behind any port
(defhle "libSceVoice" "sceVoiceDeviceInCustomerData" :ret :i32
    :args ((id :u32) (data :addr) (size :u32) (gain :addr))
  (cond ((= *voice-init* 0) +voice-not-init+)
        ((or (= data 0) (= gain 0)) +voice-argument-invalid+)
        ((or (not (voice-finite-p (mem-read 32 gain :le))) (logbitp 31 (mem-read 32 gain :le))) +voice-argument-invalid+)
        ((not (voice-port-p id)) +voice-port-invalid+)
        ((/= (aref *voice-type* id) 1) +voice-argument-invalid+)
        (t +voice-port-without-device+)))

(defhle "libSceVoice" "sceVoiceQAEnableRecording" :ret :i32 :args () (if (= *voice-init* 0) +voice-not-init+ 0))

;; voice activity detection's tuning: nothing detects here, the values are not kept
(defhle "libSceVoice" "sceVoiceVADAdjustment" :ret :void :args ((param1 :f32) (param2 :f32)) 0)
(defhle "libSceVoice" "sceVoiceVADPVTAdjustment" :ret :void
    :args ((param1 :f32) (param2 :f32) (param3 :f32) (param4 :f32))
  0)
(defhle "libSceVoice" "sceVoiceVADSetVersion" :ret :i32 :args ((version :i32))
  (if (< (wrap 32 version) 2) 0 +voice-argument-invalid+))
