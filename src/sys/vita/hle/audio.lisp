;;;; audio.lisp - SceAudio's output ports, paced by the guest's clock and mixed into the host's sink; SceAudioIn.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [VITAHEADERS psp2/audioout.h, audioin.h; SCARLETNX src/vita/hle/audio.c]
;;;; A port (8, by ID 1 to 8) takes LEN samples a call (a multiple of 64, at
;;;; most 65472), 16-bit, mono or stereo (mode 0, 1), at its frequency (the
;;;; main port at 48 kHz only; BGM and voice at 8 to 48 kHz). Each buffer
;;;; plays after the one before it, and sceAudioOutOutput returns when that
;;;; one has played, as the console's double-buffered port does: the game
;;;; stays a buffer ahead of what is heard. Time is the guest's: a 48 kHz
;;;; frame is 9250 instructions (444 MHz, params.lisp), so a run is the same
;;;; every time.
;;;;
;;;; The ports' buffers are mixed into one stereo 48 kHz ring (a port at
;;;; another frequency is resampled to the nearest sample) at the frames when
;;;; they play, scaled by the port's volumes (0 to 32768 a channel); the
;;;; frames that have played go to the host's sink, 256 at a time
;;;; (lib/hosts.lisp's host-audio-block and host-audio-period, the one sink of
;;;; every machine: SDL 3, or the raw file of --audio-out). The frames mixed
;;;; and sent are counted (--log 2's summary).
;;;;
;;;; SceAudioIn: one port, mono, at 16 or 48 kHz, whose microphone hears
;;;; silence, a grain of it each grain's time.

(in-package :sys.vita)

(defconstant +ao-err-not-opened+ #x80260001)
(defconstant +ao-err-invalid-port+ #x80260003)
(defconstant +ao-err-invalid-pointer+ #x80260004)
(defconstant +ao-err-port-full+ #x80260005)
(defconstant +ao-err-invalid-size+ #x80260006)
(defconstant +ao-err-invalid-format+ #x80260007)
(defconstant +ao-err-invalid-freq+ #x80260008)
(defconstant +ao-err-invalid-type+ #x8026000A)
(defconstant +ao-err-invalid-conf+ #x8026000C)
(defconstant +ai-err-param+ #x80260106)
(defconstant +ai-err-full+ #x80260107)
(defconstant +ai-err-not-opened+ #x80260109)
(defconstant +ai-port+ #x100)

(defconstant +insns-per-frame+ 9250)        ; 444000000 / 48000
(defconstant +mix-frames+ 131072)           ; the ring: 2.7 s at 48 kHz
(defconstant +mix-stage+ (+ +kdata-base+ #x500000))   ; a block of 256 stereo f32 for the sink

(defmacro define-port-table (&rest names)
  `(progn (declaim (type (simple-array u32 (8)) ,@names))
          ,@(mapcar (lambda (n) `(defparameter ,n (make-array 8 :element-type 'u32 :initial-element 0))) names)))
;; open, type, len, frequency, mode, the volumes (left, right), the resampler's remainder
(define-port-table *ao-open* *ao-type* *ao-len* *ao-freq* *ao-mode* *ao-vol-l* *ao-vol-r* *ao-phase*)
(declaim (type (simple-array u64 (8)) *ao-next*)
         (type (simple-array (signed-byte 32) (131072)) *mix-l* *mix-r*)
         (type u64 *mix-sent* *mix-frames-in* *mix-periods*)
         (type u32 *ai-open* *ai-grain* *ai-freq*) (type u64 *ai-next*))
(defparameter *ao-next* (make-array 8 :element-type 'u64 :initial-element 0))   ; the frame its queue ends at
(defparameter *mix-l* (make-array 131072 :element-type '(signed-byte 32) :initial-element 0))
(defparameter *mix-r* (make-array 131072 :element-type '(signed-byte 32) :initial-element 0))
(defparameter *mix-sent* 0)            ; the frames sent to the sink (all before it played)
(defparameter *mix-frames-in* 0)       ; the ports' frames mixed
(defparameter *mix-periods* 0)
(defparameter *ai-open* 0)
(defparameter *ai-grain* 0)
(defparameter *ai-freq* 0)
(defparameter *ai-next* 0)

(defun audio-frame () "the 48 kHz frame playing now" (floor *cpu-insns* +insns-per-frame+))

(defun mix-flush ()
  "the frames that have played, 256 at a time, to the host's sink (as f32, -1 to 1), cleared"
  (let ((now (audio-frame)))
    (loop while (<= (+ *mix-sent* 256) now) do
      (dotimes (i 256)
        (let ((k (mod (+ *mix-sent* i) +mix-frames+)))
          (mem-write 32 (+ +mix-stage+ (* 8 i)) (f32-bits (/ (float (max -32768 (min 32767 (aref *mix-l* k))) 1.0) 32768.0)))
          (mem-write 32 (+ +mix-stage+ (* 8 i) 4) (f32-bits (/ (float (max -32768 (min 32767 (aref *mix-r* k))) 1.0) 32768.0)))
          (setf (aref *mix-l* k) 0 (aref *mix-r* k) 0)))
      (host-audio-block 0 +mix-stage+ 2 #x3F800000)
      (host-audio-period *mix-periods*)
      (setq *mix-periods* (+ *mix-periods* 1) *mix-sent* (+ *mix-sent* 256))))
  nil)

(defun freq-ok (f)
  (declare (type u32 f))
  (or (= f 8000) (= f 11025) (= f 12000) (= f 16000) (= f 22050) (= f 24000) (= f 32000) (= f 44100) (= f 48000)))
(defun port-of (id) (declare (type u32 id)) (if (and (>= id 1) (<= id 8) (= (aref *ao-open* (- id 1)) 1)) (- id 1) 8))

(defvhle "sceAudioOutOpenPort" :ret :u32 :args ((type :u32) (len :u32) (freq :u32) (mode :u32))
  (cond ((> type 2) +ao-err-invalid-type+)
        ((or (not (freq-ok freq)) (and (= type 0) (/= freq 48000))) +ao-err-invalid-freq+)
        ((> mode 1) +ao-err-invalid-format+)
        ((or (= len 0) (> len 65472) (/= (logand len 63) 0)) +ao-err-invalid-size+)
        (t (let ((p 8))
             (declare (type u32 p))
             (dotimes (i 8) (when (and (= p 8) (= (aref *ao-open* i) 0)) (setq p i)))
             (if (= p 8)
                 +ao-err-port-full+
                 (progn
                   (setf (aref *ao-open* p) 1 (aref *ao-type* p) type (aref *ao-len* p) len (aref *ao-freq* p) freq
                         (aref *ao-mode* p) mode (aref *ao-vol-l* p) 32768 (aref *ao-vol-r* p) 32768
                         (aref *ao-phase* p) 0 (aref *ao-next* p) 0)
                   (say 2 "audio: port " (udec (+ p 1)) " type " (udec type) " len " (udec len) " freq " (udec freq)
                        " mode " (udec mode))
                   (+ p 1)))))))

(defvhle "sceAudioOutReleasePort" :ret :u32 :args ((id :u32))
  (let ((p (port-of id))) (if (= p 8) +ao-err-invalid-port+ (progn (setf (aref *ao-open* p) 0) 0))))

(defun port-mix (p buf start)
  "port P's buffer at BUF mixed at frame START -> the 48 kHz frames it takes"
  (declare (type u32 p buf) (type u64 start))
  (let* ((len (aref *ao-len* p)) (freq (aref *ao-freq* p)) (stereo (aref *ao-mode* p))
         (total (+ (aref *ao-phase* p) (* len 48000))) (frames (floor total freq))
         (vl (aref *ao-vol-l* p)) (vr (aref *ao-vol-r* p)))
    (declare (type u64 total frames))
    (setf (aref *ao-phase* p) (wrap 32 (- total (* frames freq))))
    (dotimes (j frames)
      (let ((at (+ start j)))
        ;; a frame not played yet and within the ring
        (when (and (>= at *mix-sent*) (< (- at *mix-sent*) +mix-frames+))
          (let* ((src (min (- len 1) (floor (* j freq) 48000)))
                 (l (sext 16 (mem-read 16 (+ buf (* src (if (= stereo 1) 4 2))) :le)))
                 (r (if (= stereo 1) (sext 16 (mem-read 16 (+ buf (* src 4) 2) :le)) l))
                 (k (mod at +mix-frames+)))
            (setf (aref *mix-l* k) (+ (aref *mix-l* k) (ash (* l vl) -15))
                  (aref *mix-r* k) (+ (aref *mix-r* k) (ash (* r vr) -15)))))))
    (setq *mix-frames-in* (+ *mix-frames-in* frames))
    frames))

;; sceAudioOutOutput(port, buf): the buffer queued after the one before it; the call returns when that one
;; has played (its call made again then: phase 1). A null buffer waits for the queue to play out
(defvhle "sceAudioOutOutput" :ret :u32 :args ((id :u32) (buf :addr))
  (let ((p (port-of id)))
    (cond ((= p 8) +ao-err-invalid-port+)
          ((= (thread-phase) 1) (set-thread-phase 0) (if (= buf 0) 0 (aref *ao-len* p)))
          (t
           (mix-flush)
           (let* ((now (audio-frame)) (start (max now (aref *ao-next* p))))
             (unless (= buf 0)
               (setf (aref *ao-next* p) (+ start (port-mix p buf start))))
             (let ((until (if (= buf 0) (aref *ao-next* p) start)))
               (if (and (> until now) (= (thread-block-until +w-sleep+ 0 (* until +insns-per-frame+)) 1))
                   (progn (set-thread-phase 1) 0)
                   (if (= buf 0) 0 (aref *ao-len* p)))))))))

(defvhle "sceAudioOutSetConfig" :ret :u32 :args ((id :u32) (len :i32) (freq :i32) (mode :i32))
  (let ((p (port-of id)))
    (cond ((= p 8) +ao-err-invalid-port+)
          ((and (not (logbitp 31 len)) (or (= len 0) (> len 65472) (/= (logand len 63) 0))) +ao-err-invalid-size+)
          ((and (not (logbitp 31 freq)) (or (not (freq-ok freq)) (and (= (aref *ao-type* p) 0) (/= freq 48000))))
           +ao-err-invalid-freq+)
          ((and (not (logbitp 31 mode)) (> mode 1)) +ao-err-invalid-format+)
          (t (unless (logbitp 31 len) (setf (aref *ao-len* p) len))
             (unless (logbitp 31 freq) (setf (aref *ao-freq* p) freq))
             (unless (logbitp 31 mode) (setf (aref *ao-mode* p) mode))
             0))))
(defvhle "sceAudioOutGetConfig" :ret :u32 :args ((id :u32) (type :u32))
  (let ((p (port-of id)))
    (cond ((= p 8) +ao-err-invalid-port+)
          ((= type 0) (aref *ao-len* p))
          ((= type 1) (aref *ao-freq* p))
          ((= type 2) (aref *ao-mode* p))
          (t +ao-err-invalid-conf+))))
;; sceAudioOutSetVolume(port, flag, vol[2]): the left (flag bit 0) and the right (bit 1), 0 to 32768
(defvhle "sceAudioOutSetVolume" :ret :u32 :args ((id :u32) (flag :u32) (vols :addr))
  (let ((p (port-of id)))
    (cond ((= p 8) +ao-err-invalid-port+)
          ((= vols 0) +ao-err-invalid-pointer+)
          (t (when (logbitp 0 flag) (setf (aref *ao-vol-l* p) (min 32768 (mem-read 32 vols :le))))
             (when (logbitp 1 flag) (setf (aref *ao-vol-r* p) (min 32768 (mem-read 32 (+ vols 4) :le))))
             0))))
(defvhle "sceAudioOutGetRestSample" :ret :u32 :args ((id :u32))
  (let ((p (port-of id)))
    (if (= p 8)
        +ao-err-invalid-port+
        (let ((now (audio-frame)))
          (if (> (aref *ao-next* p) now) (wrap 32 (floor (* (- (aref *ao-next* p) now) (aref *ao-freq* p)) 48000)) 0)))))
;; every port type is there
(defvhle "sceAudioOutGetAdopt" :ret :u32 :args ((type :u32)) 1)

;;; ---- SceAudioIn: silence --------------------------------------------------------------------------

(defvhle "sceAudioInOpenPort" :ret :u32 :args ((type :u32) (grain :u32) (freq :u32) (param :u32))
  (cond ((= *ai-open* 1) +ai-err-full+)
        ((or (= grain 0) (> grain 4096) (and (/= freq 16000) (/= freq 48000))) +ai-err-param+)
        (t (setq *ai-open* 1 *ai-grain* grain *ai-freq* freq *ai-next* 0) +ai-port+)))
(defvhle "sceAudioInReleasePort" :ret :u32 :args ((id :u32))
  (if (or (/= id +ai-port+) (= *ai-open* 0)) +ai-err-not-opened+ (progn (setq *ai-open* 0) 0)))
;; sceAudioInInput(port, dest): a grain of silence, once a grain's time after the one before
(defvhle "sceAudioInInput" :ret :u32 :args ((id :u32) (dest :addr))
  (cond ((or (/= id +ai-port+) (= *ai-open* 0)) +ai-err-not-opened+)
        ((= dest 0) +ai-err-param+)
        ((= (thread-phase) 1) (set-thread-phase 0) 0)
        (t (guest-zero dest (* 2 *ai-grain*))
           (let* ((now *cpu-insns*) (start (max now *ai-next*)))
             (setq *ai-next* (+ start (floor (* *ai-grain* +cpu-hz+) *ai-freq*)))
             (if (= (thread-block-until +w-sleep+ 0 *ai-next*) 1) (progn (set-thread-phase 1) 0) 0)))))
(defvhle "sceAudioInGetStatus" :ret :u32 :args ((select :u32)) 0)
(defvhle "sceAudioInGetAdopt" :ret :u32 :args ((type :u32)) 1)

(defun audio-say ()
  "--log 2: the frames the ports gave and the sink took"
  (say 2 "audio: " (udec *mix-frames-in*) " frames mixed, " (udec *mix-sent*) " sent in " (udec *mix-periods*) " blocks")
  nil)
