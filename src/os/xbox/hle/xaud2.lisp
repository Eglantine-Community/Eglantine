;;;; xaud2.lisp - xaudio2_9.dll's flat engine, voices and render, on a null sink (state and counters only).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (commit 04b83c3: src/shims/xaudio2_shim.cpp, xaudio2_9.def, the ABI in
;;;; include/blackwall/audio/xaudio2_abi.h). The exports of xaudio2_9.def are the shim's C ABI, not the COM
;;;; interface: handles are 64-bit values, the structs have natural alignment (no packing). This file has bodies
;;;; for 21 of the 23 (all but XAudio2Create, @1, and Xma2DecodePacket, @23).
;;;; - Handles: an engine and a voice are ids from one counter that starts at 1.
;;;; - CreateEngine: out null -> E_INVALIDARG. The engine starts running, 2 channels at 48000 Hz.
;;;; - DestroyEngine, StartEngine, StopEngine, GetPerformanceData: an unknown engine -> E_HANDLE. DestroyEngine
;;;;   destroys the engine's voices.
;;;; - CreateMasteringVoice: out null -> E_INVALIDARG; channels 0 -> 2, rate 0 -> 48000; the engine's master.
;;;;   CreateSubmixVoice: out null, channels 0 or rate 0 -> E_INVALIDARG. Both are started.
;;;; - CreateSourceVoice: format, out null, channels 0 or rate 0 -> E_INVALIDARG; a tag other than PCM (1) or
;;;;   float (3) -> E_NOTIMPL, counted (the shim takes XMA2 (0x166) here; this file refuses it, see below);
;;;;   max ratio <= 0 -> 2.0.
;;;; - DestroyVoice, VoiceStart, VoiceStop, VoiceGetState, VoiceSetVolume, VoiceGetVolume,
;;;;   VoiceSetFrequencyRatio, VoiceGetFrequencyRatio, VoiceSetOutputMatrix, VoiceFlushSourceBuffers: an unknown
;;;;   voice -> E_HANDLE. The getters with an out pointer: null -> E_INVALIDARG.
;;;; - VoiceSetFrequencyRatio: ratio <= 0 -> E_INVALIDARG; a ratio above the voice's maximum is clamped to it.
;;;; - VoiceSetOutputMatrix: level matrix null, or source or destination channels 0 -> E_INVALIDARG.
;;;; - VoiceSubmitSourceBuffer: buffer null, data null or 0 bytes -> E_INVALIDARG; a source voice only (else
;;;;   E_INVALIDARG); float: bytes / (4 * channels) frames, PCM of 16 bits: bytes / (2 * channels), other PCM
;;;;   E_NOTIMPL; 0 frames -> E_INVALIDARG. The buffer's context is kept for GetState.
;;;; - VoiceGetState: {CurrentBufferContext (front buffer's, else null), BuffersQueued, SamplesPlayed}.
;;;; - RenderAudioFrames: frame count 0 or out null -> E_INVALIDARG; a capacity below frames * channels samples ->
;;;;   E_INVALIDARG. The output is silence. A stopped engine renders nothing else. A running engine plays each
;;;;   playing source voice: its queue advances by frames * source rate / engine rate, the playhead counts source
;;;;   frames, a finished buffer leaves the queue, and the engine counts the frames.
;;;; - GetPerformanceData: counts of the engine's source and submix voices (an active source voice is playing with
;;;;   a queued buffer; every submix counts as active), and the frames rendered.
;;;;
;;;; Ours: the null sink. Nothing is mixed: no volume, filter, effect, output matrix or send is applied, and the
;;;; frequency ratio is stored but does not change the playback rate (*ours*). 4 engines, 64 voices and 8 queued
;;;; buffers per voice at most; beyond these E_OUTOFMEMORY, counted in xaud2-refused. Refused, counted, and
;;;; named: an XMA2 source voice (E_NOTIMPL: the WMA Pro decoder is not described here), WriteWavFile (a host file:
;;;; E_NOTIMPL after its argument checks), and Xma2DecodePacket (its decoder is left). The COM XAudio2Create is left
;;;; as a stub: its IXAudio2 and voice vtables are a separate piece of work.
;;;;
;;;; The float arguments (volume, ratio, max ratio) are their bit patterns, so comparisons use core's FLT and FLE
;;;; of the :f32 format.

(in-package :os.xbox)

(defconstant +x2-engines+ 4)
(defconstant +x2-voices+ 64)
(defconstant +x2-queue+ 8)

(declaim (type (simple-array u8 (4)) *x2-e-used* *x2-e-run*)
         (type (simple-array u64 (4)) *x2-e-id* *x2-e-master* *x2-e-frames*)
         (type (simple-array u32 (4)) *x2-e-ch* *x2-e-rate*))
(defparameter *x2-e-used* (make-array 4 :element-type 'u8 :initial-element 0))
(defparameter *x2-e-run* (make-array 4 :element-type 'u8 :initial-element 0))
(defparameter *x2-e-id* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *x2-e-master* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *x2-e-frames* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *x2-e-ch* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *x2-e-rate* (make-array 4 :element-type 'u32 :initial-element 0))

(declaim (type (simple-array u8 (64)) *x2-v-used* *x2-v-kind* *x2-v-play*)
         (type (simple-array u64 (64)) *x2-v-id* *x2-v-eng* *x2-v-samples* *x2-v-acc*)
         (type (simple-array u32 (64)) *x2-v-tag* *x2-v-ch* *x2-v-rate* *x2-v-bits* *x2-v-vol* *x2-v-ratio*
                                       *x2-v-maxr* *x2-v-msrc* *x2-v-mdst* *x2-v-qn* *x2-v-qh*))
(defparameter *x2-v-used* (make-array 64 :element-type 'u8 :initial-element 0))
(defparameter *x2-v-kind* (make-array 64 :element-type 'u8 :initial-element 0))
(defparameter *x2-v-play* (make-array 64 :element-type 'u8 :initial-element 0))
(defparameter *x2-v-id* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *x2-v-eng* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *x2-v-samples* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *x2-v-acc* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *x2-v-tag* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *x2-v-ch* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *x2-v-rate* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *x2-v-bits* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *x2-v-vol* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *x2-v-ratio* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *x2-v-maxr* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *x2-v-msrc* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *x2-v-mdst* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *x2-v-qn* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *x2-v-qh* (make-array 64 :element-type 'u32 :initial-element 0))

(declaim (type (simple-array u32 (512)) *x2-q-frames* *x2-q-frac*) (type (simple-array u64 (512)) *x2-q-ctx*))
(defparameter *x2-q-frames* (make-array 512 :element-type 'u32 :initial-element 0))
(defparameter *x2-q-frac* (make-array 512 :element-type 'u32 :initial-element 0))
(defparameter *x2-q-ctx* (make-array 512 :element-type 'u64 :initial-element 0))

(declaim (type u64 *x2-next* *x2-refused*))
(defparameter *x2-next* 1)
(defparameter *x2-refused* 0)

(defun xaud2-reset ()
  (dotimes (i +x2-engines+)
    (setf (aref *x2-e-used* i) 0 (aref *x2-e-run* i) 0 (aref *x2-e-id* i) 0 (aref *x2-e-master* i) 0
          (aref *x2-e-frames* i) 0 (aref *x2-e-ch* i) 0 (aref *x2-e-rate* i) 0))
  (dotimes (v +x2-voices+)
    (setf (aref *x2-v-used* v) 0 (aref *x2-v-kind* v) 0 (aref *x2-v-play* v) 0 (aref *x2-v-id* v) 0
          (aref *x2-v-eng* v) 0 (aref *x2-v-samples* v) 0 (aref *x2-v-acc* v) 0 (aref *x2-v-tag* v) 0
          (aref *x2-v-ch* v) 0 (aref *x2-v-rate* v) 0 (aref *x2-v-bits* v) 0 (aref *x2-v-vol* v) 0
          (aref *x2-v-ratio* v) 0 (aref *x2-v-maxr* v) 0 (aref *x2-v-msrc* v) 0 (aref *x2-v-mdst* v) 0
          (aref *x2-v-qn* v) 0 (aref *x2-v-qh* v) 0))
  (dotimes (e 512)
    (setf (aref *x2-q-frames* e) 0 (aref *x2-q-frac* e) 0 (aref *x2-q-ctx* e) 0))
  (setq *x2-next* 1 *x2-refused* 0)
  nil)

(defun x2-eng (h)
  "the index of the engine with handle H, -1 when none"
  (declare (type u64 h))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (i +x2-engines+)
      (when (and (= (aref *x2-e-used* i) 1) (= (aref *x2-e-id* i) h)) (setq r i)))
    r))

(defun x2-voice (h)
  "the index of the voice with handle H, -1 when none"
  (declare (type u64 h))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (v +x2-voices+)
      (when (and (= (aref *x2-v-used* v) 1) (= (aref *x2-v-id* v) h)) (setq r v)))
    r))

(defun x2-free-eng ()
  "a free engine slot, -1 when none"
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (i +x2-engines+)
      (when (and (< r 0) (= (aref *x2-e-used* i) 0)) (setq r i)))
    r))

(defun x2-free-voice ()
  "a free voice slot, -1 when none"
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (v +x2-voices+)
      (when (and (< r 0) (= (aref *x2-v-used* v) 0)) (setq r v)))
    r))

(defun x2-new-handle ()
  (let ((h *x2-next*))
    (declare (type u64 h))
    (setq *x2-next* (+ h 1))
    h))

(defun x2-drain (v n)
  "the first N source frames of voice V's queue are played; a finished buffer leaves the queue"
  (declare (type u32 v) (type u64 n))
  (let ((left n))
    (declare (type u64 left))
    (loop while (and (> left 0) (> (aref *x2-v-qn* v) 0)) do
      (let* ((e (+ (* v +x2-queue+) (aref *x2-v-qh* v)))
             (remain (- (aref *x2-q-frames* e) (aref *x2-q-frac* e)))
             (take (min left remain)))
        (declare (type u32 e) (type u64 remain take))
        (setf (aref *x2-q-frac* e) (+ (aref *x2-q-frac* e) take))
        (setf (aref *x2-v-samples* v) (+ (aref *x2-v-samples* v) take))
        (setq left (- left take))
        (when (= (aref *x2-q-frac* e) (aref *x2-q-frames* e))
          (setf (aref *x2-v-qh* v) (mod (+ (aref *x2-v-qh* v) 1) +x2-queue+))
          (setf (aref *x2-v-qn* v) (- (aref *x2-v-qn* v) 1)))))
    nil))

(defun x2-consume (eng frames rate)
  "one render of FRAMES output frames at RATE on engine ENG: each playing source voice advances"
  (declare (type u64 eng frames) (type u32 rate))
  (dotimes (v +x2-voices+)
    (when (and (= (aref *x2-v-used* v) 1) (= (aref *x2-v-kind* v) 2) (= (aref *x2-v-eng* v) eng)
               (= (aref *x2-v-play* v) 1) (> (aref *x2-v-qn* v) 0))
      (let ((total (+ (aref *x2-v-acc* v) (* frames (aref *x2-v-rate* v)))))
        (declare (type u64 total))
        (setf (aref *x2-v-acc* v) (mod total rate))
        (x2-drain v (floor total rate)))))
  nil)

(defun x2-clear-engine-voices (eng)
  "the voices of engine ENG go, and the engine's master with them"
  (declare (type u64 eng))
  (dotimes (v +x2-voices+)
    (when (and (= (aref *x2-v-used* v) 1) (= (aref *x2-v-eng* v) eng))
      (setf (aref *x2-v-used* v) 0 (aref *x2-v-qn* v) 0 (aref *x2-v-qh* v) 0))))

(defun x2-voice-frames (v bytes)
  "the frames of a submitted buffer of BYTES bytes on voice V, 0 when the format is not one the null sink takes"
  (declare (type u32 v) (type u64 bytes))
  (let ((ch (aref *x2-v-ch* v)))
    (declare (type u64 ch))
    (cond ((= (aref *x2-v-tag* v) 3) (floor bytes (* 4 ch)))
          ((and (= (aref *x2-v-tag* v) 1) (= (aref *x2-v-bits* v) 16)) (floor bytes (* 2 ch)))
          (t 0))))

(defxhle "xaudio2_9.dll" "XAudio2CreateEngine"
  (cond ((= out-engine 0) +e-invalidarg+)
        ((< (x2-free-eng) 0) (setq *x2-refused* (+ *x2-refused* 1)) +e-outofmemory+)
        (t (let ((i (x2-free-eng)) (h (x2-new-handle)))
             (declare (type (signed-byte 32) i) (type u64 h))
             (setf (aref *x2-e-used* i) 1 (aref *x2-e-run* i) 1 (aref *x2-e-id* i) h (aref *x2-e-master* i) 0
                   (aref *x2-e-frames* i) 0 (aref *x2-e-ch* i) 2 (aref *x2-e-rate* i) 48000)
             (mem-write 64 out-engine h :le)
             0))))

(defxhle "xaudio2_9.dll" "XAudio2DestroyEngine"
  (let ((i (x2-eng engine)))
    (declare (type (signed-byte 32) i))
    (if (< i 0)
        +e-handle+
        (progn (x2-clear-engine-voices engine)
               (setf (aref *x2-e-used* i) 0 (aref *x2-e-run* i) 0)
               0))))

(defxhle "xaudio2_9.dll" "XAudio2StartEngine"
  (let ((i (x2-eng engine)))
    (declare (type (signed-byte 32) i))
    (if (< i 0) +e-handle+ (progn (setf (aref *x2-e-run* i) 1) 0))))

(defxhle "xaudio2_9.dll" "XAudio2StopEngine"
  (let ((i (x2-eng engine)))
    (declare (type (signed-byte 32) i))
    (if (< i 0) +e-handle+ (progn (setf (aref *x2-e-run* i) 0) 0))))

(defxhle "xaudio2_9.dll" "XAudio2GetPerformanceData"
  (let ((i (x2-eng engine)) (act 0) (tot 0) (sub 0))
    (declare (type (signed-byte 32) i) (type u32 act tot sub))
    (cond ((= out-data 0) +e-invalidarg+)
          ((< i 0) +e-handle+)
          (t (dotimes (v +x2-voices+)
               (when (and (= (aref *x2-v-used* v) 1) (= (aref *x2-v-eng* v) engine))
                 (cond ((= (aref *x2-v-kind* v) 2)
                        (setq tot (+ tot 1))
                        (when (and (= (aref *x2-v-play* v) 1) (> (aref *x2-v-qn* v) 0)) (setq act (+ act 1))))
                       ((= (aref *x2-v-kind* v) 1) (setq sub (+ sub 1))))))
             (mem-write 64 out-data 0 :le)
             (mem-write 64 (+ out-data 8) 0 :le)
             (mem-write 32 (+ out-data 16) act :le)
             (mem-write 32 (+ out-data 20) tot :le)
             (mem-write 32 (+ out-data 24) sub :le)
             (mem-write 32 (+ out-data 28) 0 :le)
             (mem-write 64 (+ out-data 32) (aref *x2-e-frames* i) :le)
             0))))

(defxhle "xaudio2_9.dll" "XAudio2CreateMasteringVoice"
  (let ((i (x2-eng engine)) (v (x2-free-voice)) (id 0))
    (declare (type (signed-byte 32) i v) (type u64 id))
    (cond ((= out-voice 0) +e-invalidarg+)
          ((< i 0) +e-handle+)
          ((< v 0) (setq *x2-refused* (+ *x2-refused* 1)) +e-outofmemory+)
          (t (setq id (x2-new-handle))
             (setf (aref *x2-e-ch* i) (if (= input-channels 0) 2 input-channels)
                   (aref *x2-e-rate* i) (if (= input-sample-rate 0) 48000 input-sample-rate))
             (setf (aref *x2-v-used* v) 1 (aref *x2-v-kind* v) 0 (aref *x2-v-play* v) 1 (aref *x2-v-id* v) id
                   (aref *x2-v-eng* v) engine (aref *x2-v-samples* v) 0 (aref *x2-v-acc* v) 0
                   (aref *x2-v-tag* v) 3 (aref *x2-v-ch* v) (aref *x2-e-ch* i) (aref *x2-v-rate* v) (aref *x2-e-rate* i)
                   (aref *x2-v-bits* v) 32 (aref *x2-v-vol* v) #x3F800000 (aref *x2-v-ratio* v) #x3F800000
                   (aref *x2-v-maxr* v) #x40000000 (aref *x2-v-msrc* v) 0 (aref *x2-v-mdst* v) 0
                   (aref *x2-v-qn* v) 0 (aref *x2-v-qh* v) 0)
             (setf (aref *x2-e-master* i) id)
             (mem-write 64 out-voice id :le)
             0))))

(defxhle "xaudio2_9.dll" "XAudio2CreateSubmixVoice"
  (let ((i (x2-eng engine)) (v (x2-free-voice)) (id 0))
    (declare (type (signed-byte 32) i v) (type u64 id))
    (cond ((or (= out-voice 0) (= input-channels 0) (= input-sample-rate 0)) +e-invalidarg+)
          ((< i 0) +e-handle+)
          ((< v 0) (setq *x2-refused* (+ *x2-refused* 1)) +e-outofmemory+)
          (t (setq id (x2-new-handle))
             (setf (aref *x2-v-used* v) 1 (aref *x2-v-kind* v) 1 (aref *x2-v-play* v) 1 (aref *x2-v-id* v) id
                   (aref *x2-v-eng* v) engine (aref *x2-v-samples* v) 0 (aref *x2-v-acc* v) 0
                   (aref *x2-v-tag* v) 3 (aref *x2-v-ch* v) input-channels (aref *x2-v-rate* v) input-sample-rate
                   (aref *x2-v-bits* v) 32 (aref *x2-v-vol* v) #x3F800000 (aref *x2-v-ratio* v) #x3F800000
                   (aref *x2-v-maxr* v) #x40000000 (aref *x2-v-msrc* v) 0 (aref *x2-v-mdst* v) 0
                   (aref *x2-v-qn* v) 0 (aref *x2-v-qh* v) 0)
             (mem-write 64 out-voice id :le)
             0))))

(defxhle "xaudio2_9.dll" "XAudio2CreateSourceVoice"
  (let ((i (x2-eng engine)) (v (x2-free-voice)) (id 0) (tag 0) (ch 0) (rate 0) (bits 0))
    (declare (type (signed-byte 32) i v) (type u64 id tag ch rate bits))
    ;; the format is read only once its pointer is known to be set
    (when (and (/= format 0) (/= out-voice 0))
      (setq tag (mem-read 16 format :le) ch (mem-read 16 (+ format 2) :le)
            rate (mem-read 32 (+ format 4) :le) bits (mem-read 16 (+ format 8) :le)))
    (cond ((or (= format 0) (= out-voice 0) (= ch 0) (= rate 0)) +e-invalidarg+)
          ((and (/= tag 1) (/= tag 3))
           (setq *x2-refused* (+ *x2-refused* 1))
           +e-notimpl+)
          ((< i 0) +e-handle+)
          ((< v 0) (setq *x2-refused* (+ *x2-refused* 1)) +e-outofmemory+)
          (t (setq id (x2-new-handle))
             (setf (aref *x2-v-used* v) 1 (aref *x2-v-kind* v) 2 (aref *x2-v-play* v) 0 (aref *x2-v-id* v) id
                   (aref *x2-v-eng* v) engine (aref *x2-v-samples* v) 0 (aref *x2-v-acc* v) 0
                   (aref *x2-v-tag* v) tag (aref *x2-v-ch* v) ch (aref *x2-v-rate* v) rate
                   (aref *x2-v-bits* v) bits (aref *x2-v-vol* v) #x3F800000 (aref *x2-v-ratio* v) #x3F800000
                   (aref *x2-v-maxr* v) (if (= (flt :f32 0 max-frequency-ratio) 1) max-frequency-ratio #x40000000)
                   (aref *x2-v-msrc* v) 0 (aref *x2-v-mdst* v) 0 (aref *x2-v-qn* v) 0 (aref *x2-v-qh* v) 0)
             (mem-write 64 out-voice id :le)
             0))))

(defxhle "xaudio2_9.dll" "XAudio2DestroyVoice"
  (let ((v (x2-voice voice)))
    (declare (type (signed-byte 32) v))
    (if (< v 0)
        +e-handle+
        (let ((i (x2-eng (aref *x2-v-eng* v))))
          (declare (type (signed-byte 32) i))
          (when (and (>= i 0) (= (aref *x2-e-master* i) voice)) (setf (aref *x2-e-master* i) 0))
          (setf (aref *x2-v-used* v) 0 (aref *x2-v-qn* v) 0 (aref *x2-v-qh* v) 0)
          0))))

(defxhle "xaudio2_9.dll" "XAudio2VoiceStart"
  (let ((v (x2-voice voice)))
    (declare (type (signed-byte 32) v))
    (if (< v 0) +e-handle+ (progn (setf (aref *x2-v-play* v) 1) 0))))

(defxhle "xaudio2_9.dll" "XAudio2VoiceStop"
  (let ((v (x2-voice voice)))
    (declare (type (signed-byte 32) v))
    (if (< v 0) +e-handle+ (progn (setf (aref *x2-v-play* v) 0) 0))))

(defxhle "xaudio2_9.dll" "XAudio2VoiceSubmitSourceBuffer"
  (let ((v (x2-voice voice)))
    (declare (type (signed-byte 32) v))
    (cond ((or (= buffer 0) (= (mem-read 64 (+ buffer 8) :le) 0) (= (mem-read 32 (+ buffer 4) :le) 0))
           +e-invalidarg+)
          ((< v 0) +e-handle+)
          ((/= (aref *x2-v-kind* v) 2) +e-invalidarg+)
          ((and (= (aref *x2-v-tag* v) 1) (/= (aref *x2-v-bits* v) 16)) +e-notimpl+)
          ((and (/= (aref *x2-v-tag* v) 1) (/= (aref *x2-v-tag* v) 3))
           (setq *x2-refused* (+ *x2-refused* 1))
           +e-notimpl+)
          ((= (x2-voice-frames v (mem-read 32 (+ buffer 4) :le)) 0) +e-invalidarg+)
          ((>= (aref *x2-v-qn* v) +x2-queue+) (setq *x2-refused* (+ *x2-refused* 1)) +e-outofmemory+)
          (t (let ((e (+ (* v +x2-queue+)
                         (mod (+ (aref *x2-v-qh* v) (aref *x2-v-qn* v)) +x2-queue+))))
               (declare (type u32 e))
               (setf (aref *x2-q-frames* e) (x2-voice-frames v (mem-read 32 (+ buffer 4) :le))
                     (aref *x2-q-frac* e) 0
                     (aref *x2-q-ctx* e) (mem-read 64 (+ buffer 40) :le))
               (setf (aref *x2-v-qn* v) (+ (aref *x2-v-qn* v) 1))
               0)))))

(defxhle "xaudio2_9.dll" "XAudio2VoiceFlushSourceBuffers"
  (let ((v (x2-voice voice)))
    (declare (type (signed-byte 32) v))
    (if (< v 0) +e-handle+ (progn (setf (aref *x2-v-qn* v) 0 (aref *x2-v-qh* v) 0) 0))))

(defxhle "xaudio2_9.dll" "XAudio2VoiceGetState"
  (let ((v (x2-voice voice)))
    (declare (type (signed-byte 32) v))
    (cond ((= out-state 0) +e-invalidarg+)
          ((< v 0) +e-handle+)
          (t (mem-write 64 out-state
                        (if (> (aref *x2-v-qn* v) 0)
                            (aref *x2-q-ctx* (+ (* v +x2-queue+) (aref *x2-v-qh* v)))
                            0)
                        :le)
             (mem-write 32 (+ out-state 8) (aref *x2-v-qn* v) :le)
             (mem-write 64 (+ out-state 16) (aref *x2-v-samples* v) :le)
             0))))

(defxhle "xaudio2_9.dll" "XAudio2VoiceSetVolume"
  (let ((v (x2-voice voice)))
    (declare (type (signed-byte 32) v))
    (if (< v 0) +e-handle+ (progn (setf (aref *x2-v-vol* v) volume) 0))))

(defxhle "xaudio2_9.dll" "XAudio2VoiceGetVolume"
  (let ((v (x2-voice voice)))
    (declare (type (signed-byte 32) v))
    (cond ((= out-volume 0) +e-invalidarg+)
          ((< v 0) +e-handle+)
          (t (mem-write 32 out-volume (aref *x2-v-vol* v) :le) 0))))

(defxhle "xaudio2_9.dll" "XAudio2VoiceSetFrequencyRatio"
  (let ((v (x2-voice voice)))
    (declare (type (signed-byte 32) v))
    (cond ((= (fle :f32 ratio 0) 1) +e-invalidarg+)
          ((< v 0) +e-handle+)
          (t (setf (aref *x2-v-ratio* v) (if (= (flt :f32 (aref *x2-v-maxr* v) ratio) 1)
                                             (aref *x2-v-maxr* v)
                                             ratio))
             0))))

(defxhle "xaudio2_9.dll" "XAudio2VoiceGetFrequencyRatio"
  (let ((v (x2-voice voice)))
    (declare (type (signed-byte 32) v))
    (cond ((= out-ratio 0) +e-invalidarg+)
          ((< v 0) +e-handle+)
          (t (mem-write 32 out-ratio (aref *x2-v-ratio* v) :le) 0))))

(defxhle "xaudio2_9.dll" "XAudio2VoiceSetOutputMatrix"
  (let ((v (x2-voice voice)))
    (declare (type (signed-byte 32) v))
    (cond ((or (= level-matrix 0) (= src-channels 0) (= dst-channels 0)) +e-invalidarg+)
          ((< v 0) +e-handle+)
          (t (setf (aref *x2-v-msrc* v) src-channels (aref *x2-v-mdst* v) dst-channels)
             0))))

(defxhle "xaudio2_9.dll" "XAudio2RenderAudioFrames"
  (let ((i (x2-eng engine)))
    (declare (type (signed-byte 32) i))
    (cond ((or (= out-interleaved-pcm 0) (= frame-count 0)) +e-invalidarg+)
          ((< i 0) +e-handle+)
          ((< out-sample-capacity (* frame-count (aref *x2-e-ch* i))) +e-invalidarg+)
          (t (guest-zero out-interleaved-pcm (* 4 frame-count (aref *x2-e-ch* i)))
             (when (= (aref *x2-e-run* i) 1)
               (x2-consume engine frame-count (aref *x2-e-rate* i))
               (setf (aref *x2-e-frames* i) (+ (aref *x2-e-frames* i) frame-count)))
             0))))

(defxhle "xaudio2_9.dll" "XAudio2WriteWavFile"
  (cond ((or (= path 0) (= interleaved-pcm 0) (= sample-rate 0) (= channels 0) (= frame-count 0)) +e-invalidarg+)
        (t (setq *x2-refused* (+ *x2-refused* 1))
           +e-notimpl+)))

;;; XAudio2Create needs the IXAudio2 and voice vtables (not described yet): refused, counted, named once.
(defxhle "xaudio2_9.dll" "XAudio2Create"
  (progn (when (= *x2-refused* 0) (say 0 "xaudio2: XAudio2Create is refused (the COM engine is not described yet): E_NOTIMPL"))
         (setq *x2-refused* (+ *x2-refused* 1))
         (unless (= pp-x-audio2 0) (mem-write 64 pp-x-audio2 0 :le))
         +e-notimpl+))
