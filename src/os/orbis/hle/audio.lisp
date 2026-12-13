;;;; audio.lisp - audio out's port state and pad speaker mix, and audio in: a microphone that is not there.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; libSceAudioOut's ports are services.lisp's (open, output, close); here what a game asks of a
;;;; port: its state and, for a pad speaker port, its mix level. The console here routes the main
;;;; output to stereo speakers (no headphones, no surround receiver): a main, BGM or voice port's
;;;; output is 1 (the main output) with at most 2 channels, a personal port has no output (it plays
;;;; only on headphones), a pad speaker port output 4 with 1 channel at volume 127, a vibration port
;;;; output 4 with 2 channels, an aux port the main output's; volume -1 (not reported) but for the
;;;; pad speaker; no reroute. As [KYTYPS5] src/libs/audio.cpp (AudioOutGetPortState) and
;;;; src/libs/audio_internal.h (GetPortOutput) answer for a stereo output; AudioOutPortState: output
;;;; u16 at 0, channel u8 at 2, volume s16 at 4, reroute counter u16 at 6, flag u64 at 8, 16
;;;; reserved bytes (32). A null state is INVALID_POINTER and the pad speaker's mix level (at most
;;;; 32768) is checked as [ANYPS5] core/libs/prx/libSceAudioOut/src/AudioOut.cpp has them
;;;; (sceAudioOutGetPortState, sceAudioOutSetMixLevelPadSpk); error codes [KYTYPS5] src/libs/errno.h.
;;;;
;;;; libSceAudioIn: the console has no microphone. A port opens (the games that use voice chat need
;;;; it to) as a silent device: its silent state is 1 (DEVICE_NONE), an input call returns a grain of
;;;; silence when the grain's time has passed since the last one, paced like a device. The checks of
;;;; an open (grain 128 or 256, 48 or 16 kHz, type 0..5, index 0, the format: param's low nibble 0..2
;;;; for mono, mono, stereo and bits 4..7 0 for s16 or 1 for float), handles 1..8 and the error codes
;;;; as [KYTYPS5] src/libs/audio.cpp (AudioIn, AudioInGetSilentState: DEVICE_NONE without a
;;;; recording device) and [ANYPS5] core/libs/prx/libSceAudioIn/Export.cpp (the same, a port with no
;;;; device sleeping out its grain and giving zeros) have them.

(in-package :os.orbis)

;;; ---- audio out: port state, pad speaker mix ------------------------------------------------------

(defconstant +aout-error-invalid-pointer+ #x80260004)
(defconstant +aout-error-invalid-port-type+ #x8026000A)
(defconstant +aout-error-invalid-mixlevel+ #x80260014)
(defconstant +aout-port-padspk+ 4)

(defun aout-format-channels (f)
 "the channel count of an open's format F (services.lisp)"
  (declare (type u64 f))
  (cond ((or (= f 0) (= f 3)) 1) ((or (= f 1) (= f 4)) 2) (t 8)))

(defun aout-port-open-p (h)
  (declare (type u64 h))
  (and (>= h 1) (<= h 8) (/= (aref *aout-grain* h) 0)))

(defhle "libSceAudioOut" "sceAudioOutGetPortState" :ret :i32 :args ((handle :i32) (state :addr))
  (let ((h (wrap 32 handle)))
    (cond ((= state 0) +aout-error-invalid-pointer+)
          ((not (aout-port-open-p h)) +aout-error-invalid-port+)
          (t (let* ((type (aref *aout-type* h)) (ch (aout-format-channels (aref *aout-format* h)))
                    (output 1) (chans (min ch 2)) (vol #xFFFF))
               (case type
                 (3 (setq output 0 chans 0))                  ; personal: headphones only
                 (4 (setq output 4 chans 1 vol 127))          ; pad speaker
                 (10 (setq output 4 chans 2))                 ; vibration
                 (127 (setq chans 2)))                        ; aux: the main output's channels
               (dotimes (i 4) (mem-write 64 (+ state (* 8 i)) 0 :le))
               (mem-write 16 state output :le)
               (mem-write 8 (+ state 2) chans)
               (mem-write 16 (+ state 4) vol :le)
               0)))))

(defhle "libSceAudioOut" "sceAudioOutSetMixLevelPadSpk" :ret :i32 :args ((handle :i32) (level :u32))
  (let ((h (wrap 32 handle)))
    (cond ((not (aout-port-open-p h)) +aout-error-invalid-port+)
          ((> (wrap 32 level) 32768) +aout-error-invalid-mixlevel+)
          ((/= (aref *aout-type* h) +aout-port-padspk+) +aout-error-invalid-port-type+)
          (t 0))))

;;; ---- audio out: the Ex and Sys ports, times, system state ----------------------------------------
;;; Facts from [ANYPS5] core/libs/prx/libSceAudioOut/src/AudioOut.cpp (and AudioOut2Mastering.cpp)
;;; and [KYTYPS5] src/libs/audio.cpp: an Ex port (modes 0..4, 9, 10: mask #x61F; 3, 4 and 10 at
;;; 192 kHz in grains of 1024, the others 48 kHz, 256) and a Sys port (mode 5, TrueHD: 8 channels
;;; s16 at 192 kHz, 1024) are ports of the same table, typed apart; the last output time is the
;;; process time (us) of the port's last output with data; monitors read as none (zeroed info);
;;; the loudness of silence (-70, [KYTYPS5]). An Ex or Sys close of another port, a Sys open of
;;; another mode, Configure's unknown arguments: [ANYPS5] stops there; here the codes below.

(defconstant +aout-type-ex+ #x1000)
(defconstant +aout-type-sys+ #x1001)
(defconstant +aout-error-invalid-size+ #x80260006)
(defconstant +aout-error-invalid-monitor-type+ #x8026000C)
(defconstant +aout-error-ex-invalid-mode+ #x80260015)
(defconstant +aout-error-ex-invalid-control+ #x80268009)
(defconstant +aout-error-mastering-not-initialized+ #x80260203)
(defconstant +aout-error-mastering-invalid-states-id+ #x80260204)
(declaim (type u32 *aout-mastering*))
(defparameter *aout-mastering* 0)     ; set by sceAudioOutMasteringInit (aout2.lisp)

(defun aout-open-port (type grain rate format)
 "a port of TYPE opened -> its handle, or PORT_FULL"
  (declare (type u64 type grain rate format))
  (let ((h 0))
    (dotimes (k 8) (when (and (= h 0) (= (aref *aout-grain* (+ k 1)) 0)) (setq h (+ k 1))))
    (if (= h 0)
        +aout-error-port-full+
        (progn (setf (aref *aout-grain* h) grain (aref *aout-rate* h) rate (aref *aout-type* h) type
                     (aref *aout-format* h) format (aref *aout-last* h) 0)
               h))))
(defun aout-close-typed (h type)
  (declare (type u64 h type))
  (if (and (aout-port-open-p h) (= (aref *aout-type* h) type)) (progn (setf (aref *aout-grain* h) 0) 0) +aout-error-invalid-port+))

;; (user mode)
(defhle "libSceAudioOut" "sceAudioOutExOpen" :ret :i32 :args ((user :i32) (mode :u32))
  (let ((m (wrap 32 mode)))
    (if (or (> m 10) (= (logand (ash #x61F (- m)) 1) 0))
        +aout-error-ex-invalid-mode+
        (let ((high (or (= m 3) (= m 4) (= m 10))))
          (aout-open-port +aout-type-ex+ (if high 1024 256) (if high 192000 48000) 1)))))
(defhle "libSceAudioOut" "sceAudioOutExClose" :ret :i32 :args ((h :i32)) (aout-close-typed (wrap 32 h) +aout-type-ex+))
(defhle "libSceAudioOut" "sceAudioOutSysOpen" :ret :i32 :args ((user :i32) (mode :u32))
  (if (/= (wrap 32 mode) 5) +aout-error-ex-invalid-mode+ (aout-open-port +aout-type-sys+ 1024 192000 2)))
(defhle "libSceAudioOut" "sceAudioOutSysClose" :ret :i32 :args ((h :i32)) (aout-close-typed (wrap 32 h) +aout-type-sys+))
;; (control flags mode target option)
(defhle "libSceAudioOut" "sceAudioOutExConfigureOutput" :ret :i32 :args ((control :i32) (flags :u64) (mode :u32) (target :u32) (option :u64))
  (if (/= (wrap 32 control) 0) +aout-error-ex-invalid-control+ 0))
;; (type flags mode target option): HDMI (1), TrueHD (5), to HDMI (1)
(defhle "libSceAudioOut" "sceAudioOutSysConfigureOutput" :ret :i32 :args ((type :i32) (flags :u64) (mode :u32) (target :u32) (option :u64)) 0)
;; (type index *info size): #x400 bytes
(defhle "libSceAudioOut" "sceAudioOutExGetMonitorInfo" :ret :i32 :args ((type :i32) (index :i32) (info :addr) (size :u32))
  (cond ((/= (wrap 32 type) 0) +aout-error-invalid-port+)
        ((= info 0) +aout-error-invalid-pointer+)
        ((/= (wrap 32 size) #x400) +aout-error-invalid-size+)
        (t (dotimes (k 128) (mem-write 64 (+ info (* 8 k)) 0 :le)) 0)))
;; (type *info size): HDMI (1, or 16), #x180 bytes
(defhle "libSceAudioOut" "sceAudioOutSysGetHdmiMonitorInfo" :ret :i32 :args ((type :i32) (info :addr) (size :u32))
  (cond ((= info 0) +aout-error-invalid-pointer+)
        ((/= (wrap 32 size) #x180) +aout-error-invalid-size+)
        ((and (/= (wrap 32 type) 1) (/= (wrap 32 type) 16)) +aout-error-invalid-monitor-type+)
        (t (dotimes (k 48) (mem-write 64 (+ info (* 8 k)) 0 :le)) 0)))
(defhle "libSceAudioOut" "sceAudioOutGetLastOutputTime" :ret :i32 :args ((h :i32) (out :addr))
  (cond ((= out 0) +aout-error-invalid-pointer+)
        ((not (aout-port-open-p (wrap 32 h))) +aout-error-invalid-port+)
        (t (mem-write 64 out (aref *aout-last* (wrap 32 h)) :le) 0)))
;; (*state): AudioOutSystemState {f32 loudness, 28 reserved}
(defhle "libSceAudioOut" "sceAudioOutGetSystemState" :ret :i32 :args ((state :addr))
  (if (= state 0)
      +aout-error-invalid-pointer+
      (progn (dotimes (k 4) (mem-write 64 (+ state (* 8 k)) 0 :le)) (mem-write 32 state #xC28C0000 :le) 0)))
(defhle "libSceAudioOut" "sceAudioOutSetMainOutput" :ret :i32 :args () 0)
(defhle "libSceAudioOut" "sceAudioOutGetSimulatedHandleStatusInfo" :ret :i32 :args () #x809B00FF)
(defhle "libSceAudioOut" "sceAudioOutMasteringTerm" :ret :i32 :args ()
  (if (= *aout-mastering* 0) +aout-error-mastering-not-initialized+ (progn (setq *aout-mastering* 0) 0)))
;; (*state): states id 1; its meters (compressor rms #x20 and gain #x80, 96 bytes each; the
;; limiter's peaks #xF0, #x110, #x130, 32 bytes each) cleared
(defhle "libSceAudioOut" "sceAudioOutMasteringGetState" :ret :i32 :args ((state :addr))
  (cond ((= state 0) +aout-error-invalid-pointer+)
        ((/= (mem-read 32 state :le) 1) +aout-error-mastering-invalid-states-id+)
        ((= *aout-mastering* 0) +aout-error-mastering-not-initialized+)
        (t (dotimes (k 24) (mem-write 32 (+ state #x20 (* 4 k)) 0 :le) (mem-write 32 (+ state #x80 (* 4 k)) 0 :le))
           (dotimes (k 24) (mem-write 32 (+ state #xF0 (* 4 k)) 0 :le))
           0)))
;; (AudioOutOutputParam params[] {s32 handle, void *data #x8}, num): one grain on each port, the
;; first port's time; -> the first port's samples
(defhle "libSceAudioOut" "sceAudioOutOutputs" :ret :i32 :args ((params :addr) (num :u32))
  (if (or (= params 0) (= (wrap 32 num) 0))
      +aout-error-invalid-pointer+
      (let ((bad 0))
        (dotimes (i (wrap 32 num))
          (unless (aout-port-open-p (mem-read 32 (+ params (* 16 i)) :le)) (setq bad 1)))
        (if (= bad 1)
            +aout-error-invalid-port+
            (let ((h (mem-read 32 params :le)))
              (dotimes (i (wrap 32 num))
                (when (/= (mem-read 64 (+ params (* 16 i) 8) :le) 0)
                  (setf (aref *aout-last* (mem-read 32 (+ params (* 16 i)) :le)) (floor *cpu-insns* 1600))))
              (thread-sleep (floor (* 1000000 (aref *aout-grain* h)) (aref *aout-rate* h)))
              (aref *aout-grain* h))))))

;;; ---- audio in: a silent device -----------------------------------------------------------------

(defconstant +ain-error-invalid-handle+ #x80260101)
(defconstant +ain-error-invalid-size+ #x80260102)
(defconstant +ain-error-invalid-freq+ #x80260103)
(defconstant +ain-error-invalid-type+ #x80260104)
(defconstant +ain-error-invalid-param+ #x80260106)
(defconstant +ain-error-port-full+ #x80260107)
(defconstant +ain-silent-state-device-none+ 1)

;;; ports by handle 1..8: the grain (samples, 0: closed), rate, bytes a frame, and when (guest us)
;;; the next grain is due (0: none read yet)
(declaim (type (simple-array u32 (9)) *ain-grain* *ain-rate* *ain-frame*) (type (simple-array u64 (9)) *ain-next*))
(defparameter *ain-grain* (make-array 9 :element-type 'u32 :initial-element 0))
(defparameter *ain-rate* (make-array 9 :element-type 'u32 :initial-element 0))
(defparameter *ain-frame* (make-array 9 :element-type 'u32 :initial-element 0))
(defparameter *ain-next* (make-array 9 :element-type 'u64 :initial-element 0))

(defun ain-open-p (h) (declare (type u64 h)) (and (>= h 1) (<= h 8) (/= (aref *ain-grain* h) 0)))

(defun ain-open (type index len freq p)
 "a port opened -> its handle, or the error"
  (declare (type u64 type index len freq p))
  (let ((h 0))
    (dotimes (k 8) (when (and (= h 0) (= (aref *ain-grain* (+ k 1)) 0)) (setq h (+ k 1))))
    (cond ((and (/= len 256) (/= len 128)) +ain-error-invalid-size+)
          ((and (/= freq 48000) (/= freq 16000)) +ain-error-invalid-freq+)
          ((> (wrap 32 type) 5) +ain-error-invalid-type+)
          ((/= (wrap 32 index) 0) +ain-error-invalid-param+)
          ((or (> (logand p #xF) 2) (and (/= (logand p #xF0) 0) (/= (logand p #xF0) #x10)))
           +ain-error-invalid-param+)
          ((= h 0) +ain-error-port-full+)
          (t (setf (aref *ain-grain* h) len (aref *ain-rate* h) freq (aref *ain-next* h) 0
                   (aref *ain-frame* h) (* (if (= (logand p #xF) 2) 2 1) (if (= (logand p #xF0) #x10) 4 2)))
             h))))
(defhle "libSceAudioIn" "sceAudioInOpen" :ret :i32 :args ((user :i32) (type :u32) (index :u32) (len :u32) (freq :u32) (param :u32))
  (ain-open type index (wrap 32 len) (wrap 32 freq) (wrap 32 param)))
;; the asynchronous port: 128 samples at 48 kHz only, then the same checks ([ANYPS5]
;; sceAudioInAsyncOpen); its input is paced the same
(defhle "libSceAudioIn" "sceAudioInAsyncOpen" :ret :i32 :args ((user :i32) (type :u32) (index :u32) (len :u32) (freq :u32) (param :u32))
  (cond ((/= (wrap 32 freq) 48000) +ain-error-invalid-freq+)
        ((/= (wrap 32 len) 128) +ain-error-invalid-size+)
        (t (ain-open type index 128 48000 (wrap 32 param)))))

(defhle "libSceAudioIn" "sceAudioInClose" :ret :i32 :args ((handle :i32))
  (let ((h (wrap 32 handle)))
    (if (ain-open-p h) (progn (setf (aref *ain-grain* h) 0) 0) +ain-error-invalid-handle+)))

(defhle "libSceAudioIn" "sceAudioInGetSilentState" :ret :i32 :args ((handle :i32))
  (if (ain-open-p (wrap 32 handle)) +ain-silent-state-device-none+ +ain-error-invalid-handle+))

(defun ain-fill (h dest)
 "a grain of silence at DEST -> the samples"
  (declare (type u64 h dest))
  (dotimes (i (* (aref *ain-grain* h) (aref *ain-frame* h))) (mem-write 8 (+ dest i) 0))
  (aref *ain-grain* h))

;; (handle dest): a grain of silence once its time has come (the thread sleeps until then); a null
;; DEST drops what was queued and restarts the pacing
(defhle "libSceAudioIn" "sceAudioInInput" :ret :i32 :args ((handle :i32) (dest :addr))
  (let ((h (wrap 32 handle)))
    (cond ((not (ain-open-p h)) +ain-error-invalid-handle+)
          ((= (thread-phase) 1) (thread-sleep 0) (ain-fill h dest))
          ((= dest 0) (setf (aref *ain-next* h) 0) 0)
          (t (let* ((now (guest-usec)) (wake (max now (aref *ain-next* h))))
               (setf (aref *ain-next* h) (+ wake (floor (* 1000000 (aref *ain-grain* h)) (aref *ain-rate* h))))
               (if (> wake now)
                   (progn (thread-sleep (- wake now))
                          ;; blocked: the call is made again when the thread wakes
                          (if (= (thread-phase) 1) 0 (ain-fill h dest)))
                   (ain-fill h dest)))))))

;;; ---- audio in: the other opens, gains, device settings -------------------------------------------
;;; Facts from [ANYPS5] core/libs/prx/libSceAudioIn/Export.cpp (and [KYTYPS5] src/libs/audio.cpp
;;; AudioInHqOpen): the Ex opens are the open (the extra argument not read); the HQ open is 128
;;; samples at 48 kHz, param 2; the device opens check type (0..5), rate (16 or 48 kHz) and length
;;; (128 or 256) only; the gain reads 1.0; no reroutes; a pad's microphone is not the pad's
;;; embedded one... answered 0 for an open port, INVALID_STATE (#x80260109) otherwise, as
;;; [ANYPS5]; device mute and mic level check their device type (INVALID_DEVICE #x8026010F) and
;;; set nothing (there is no device); the mode (sceAudioInSetMode2 mode 0) is kept.

(defconstant +ain-error-invalid-pointer+ #x80260105)
(defconstant +ain-error-invalid-state+ #x80260109)
(defconstant +ain-error-invalid-device+ #x8026010F)
(declaim (type u64 *ain-mode*))
(defparameter *ain-mode* 0)

(defhle "libSceAudioIn" "sceAudioInInit" :ret :i32 :args () 0)
;; (user type index extra len freq param)
(defhle "libSceAudioIn" "sceAudioInOpenEx" :ret :i32 :args ((user :i32) (type :u32) (index :u32) (extra :u32) (len :u32) (freq :u32) (param :u32))
  (ain-open type index (wrap 32 len) (wrap 32 freq) (wrap 32 (stack-arg 0))))
(defhle "libSceAudioIn" "sceAudioInHqOpenEx" :ret :i32 :args ((user :i32) (type :u32) (index :u32) (extra :u32) (len :u32) (freq :u32) (param :u32))
  (ain-open type index (wrap 32 len) (wrap 32 freq) (wrap 32 (stack-arg 0))))
(defhle "libSceAudioIn" "sceAudioInHqOpen" :ret :i32 :args ((user :i32) (type :u32) (index :u32) (len :u32) (freq :u32) (param :u32))
  (cond ((/= (wrap 32 freq) 48000) +ain-error-invalid-freq+)
        ((/= (wrap 32 len) 128) +ain-error-invalid-size+)
        ((/= (wrap 32 param) 2) +ain-error-invalid-param+)
        (t (ain-open type index 128 48000 2))))
(defun ain-device-open (type len freq p)
  (declare (type u64 type len freq p))
  (cond ((> type 5) +ain-error-invalid-type+)
        ((and (/= freq 48000) (/= freq 16000)) +ain-error-invalid-freq+)
        ((and (/= len 256) (/= len 128)) +ain-error-invalid-size+)
        (t (ain-open 0 0 len freq p))))
;; (user type device len freq param)
(defhle "libSceAudioIn" "sceAudioInDeviceIdOpen" :ret :i32 :args ((user :i32) (type :u32) (dev :u32) (len :u32) (freq :u32) (param :u32))
  (ain-device-open (wrap 32 type) (wrap 32 len) (wrap 32 freq) (wrap 32 param)))
(defhle "libSceAudioIn" "sceAudioInDeviceIdHqOpen" :ret :i32 :args ((user :i32) (type :u32) (dev :u32) (len :u32) (freq :u32) (param :u32))
  (ain-device-open (wrap 32 type) (wrap 32 len) (wrap 32 freq) (wrap 32 param)))
;; (user device len freq param): type 4
(defhle "libSceAudioIn" "sceAudioInDeviceHqOpen" :ret :i32 :args ((user :i32) (dev :u32) (len :u32) (freq :u32) (param :u32))
  (ain-device-open 4 (wrap 32 len) (wrap 32 freq) (wrap 32 param)))

(defhle "libSceAudioIn" "sceAudioInGetGain" :ret :i32 :args ((h :i32) (gain :addr))
  (cond ((= gain 0) +ain-error-invalid-pointer+)
        (t (mem-write 32 gain #x3F800000 :le)
           (if (ain-open-p (wrap 32 h)) 0 +ain-error-invalid-handle+))))
(defhle "libSceAudioIn" "sceAudioInGetRerouteCount" :ret :i32 :args ((h :i32)) (if (ain-open-p (wrap 32 h)) 0 +ain-error-invalid-handle+))
;; (handle *info): the info's layout is not known: left as it is
(defhle "libSceAudioIn" "sceAudioInGetHandleStatusInfo" :ret :i32 :args ((h :i32) (info :addr)) (if (ain-open-p (wrap 32 h)) 0 +ain-error-invalid-handle+))
(defhle "libSceAudioIn" "sceAudioInIsPadEmbeddedMic" :ret :i32 :args ((h :i32)) (if (ain-open-p (logand h #xFF)) 0 +ain-error-invalid-state+))
(defhle "libSceAudioIn" "sceAudioInIsSharedDevice" :ret :i32 :args ((h :i32)) (if (ain-open-p (logand h #xFF)) 0 +ain-error-invalid-state+))
;; (type device mute): types 1..7 but 5
(defhle "libSceAudioIn" "sceAudioInSetDeviceMuteStatus" :ret :i32 :args ((type :i32) (dev :u64) (mute :i32))
  (let ((i (logand type #x7FFFFFFF)))
    (if (or (= i 0) (> (- i 1) 6) (= (logand (ash #x6F (- 1 i)) 1) 0)) +ain-error-invalid-device+ 0)))
;; (type device level ...): level 0..100, types 1..4
(defhle "libSceAudioIn" "sceAudioInSetMicLevel" :ret :i32 :args ((type :i32) (dev :u64) (level :i32) (arg4 :i32) (arg5 :i32))
  (cond ((> (wrap 32 level) 100) +ain-error-invalid-param+)
        ((or (< (wrap 32 type) 1) (> (wrap 32 type) 4)) +ain-error-invalid-device+)
        (t 0)))
(defhle "libSceAudioIn" "sceAudioInSetMode2" :ret :i32 :args ((mode :i32) (value :i32) (arg :addr))
  (when (= (wrap 32 mode) 0) (setq *ain-mode* (wrap 32 value)))
  0)
(defhle "libSceAudioIn" "sceAudioInSetNoiseGateThreshold" :ret :i32 :args () 0)
;; (user len freq param): a virtual microphone's checks; none is made (no behaviour known past them)
(defhle "libSceAudioIn" "sceAudioInVmicCreate" :ret :i32 :args ((user :i32) (len :u32) (freq :u32) (param :u32))
  (cond ((and (/= (wrap 32 len) 256) (/= (wrap 32 len) 128)) +ain-error-invalid-size+)
        ((and (/= (wrap 32 freq) 48000) (/= (wrap 32 freq) 16000)) +ain-error-invalid-freq+)
        (t 0)))
(defhle "libSceAudioIn" "sceAudioInDeviceIdAsyncOpen" :ret :i32 :args ((user :i32) (type :u32) (dev :u32) (len :u32) (freq :u32) (param :u32))
  (ain-device-open (wrap 32 type) (wrap 32 len) (wrap 32 freq) (wrap 32 param)))
;; (user type device extra len freq param)
(defhle "libSceAudioIn" "sceAudioInDeviceOpenEx" :ret :i32 :args ((user :i32) (type :u32) (dev :u32) (extra :u32) (len :u32) (freq :u32) (param :u32))
  (ain-device-open (wrap 32 type) (wrap 32 len) (wrap 32 freq) (wrap 32 (stack-arg 0))))

(defhle "libSceAudioIn" "sceAudioInSetMicrophoneLevel" :ret :i32 :args ((type :i32) (dev :u64) (level :i32) (arg :i32))
  (cond ((> (wrap 32 level) 100) +ain-error-invalid-param+)
        ((or (< (wrap 32 type) 1) (> (wrap 32 type) 4)) +ain-error-invalid-device+)
        (t 0)))
(defhle "libSceAudioIn" "sceAudioInSetMode" :ret :i32 :args ((mode :i32) (value :i32))
  (when (= (wrap 32 mode) 0) (setq *ain-mode* (wrap 32 value)))
  0)
(defhle "libSceAudioIn" "sceAudioInSetUserMute" :ret :i32 :args ((type :i32) (dev :u64) (mute :i32))
  (let ((i (logand type #x7FFFFFFF)))
    (if (or (= i 0) (> (- i 1) 6) (= (logand (ash #x6F (- 1 i)) 1) 0)) +ain-error-invalid-device+ 0)))

;;; ---- libSceAudioIn: the functions with no known behaviour (no source implements them)
(defhle-todo "libSceAudioIn"
  "sceAudioInChangeAppModuleState" :ret :i32 :args ()
  "sceAudioInCountPorts" :ret :i32 :args ((type :i16) (index :i16) (arg3 :i16) (arg4 :i32))
  "sceAudioInExtClose" :ret :i32 :args ()
  "sceAudioInExtCtrl" :ret :i32 :args ()
  "sceAudioInExtInput" :ret :i32 :args ()
  "sceAudioInExtOpen" :ret :i32 :args ()
  "sceAudioInExtSetAecMode" :ret :i32 :args ()
  "sceAudioInInputs" :ret :i32 :args ()
  "sceAudioInSetCompressorPreGain" :ret :i32 :args ()
  "sceAudioInSetConnections" :ret :i32 :args ()
  "sceAudioInSetConnectionsForUser" :ret :i32 :args ()
  "sceAudioInSetDevConnection" :ret :i32 :args ()
  "sceAudioInSetFocusForUser" :ret :i32 :args ()
  "sceAudioInSetPortConnections" :ret :i32 :args ()
  "sceAudioInSetPortStatuses" :ret :i32 :args ()
  "sceAudioInSetSparkParam" :ret :i32 :args ()
  "sceAudioInSetSparkSideTone" :ret :i32 :args ()
  "sceAudioInSetUsbGain" :ret :i32 :args ()
  "sceAudioInVmicDestroy" :ret :i32 :args ()
  "sceAudioInVmicGetStatus" :ret :i32 :args ()
  "sceAudioInVmicSetMute" :ret :i32 :args ()
  "sceAudioInVmicWrite" :ret :i32 :args ())

;;; ---- libSceAudioSystem: the system audio server's own library. Neither source implements any of
;;; it (no name known of the first 28; the others declared only), so all logged and answering 0
(defhle-todo "libSceAudioSystem"
  "#-e5aJEqL34Y" :ret :i32 :args ()
  "#17nOsxccH5o" :ret :i32 :args ()
  "#2bKJUeywpeY" :ret :i32 :args ()
  "#3HOelmA2vcw" :ret :i32 :args ()
  "#5SM0uQwcgTQ" :ret :i32 :args ()
  "#5oOYYvwIb0k" :ret :i32 :args ()
  "#6PGbkl6OnvE" :ret :i32 :args ()
  "#9QaKJdd7jKk" :ret :i32 :args ()
  "#B-JyTVr90kc" :ret :i32 :args ()
  "#Fd9u7-OKW+Q" :ret :i32 :args ()
  "#FkFcs7NTFDo" :ret :i32 :args ((value :addr))
  "#GUtNdBeMrcM" :ret :i32 :args ()
  "#HxLyu3KUv5U" :ret :i32 :args ()
  "#IiO+DdVz-4E" :ret :i32 :args ()
  "#J2Fx9JLKcqU" :ret :i32 :args ()
  "#Met2nIMg+Ng" :ret :i32 :args ()
  "#WRDd2feDYzg" :ret :i32 :args ()
  "#c4m3OSO0lj8" :ret :i32 :args ()
  "#ds20PmJfSSk" :ret :i32 :args ((value :i32))
  "#hjlhfF8Voz0" :ret :i32 :args ()
  "#jLjHQbmK9+A" :ret :i32 :args ()
  "#jZPcy9MG4w0" :ret :i32 :args ()
  "#lSatNsWSmps" :ret :i32 :args ()
  "#ltR0PMUM270" :ret :i32 :args ()
  "#mS9gpe47Eio" :ret :i32 :args ((value :addr))
  "#tHodLaUv04w" :ret :i32 :args ()
  "#uoPBJTVWhrg" :ret :i32 :args ((value :i32))
  "#xG7GUeOKtBM" :ret :i32 :args ()
  "sceAudioOutServerBusGetIoParam" :ret :i32 :args ()
  "sceAudioOutServerGetOption" :ret :i32 :args ()
  "sceAudioSystemInit" :ret :i32 :args ()
  "sceAudioSystemProcessAdd" :ret :i32 :args ()
  "sceAudioSystemProcessRemove" :ret :i32 :args ()
  "sceAudioSystemProcessResume" :ret :i32 :args ()
  "sceAudioSystemProcessSuspend" :ret :i32 :args ()
  "sceAudioSystemSystemResume" :ret :i32 :args ()
  "sceAudioSystemSystemSuspend" :ret :i32 :args ()
  "sceAudioSystemTerminate" :ret :i32 :args ())
