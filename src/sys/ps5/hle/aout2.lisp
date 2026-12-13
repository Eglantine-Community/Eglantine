;;;; aout2.lisp - libSceAudioOut2, the PS5's audio out: contexts, users and ports, paced as the device.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A game makes a context (a queue of QUEUE-DEPTH grains of NUM-GRAINS samples at 48 kHz), a user,
;;;; and ports on the context; each grain it gives every port its PCM (sceAudioOut2PortSetAttributes,
;;;; attribute 0), reserves the grain (sceAudioOut2ContextAdvance) and commits it
;;;; (sceAudioOut2ContextPush). The device plays one grain each NUM-GRAINS / 48000 s: the queue
;;;; drains at that rate, a reservation into a full queue fails (NOT_READY), and a blocking push into
;;;; a full queue returns when a grain has played, which paces the game's mixer thread. The guest's
;;;; clock (kernel.lisp's instructions) is the device's: ticks of 1/6 us, one 48 kHz sample 125 of
;;;; them, as [KYTYPS5] counts them.
;;;;
;;;; Nothing is played yet: the samples a push commits are given to AO2-HOST-GRAIN, the one place
;;;; where they would go to the host (lib/hosts.lisp's host-audio-*), as services.lisp's audio out.
;;;;
;;;; Facts from [KYTYPS5] src/libs/libAudio2.cpp: the structures (AudioOut2ContextParam: max_ports,
;;;; max_object_ports, guarantee_object_ports, queue_depth, num_grains, flags, 10 reserved u32 = 64
;;;; bytes; AudioOut2PortParam: port_type u16 at 0, data_format u32 at 4, sampling_freq u32 at 8,
;;;; flags u32 at 12, the user handle u64 at 16; AudioOut2Attribute: id u32 at 0, value pointer at 8,
;;;; value size at 16, 24 bytes; AudioOut2Pcm: the data pointer), the error codes, the defaults a
;;;; reset writes (8 ports, depth 1, 256 grains) and a create uses for 0 (depth 4, 512 grains), the
;;;; capacity (32 channel ports, 512 object ports), the port handle (a serial above the context's
;;;; slot, 4 bits, above the port's slot, 10 bits), the data format (data type in bits 0..6: 0 float,
;;;; 1 s16; channels in bits 8..15, 0 meaning 2), an object port (type #x01xx), the attribute ids and
;;;; checks, the queue's model (Advance, Push, GetQueueLevel), the memory size a query answers
;;;; (#x10000 + depth * #x590: KytyPS5's own figure, *unverified* as the console's). A second
;;;; sceAudioOut2Initialize answers ALREADY_INITIALIZED (#x80268004) as [ANYPS5]
;;;; core/libs/prx/libSceAudioOut/src/AudioOut.cpp has it.

(in-package :os.orbis)

(defconstant +ao2-error-invalid-param+ #x80268001)
(defconstant +ao2-error-out-of-resource+ #x80268002)
(defconstant +ao2-error-already-initialized+ #x80268004)
(defconstant +ao2-error-busy+ #x80268007)
(defconstant +ao2-error-not-ready+ #x80268008)
(defconstant +ao2-error-invalid-port+ #x80268009)
(defconstant +ao2-error-invalid-pointer+ #x8026800C)
(defconstant +ao2-error-port-full+ #x80268012)

(defconstant +ao2-contexts+ 16)            ; a context's slot: 4 bits of a port handle
(defconstant +ao2-channel-ports+ 32)
(defconstant +ao2-object-ports+ 512)
(defconstant +ao2-slots+ 544)              ; a context's port slots: channel ports, then object ports
(defconstant +ao2-users+ 16)
(defconstant +ao2-tick-per-sample+ 125)    ; ticks of 1/6 us in a 48 kHz sample

(defconstant +ao2-attr-pcm+ 0)
(defconstant +ao2-attr-gain+ 1)
(defconstant +ao2-attr-position+ 3)
(defconstant +ao2-attr-spread+ 4)
(defconstant +ao2-attr-ambisonics+ 8)

;;; the contexts by slot: the handle (0: free), the queue's depth and grain, the grains queued and
;;; reserved, the tick the queue was last drained to, the number of channel ports (object ports follow)
(declaim (type (simple-array u64 (16)) *ao2-ctx* *ao2-last*)
         (type (simple-array u32 (16)) *ao2-depth* *ao2-grain* *ao2-queued* *ao2-reserved* *ao2-chports*
               *ao2-objports*))
(defparameter *ao2-ctx* (make-array 16 :element-type 'u64 :initial-element 0))
(defparameter *ao2-last* (make-array 16 :element-type 'u64 :initial-element 0))
(defparameter *ao2-depth* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *ao2-grain* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *ao2-queued* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *ao2-reserved* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *ao2-chports* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *ao2-objports* (make-array 16 :element-type 'u32 :initial-element 0))

;;; the ports by (context slot * 544 + port slot): the handle (0: free), its user, type, data format,
;;; the PCM of the grain being filled (0: none) and whether its attributes are locked until the next
;;; Advance (an object port's, once its PCM is set)
(declaim (type (simple-array u64 (8704)) *ao2-port* *ao2-puser* *ao2-pcm*)
         (type (simple-array u32 (8704)) *ao2-ptype* *ao2-pfmt* *ao2-plock*))
(defparameter *ao2-port* (make-array 8704 :element-type 'u64 :initial-element 0))
(defparameter *ao2-puser* (make-array 8704 :element-type 'u64 :initial-element 0))
(defparameter *ao2-pcm* (make-array 8704 :element-type 'u64 :initial-element 0))
(defparameter *ao2-ptype* (make-array 8704 :element-type 'u32 :initial-element 0))
(defparameter *ao2-pfmt* (make-array 8704 :element-type 'u32 :initial-element 0))
(defparameter *ao2-plock* (make-array 8704 :element-type 'u32 :initial-element 0))

(declaim (type (simple-array u64 (16)) *ao2-user*) (type u64 *ao2-next-ctx* *ao2-next-port* *ao2-next-user*)
         (type u32 *ao2-init*))
(defparameter *ao2-user* (make-array 16 :element-type 'u64 :initial-element 0))
(defparameter *ao2-next-ctx* 1)
(defparameter *ao2-next-port* 1)
(defparameter *ao2-next-user* 1)
(defparameter *ao2-init* 0)

(defun ao2-ticks () "the device's clock: the guest's, in ticks of 1/6 us" (floor (* *cpu-insns* 3) 800))

(defun ao2-find (ctx)
 "the slot of context handle CTX -> 0..15, 16 when none"
  (declare (type u64 ctx))
  (let ((s +ao2-contexts+))
    (dotimes (i +ao2-contexts+) (when (and (= s +ao2-contexts+) (/= ctx 0) (= (aref *ao2-ctx* i) ctx)) (setq s i)))
    s))

(defun ao2-port-index (port)
 "the index in the port tables of port handle PORT -> its index, #xFFFFFFFF when none"
  (declare (type u64 port))
  (let* ((cs (ldb (byte 4 10) port)) (ps (ldb (byte 10 0) port)) (i (+ (* cs +ao2-slots+) ps)))
    (if (and (/= port 0) (/= (aref *ao2-ctx* cs) 0) (< ps +ao2-slots+) (= (aref *ao2-port* i) port))
        i
        #xFFFFFFFF)))

(defun ao2-channels (fmt)
 "a data format's channel count: bits 8..15, 0 meaning 2, at most 16"
  (declare (type u64 fmt))
  (let ((c (ldb (byte 8 8) fmt))) (if (= c 0) 2 (min c 16))))

(defun ao2-object-p (type) (declare (type u64 type)) (= (logand type #xFF00) #x100))

(defun ao2-drain (s)
 "context slot S's queue as the device has played it by now: a grain each GRAIN * 125 ticks"
  (declare (type u32 s))
  (let ((now (ao2-ticks)) (q (aref *ao2-queued* s)) (last (aref *ao2-last* s))
        (g (* (aref *ao2-grain* s) +ao2-tick-per-sample+)))
    (declare (type u64 now q last g))
    (cond ((= q 0) (setf (aref *ao2-last* s) now))
          ((> now last)
           (let ((d (min q (floor (- now last) g))))
             (when (> d 0)
               (setf (aref *ao2-queued* s) (- q d)
                     (aref *ao2-last* s) (if (= q d) now (+ last (* d g))))))))
    nil))

(defun ao2-capacity-ok (params)
  (declare (type u64 params))
  (let ((maxp (mem-read 32 params :le)) (maxo (mem-read 32 (+ params 4) :le)) (guar (mem-read 32 (+ params 8) :le)))
    (and (<= maxp +ao2-channel-ports+) (<= maxo +ao2-object-ports+) (<= guar maxo))))

;; The hook where a grain's samples would go to the host: port I's PCM at EA, CHANNELS channels of
;; FMT's type (0 float, 1 s16), GRAIN samples. Mute for now (TODO: mix into lib/hosts.lisp's
;; host-audio-block, which takes big-endian f32 frames, so a conversion goes first)
(defun ao2-host-grain (i ea fmt grain)
  (declare (type u64 i ea fmt grain) (ignorable i ea fmt grain))
  nil)

(defun ao2-commit (s)
 "context slot S's ports' PCM for the grain committed: each given to the host, then spent"
  (declare (type u32 s))
  (dotimes (k +ao2-slots+)
    (let ((i (+ (* s +ao2-slots+) k)))
      (when (and (/= (aref *ao2-port* i) 0) (/= (aref *ao2-pcm* i) 0))
        (ao2-host-grain i (aref *ao2-pcm* i) (aref *ao2-pfmt* i) (aref *ao2-grain* s))
        (setf (aref *ao2-pcm* i) 0))))
  nil)

;;; ---- the library, users, contexts ---------------------------------------------------------------

(defhle "libSceAudioOut2" "sceAudioOut2Initialize" :ret :i32 :args ()
  (if (= *ao2-init* 1) +ao2-error-already-initialized+ (progn (setq *ao2-init* 1) 0)))

(defhle "libSceAudioOut2" "sceAudioOut2UserCreate" :ret :i32 :args ((user-id :u32) (out :addr))
  (if (= out 0)
      +ao2-error-invalid-param+
      (let ((k +ao2-users+))
        (dotimes (i +ao2-users+) (when (and (= k +ao2-users+) (= (aref *ao2-user* i) 0)) (setq k i)))
        (if (= k +ao2-users+)
            +ao2-error-out-of-resource+
            (progn (setf (aref *ao2-user* k) *ao2-next-user*)
                   (mem-write 64 out *ao2-next-user* :le)
                   (setq *ao2-next-user* (wrap 64 (+ *ao2-next-user* 1)))
                   0)))))

(defhle "libSceAudioOut2" "sceAudioOut2UserDestroy" :ret :i32 :args ((handle :u64))
  (let ((k +ao2-users+) (busy 0))
    (dotimes (i +ao2-users+) (when (and (/= handle 0) (= (aref *ao2-user* i) handle)) (setq k i)))
    (dotimes (i 8704) (when (and (/= (aref *ao2-port* i) 0) (= (aref *ao2-puser* i) handle)) (setq busy 1)))
    (cond ((= k +ao2-users+) +ao2-error-invalid-param+)
          ((= busy 1) +ao2-error-busy+)
          (t (setf (aref *ao2-user* k) 0) 0))))

(defhle "libSceAudioOut2" "sceAudioOut2ContextResetParam" :ret :i32 :args ((params :addr))
  (if (= params 0)
      +ao2-error-invalid-pointer+
      (progn (dotimes (i 16) (mem-write 32 (+ params (* 4 i)) 0 :le))
             (mem-write 32 params 8 :le)              ; max_ports
             (mem-write 32 (+ params 12) 1 :le)       ; queue_depth
             (mem-write 32 (+ params 16) 256 :le)     ; num_grains
             0)))

(defhle "libSceAudioOut2" "sceAudioOut2ContextQueryMemory" :ret :i32 :args ((params :addr) (out :addr))
  (cond ((or (= params 0) (= out 0)) +ao2-error-invalid-pointer+)
        ((not (ao2-capacity-ok params)) +ao2-error-invalid-param+)
        (t (let ((depth (mem-read 32 (+ params 12) :le)))
             (mem-write 64 out (+ #x10000 (* (if (= depth 0) 4 depth) #x590)) :le)
             0))))

(defhle "libSceAudioOut2" "sceAudioOut2ContextCreate" :ret :i32 :args ((params :addr) (buffer :addr) (size :usize) (out :addr))
  (cond ((or (= params 0) (= out 0)) +ao2-error-invalid-pointer+)
        ((not (ao2-capacity-ok params)) +ao2-error-invalid-param+)
        (t (let ((s +ao2-contexts+))
             (dotimes (i +ao2-contexts+) (when (and (= s +ao2-contexts+) (= (aref *ao2-ctx* i) 0)) (setq s i)))
             (if (= s +ao2-contexts+)
                 +ao2-error-out-of-resource+
                 (let ((depth (mem-read 32 (+ params 12) :le)) (grain (mem-read 32 (+ params 16) :le)))
                   (setf (aref *ao2-ctx* s) *ao2-next-ctx*
                         (aref *ao2-depth* s) (if (= depth 0) 4 depth)
                         (aref *ao2-grain* s) (if (= grain 0) 512 grain)
                         (aref *ao2-queued* s) 0 (aref *ao2-reserved* s) 0 (aref *ao2-last* s) (ao2-ticks)
                         (aref *ao2-chports* s) (mem-read 32 params :le)
                         (aref *ao2-objports* s) (mem-read 32 (+ params 4) :le))
                   (dotimes (k +ao2-slots+) (setf (aref *ao2-port* (+ (* s +ao2-slots+) k)) 0))
                   (mem-write 64 out *ao2-next-ctx* :le)
                   (setq *ao2-next-ctx* (wrap 64 (+ *ao2-next-ctx* 1)))
                   0))))))

(defhle "libSceAudioOut2" "sceAudioOut2ContextDestroy" :ret :i32 :args ((ctx :u64))
  (let ((s (ao2-find ctx)))
    (when (< s +ao2-contexts+)
      (dotimes (k +ao2-slots+) (setf (aref *ao2-port* (+ (* s +ao2-slots+) k)) 0))
      (setf (aref *ao2-ctx* s) 0))
    0))

;;; ---- the queue ----------------------------------------------------------------------------------

;; a grain reserved; a full queue (queued + reserved = depth) changes nothing. The ports' attributes
;; are free again for the new grain
(defhle "libSceAudioOut2" "sceAudioOut2ContextAdvance" :ret :i32 :args ((ctx :u64))
  (let ((s (ao2-find ctx)))
    (if (= s +ao2-contexts+)
        +ao2-error-invalid-param+
        (progn
          (ao2-drain s)
          (if (>= (+ (aref *ao2-queued* s) (aref *ao2-reserved* s)) (aref *ao2-depth* s))
              +ao2-error-not-ready+
              (progn (setf (aref *ao2-reserved* s) (+ (aref *ao2-reserved* s) 1))
                     (dotimes (k +ao2-slots+) (setf (aref *ao2-plock* (+ (* s +ao2-slots+) k)) 0))
                     0))))))

;; the reserved grains committed with the ports' PCM (to the host); a blocking push (1) into a full
;; queue returns when the oldest grain has played: the thread sleeps that long, and the call made
;; again on its waking (thread.lisp) only spends the sleep
(defhle "libSceAudioOut2" "sceAudioOut2ContextPush" :ret :i32 :args ((ctx :u64) (blocking :u32))
  (let ((s (ao2-find ctx)) (b (wrap 32 blocking)))
    (cond ((= (thread-phase) 1) (thread-sleep 0))
          ((> b 1) +ao2-error-invalid-param+)
          ((= s +ao2-contexts+) +ao2-error-invalid-param+)
          (t (ao2-drain s)
             (when (> (aref *ao2-reserved* s) 0)
               (setf (aref *ao2-queued* s) (min (aref *ao2-depth* s) (+ (aref *ao2-queued* s) (aref *ao2-reserved* s)))
                     (aref *ao2-reserved* s) 0)
               (ao2-commit s))
             (if (and (= b 1) (>= (aref *ao2-queued* s) (aref *ao2-depth* s)))
                 (let* ((due (+ (aref *ao2-last* s) (* (aref *ao2-grain* s) +ao2-tick-per-sample+)))
                        (now (ao2-ticks)))
                   (declare (type u64 due now))
                   (if (> due now) (thread-sleep (floor (+ (- due now) 5) 6)) 0))
                 0)))))

(defhle "libSceAudioOut2" "sceAudioOut2ContextGetQueueLevel" :ret :i32 :args ((ctx :u64) (level :addr) (avail :addr))
  (let ((s (ao2-find ctx)))
    (cond ((and (= level 0) (= avail 0)) +ao2-error-invalid-param+)
          ((= s +ao2-contexts+) +ao2-error-invalid-param+)
          (t (ao2-drain s)
             (let ((n (+ (aref *ao2-queued* s) (aref *ao2-reserved* s))) (d (aref *ao2-depth* s)))
               (when (/= level 0) (mem-write 32 level n :le))
               (when (/= avail 0) (mem-write 32 avail (- d n) :le))
               (if (< n d) 0 +ao2-error-not-ready+))))))

;;; ---- ports -------------------------------------------------------------------------------------

(defhle "libSceAudioOut2" "sceAudioOut2PortCreate" :ret :i32 :args ((ctx :u64) (params :addr) (out :addr))
  (let ((s (ao2-find ctx)))
    (if (or (= params 0) (= out 0))
        +ao2-error-invalid-pointer+
        (let* ((type (mem-read 16 params :le)) (fmt (mem-read 32 (+ params 4) :le))
               (freq (mem-read 32 (+ params 8) :le)) (user (mem-read 64 (+ params 16) :le))
               (obj (ao2-object-p type)) (known 0))
          (dotimes (i +ao2-users+) (when (and (/= user 0) (= (aref *ao2-user* i) user)) (setq known 1)))
          (cond ((= s +ao2-contexts+) +ao2-error-invalid-param+)
                ;; an object port: type #x100, 48 kHz, one channel of float or s16
                ((and obj (or (/= type #x100) (/= freq 48000) (/= (ao2-channels fmt) 1) (> (logand fmt #x7F) 1)))
                 +ao2-error-invalid-param+)
                ((= known 0) +ao2-error-invalid-param+)
                (t (let* ((from (if obj (aref *ao2-chports* s) 0))
                          (to (if obj (+ (aref *ao2-chports* s) (aref *ao2-objports* s)) (aref *ao2-chports* s)))
                          (k +ao2-slots+))
                     (loop for j from from below to
                           do (when (and (= k +ao2-slots+) (= (aref *ao2-port* (+ (* s +ao2-slots+) j)) 0)) (setq k j)))
                     (if (= k +ao2-slots+)
                         +ao2-error-port-full+
                         (let ((h (logior (ash *ao2-next-port* 14) (ash s 10) k)) (i (+ (* s +ao2-slots+) k)))
                           (setq *ao2-next-port* (wrap 64 (+ *ao2-next-port* 1)))
                           (setf (aref *ao2-port* i) h (aref *ao2-puser* i) user (aref *ao2-ptype* i) type
                                 (aref *ao2-pfmt* i) fmt (aref *ao2-pcm* i) 0 (aref *ao2-plock* i) 0)
                           (mem-write 64 out h :le)
                           0)))))))))

(defhle "libSceAudioOut2" "sceAudioOut2PortDestroy" :ret :i32 :args ((port :u64))
  (let ((i (ao2-port-index port)))
    (when (/= i #xFFFFFFFF) (setf (aref *ao2-port* i) 0 (aref *ao2-pcm* i) 0))
    0))

(defun ao2-gain-ok (value n)
 "N f32 gains at VALUE: each finite and not below 0"
  (declare (type u64 value n))
  (let ((ok t))
    (dotimes (c n)
      (let ((g (mem-read 32 (+ value (* 4 c)) :le)))
        (when (or (= (ldb (byte 8 23) g) #xFF) (and (logbitp 31 g) (/= (logand g #x7FFFFFFF) 0))) (setq ok nil))))
    ok))

(defun ao2-set-attributes (i attrs num)
 "port I's attributes from the NUM records at ATTRS -> 0 or the error; all checked before any is kept"
  (declare (type u64 i attrs num))
  (let ((seen 0) (err 0) (pcm-set 0) (pcm 0) (fmt (aref *ao2-pfmt* i)) (obj (ao2-object-p (aref *ao2-ptype* i))))
    (declare (type u64 seen err pcm-set pcm))
    (dotimes (n num)
      (let* ((a (+ attrs (* 24 n))) (id (mem-read 32 a :le)) (value (mem-read 64 (+ a 8) :le))
             (size (mem-read 64 (+ a 16) :le)))
        (when (and (= err 0)
                   (or (= id +ao2-attr-pcm+) (= id +ao2-attr-gain+) (= id +ao2-attr-position+)
                       (= id +ao2-attr-spread+) (= id +ao2-attr-ambisonics+)))
          (cond ((/= (logand seen (ash 1 id)) 0) (setq err +ao2-error-invalid-param+))
                (t (setq seen (logior seen (ash 1 id)))
                   ;; a locked port keeps its other attributes until the next Advance
                   (unless (and (/= id +ao2-attr-pcm+) (= (aref *ao2-plock* i) 1))
                     (cond ((and (/= id +ao2-attr-pcm+) (/= id +ao2-attr-gain+) (not obj))
                            (setq err +ao2-error-invalid-param+))
                           ((= value 0) (setq err +ao2-error-invalid-param+))
                           ((= id +ao2-attr-pcm+)
                            (if (< size 8)
                                (setq err +ao2-error-invalid-param+)
                                (setq pcm-set 1 pcm (mem-read 64 value :le))))
                           ((= id +ao2-attr-gain+)
                            (when (or (/= size (* 4 (ao2-channels fmt))) (not (ao2-gain-ok value (ao2-channels fmt))))
                              (setq err +ao2-error-invalid-param+))))))))))
    (when (and (= err 0) (= pcm-set 1))
      (setf (aref *ao2-pcm* i) (if (<= (logand fmt #x7F) 1) pcm 0)
            (aref *ao2-plock* i) (if obj 1 0)))
    err))

(defhle "libSceAudioOut2" "sceAudioOut2PortSetAttributes" :ret :i32 :args ((port :u64) (attrs :addr) (num :u32))
  (let ((i (ao2-port-index port)) (n (wrap 32 num)))
    (cond ((and (/= n 0) (= attrs 0)) +ao2-error-invalid-param+)
          ((= i #xFFFFFFFF) +ao2-error-invalid-port+)
          (t (ao2-set-attributes i attrs n)))))

;; (port *state): AudioOut2PortState (64 bytes: output u16 at 0, channels u8 at 2, volume s16 at 4,
;; reroute counter u16 at 6, flags u32 at 8, reserved): the port's route on a stereo main output, as
;; audio.lisp's sceAudioOutGetPortState: by its type (0 main, 1 BGM, 2 voice: the main output, at
;; most 2 channels; 3 pad speaker: output 4, 1 channel, volume 127; 4 personal: none (headphones
;; only); 5 aux: the main output's 2; 6 vibration: output 4, 2 channels); an object port the main
;; output's channels; volume -1 elsewhere; no 3D audio, flags 0. An unknown port reads as a main
;; port, as [KYTYPS5] libAudio2.cpp AudioOut2PortGetState answers
(defhle "libSceAudioOut2" "sceAudioOut2PortGetState" :ret :i32 :args ((port :u64) (state :addr))
  (if (= state 0)
      +ao2-error-invalid-pointer+
      (let ((i (ao2-port-index port)) (output 1) (chans 2) (vol #xFFFF))
        (when (/= i #xFFFFFFFF)
          (let ((type (aref *ao2-ptype* i)) (ch (ao2-channels (aref *ao2-pfmt* i))))
            (unless (ao2-object-p type)
              (setq chans (min ch 2))
              (case (logand type #xFF)
                (3 (setq output 4 chans 1 vol 127))
                (4 (setq output 0 chans 0))
                (5 (setq chans 2))
                (6 (setq output 4 chans 2))))))
        (dotimes (k 8) (mem-write 64 (+ state (* 8 k)) 0 :le))
        (mem-write 16 state output :le)
        (mem-write 8 (+ state 2) chans)
        (mem-write 16 (+ state 4) vol :le)
        0)))

;;; ---- the rest of libSceAudioOut2 ---------------------------------------------------------------
;;; Facts from [ANYPS5] core/libs/prx/libSceAudioOut/src (AudioOut2System.cpp, AudioOut2Low.cpp,
;;; AudioOut2Context.cpp, AudioOut2User.cpp, AudioOut2Mastering.cpp, AudioOut2SpeakerArray.cpp) and
;;; [KYTYPS5] src/libs/libAudio2.cpp, audioSpeakerArray.cpp: the low-latency ("Lo") calls are the
;;; same calls with the low-latency context's limits; mastering keeps only its state (no
;;; compressor runs: its meters read 0); the speaker info is a stereo television at +-30 degrees;
;;; the loudness of silence (-70, [KYTYPS5]'s minimum; [ANYPS5] answers 0).

(defconstant +ao2-error-not-initialized+ #x80268006)
(defconstant +ao2-error-invalid-handle+ #x80260503)       ; [ANYPS5] AudioOut2Internal.hpp
(defconstant +ao2-error-invalid-argument+ #x80260502)
(defconstant +ao2-error-invalid-grains+ #x8026800D)
(defconstant +ao2-error-invalid-user+ #x80268010)
(defconstant +ao2-error-mastering-invalid-api-param+ #x80268201)
(defconstant +ao2-error-mastering-not-initialized+ #x80268203)
(defconstant +ao2-error-mastering-invalid-states-id+ #x80268204)
(defconstant +ao2-error-mastering-invalid-flag+ #x80268205)
(defconstant +ao2-loudness-min+ #xC28C0000)               ; -70.0f

(declaim (type u32 *ao2-chat* *ao2-mastering*))
(defparameter *ao2-chat* 0)
(defparameter *ao2-mastering* 0)

;; (defhle-as lib name target): NAME is TARGET, the same arguments
(defmacro defhle-as (lib name target)
  `(defhle ,lib ,name () (,target cpu) (aref (isa.x86:x86-gprs cpu) 0)))

(defhle-as "libSceAudioOut2" "sceAudioOut2InitializeEx" hle/sceaudioout2initialize)
(defhle "libSceAudioOut2" "sceAudioOut2LoInit" :ret :i32 :args () (setq *ao2-init* 1) 0)
(defun ao2-destroy-all ()
  (dotimes (s +ao2-contexts+)
    (when (/= (aref *ao2-ctx* s) 0)
      (dotimes (k +ao2-slots+) (setf (aref *ao2-port* (+ (* s +ao2-slots+) k)) 0))
      (setf (aref *ao2-ctx* s) 0)))
  0)
(defhle "libSceAudioOut2" "sceAudioOut2Terminate" :ret :i32 :args () (ao2-destroy-all))
(defhle "libSceAudioOut2" "sceAudioOut2LoTerminate" :ret :i32 :args () (ao2-destroy-all))

(defhle "libSceAudioOut2" "sceAudioOut2EnableChat" :ret :i32 :args ()
  (if (= *ao2-init* 0) +ao2-error-not-initialized+ (progn (setq *ao2-chat* 1) 0)))
(defhle "libSceAudioOut2" "sceAudioOut2DisableChat" :ret :i32 :args ()
  (if (= *ao2-init* 0) +ao2-error-not-initialized+ (progn (setq *ao2-chat* 0) 0)))

;; (user-id attributes *handle): the attributes not read
(defhle "libSceAudioOut2" "sceAudioOut2UserCreateEx" :ret :i32 :args ((user-id :u32) (attrs :addr) (out :addr))
  (setf (aref (isa.x86:x86-gprs cpu) 6) out)
  (hle/sceaudioout2usercreate cpu)
  (aref (isa.x86:x86-gprs cpu) 0))

;; (user *context-attributes *port-attributes): PCM and gain on ports, none on contexts ([ANYPS5];
;; [KYTYPS5] answers more, which this port model does not keep)
(defhle "libSceAudioOut2" "sceAudioOut2UserGetSupportedAttributes" :ret :i32 :args ((user :u64) (cattr :addr) (pattr :addr))
  (let ((known 0))
    (dotimes (i +ao2-users+) (when (and (/= user 0) (= (aref *ao2-user* i) user)) (setq known 1)))
    (cond ((or (= user 0) (= user #xFFFFFFFFFFFFFFFF)) +ao2-error-invalid-user+)
          ((and (= cattr 0) (= pattr 0)) +ao2-error-invalid-param+)
          ((= known 0) +ao2-error-invalid-user+)
          (t (when (/= cattr 0) (mem-write 32 cattr 0 :le))
             (when (/= pattr 0) (mem-write 32 pattr 3 :le))
             0))))

;; (ctx attributes num): AudioOut2Attribute {u32 id, void *value #x8, u64 size #x10}; ids 0, 3, 4,
;; #x100 and ~0 are a port's, refused; id 2 needs a value
(defhle "libSceAudioOut2" "sceAudioOut2ContextSetAttributes" :ret :i32 :args ((ctx :u64) (attrs :addr) (num :u32))
  (cond ((= (ao2-find ctx) +ao2-contexts+) +ao2-error-invalid-handle+)
        ((= attrs 0) +ao2-error-invalid-param+)
        (t (let ((r 0))
             (dotimes (i (wrap 32 num))
               (let* ((a (+ attrs (* 24 i))) (id (mem-read 32 a :le)))
                 (when (and (= r 0) (or (= id 0) (= id 3) (= id 4) (= id #x100) (= id #xFFFFFFFF)
                                        (and (= id 2) (or (= (mem-read 64 (+ a 8) :le) 0)
                                                          (= (mem-read 64 (+ a 16) :le) 0)))))
                   (setq r +ao2-error-invalid-param+))))
             r))))
(defhle-as "libSceAudioOut2" "sceAudioOut2LoContextSetAttributes" hle/sceaudioout2contextsetattributes)

;; (ctx bed ...): a bed (a channel layout's buffers) written; not mixed
(defhle "libSceAudioOut2" "sceAudioOut2ContextBedWrite" :ret :i32 :args ((ctx :u64) (arg2 :u64) (arg3 :u64) (arg4 :u64) (arg5 :u64) (layout :u32) (flag :u8))
  (if (= (ao2-find ctx) +ao2-contexts+) +ao2-error-invalid-param+ 0))

;; the low-latency context: at most 32 ports, 128 object ports, grains 256..2048 in steps of 256,
;; a depth of 16 (64 with the Ex parameters: u32 extra ports (at most 21), u32 guaranteed);
;; its memory: #xB60 a port, the slot bitmaps, 24 bytes an object port to 128
(defun ao2-lo-memory (params ex)
 "PARAMS' (and EX's) low-latency context memory -> its size, or the error (#x80000000 and up)"
  (declare (type u64 params ex))
  (let ((maxp (mem-read 32 params :le)) (maxo (mem-read 32 (+ params 4) :le)) (guar (mem-read 32 (+ params 8) :le))
        (depth (mem-read 32 (+ params 12) :le)) (grains (mem-read 32 (+ params 16) :le))
        (extra (if (= ex 0) 0 (mem-read 32 ex :le))))
    (flet ((words (n) (+ 12 (* 4 (ash (+ n 31) -5)))))
      (cond ((or (> maxo #x80) (> maxp #x20) (> guar maxo)) +ao2-error-invalid-param+)
            ((or (< grains #x100) (> grains #x800) (/= (logand grains #xFF) 0)) +ao2-error-invalid-grains+)
            ((and (/= ex 0) (> extra #x15)) +ao2-error-invalid-param+)
            ((> depth (if (= ex 0) #x10 #x40)) +ao2-error-invalid-param+)
            (t (+ (* (+ maxp extra maxo) #xB60) (words maxp) (words maxo) (if (= ex 0) 0 (words extra))
                  (logand (+ (* maxo 24) #x7F) (lognot #x7F))))))))
(defun ao2-lo-query (params ex out)
  (declare (type u64 params ex out))
  (if (= params 0)
      +ao2-error-invalid-param+
      (let ((n (ao2-lo-memory params ex)))
        (cond ((>= n #x80000000) n)
              (t (when (/= out 0) (mem-write 64 out n :le)) 0)))))
(defhle "libSceAudioOut2" "sceAudioOut2LoContextQueryMemory" :ret :i32 :args ((params :addr) (out :addr)) (ao2-lo-query params 0 out))
(defhle "libSceAudioOut2" "sceAudioOut2LoContextQueryMemoryEx" :ret :i32 :args ((params :addr) (ex :addr) (out :addr)) (ao2-lo-query params ex out))
(defun ao2-lo-create (cpu params ex buffer size out)
  (declare (type isa.x86:x86 cpu) (type u64 params ex buffer size out))
  (if (or (= params 0) (= buffer 0) (= out 0))
      +ao2-error-invalid-param+
      (let ((n (progn (mem-write 64 out #xFFFFFFFFFFFFFFFF :le) (ao2-lo-memory params ex))))
        (cond ((>= n #x80000000) n)
              ((and (/= ex 0) (> (mem-read 32 (+ ex 4) :le) (mem-read 32 (+ params 4) :le))) +ao2-error-invalid-param+)
              ((< size n) +ao2-error-invalid-param+)
              (t (setf (aref (isa.x86:x86-gprs cpu) 7) params (aref (isa.x86:x86-gprs cpu) 6) buffer
                       (aref (isa.x86:x86-gprs cpu) 2) size (aref (isa.x86:x86-gprs cpu) 1) out)
                 (hle/sceaudioout2contextcreate cpu)
                 (aref (isa.x86:x86-gprs cpu) 0))))))
(defhle "libSceAudioOut2" "sceAudioOut2LoContextCreate" :ret :i32 :args ((params :addr) (buffer :addr) (size :usize) (out :addr))
  (ao2-lo-create cpu params 0 buffer size out))
(defhle "libSceAudioOut2" "sceAudioOut2LoContextCreateEx" :ret :i32 :args ((params :addr) (ex :addr) (buffer :addr) (size :usize) (out :addr))
  (ao2-lo-create cpu params ex buffer size out))
(defhle-as "libSceAudioOut2" "sceAudioOut2LoContextDestroy" hle/sceaudioout2contextdestroy)
(defhle-as "libSceAudioOut2" "sceAudioOut2LoContextAdvance" hle/sceaudioout2contextadvance)
(defhle-as "libSceAudioOut2" "sceAudioOut2LoContextPush" hle/sceaudioout2contextpush)
(defhle-as "libSceAudioOut2" "sceAudioOut2LoContextGetQueueLevel" hle/sceaudioout2contextgetqueuelevel)
;; (ctx attributes num): only ids #x1E and #x1F are a low-latency context's to read; their values
;; are not known, left as they are
(defhle "libSceAudioOut2" "sceAudioOut2LoContextGetAttributes" :ret :i32 :args ((ctx :u64) (attrs :addr) (num :u32))
  (cond ((= (ao2-find ctx) +ao2-contexts+) +ao2-error-invalid-param+)
        ((and (= attrs 0) (/= (wrap 32 num) 0)) +ao2-error-invalid-param+)
        (t (let ((r 0))
             (dotimes (i (wrap 32 num))
               (let ((id (mem-read 32 (+ attrs (* 24 i)) :le)))
                 (when (and (/= id #x1E) (/= id #x1F)) (setq r +ao2-error-invalid-param+))))
             r))))
(defhle-as "libSceAudioOut2" "sceAudioOut2LoPortCreate" hle/sceaudioout2portcreate)
(defhle-as "libSceAudioOut2" "sceAudioOut2LoPortCreateEx" hle/sceaudioout2portcreate)
(defhle-as "libSceAudioOut2" "sceAudioOut2PortCreateEx" hle/sceaudioout2portcreate)
(defhle-as "libSceAudioOut2" "sceAudioOut2LoPortDestroy" hle/sceaudioout2portdestroy)
(defhle-as "libSceAudioOut2" "sceAudioOut2LoPortSetAttributes" hle/sceaudioout2portsetattributes)
(defhle-as "libSceAudioOut2" "sceAudioOut2LoPortSetAttributesEx" hle/sceaudioout2portsetattributes)
(defhle-as "libSceAudioOut2" "sceAudioOut2PortSetAttributesEx" hle/sceaudioout2portsetattributes)
(defhle-as "libSceAudioOut2" "sceAudioOut2LoPortGetState" hle/sceaudioout2portgetstate)
;; (port *state *extra): the state, and an extra byte 0
(defhle "libSceAudioOut2" "sceAudioOut2LoPortGetStateEx" :ret :i32 :args ((port :u64) (state :addr) (extra :addr))
  (if (= state 0)
      +ao2-error-invalid-param+
      (let ((r (progn (hle/sceaudioout2portgetstate cpu) (aref (isa.x86:x86-gprs cpu) 0))))
        (when (and (= r 0) (/= extra 0)) (mem-write 8 extra 0))
        r)))

;;; system state, speakers

;; (*state): AudioOut2SystemState {f32 loudness}
(defhle "libSceAudioOut2" "sceAudioOut2GetSystemState" :ret :i32 :args ((state :addr))
  (if (= state 0) +ao2-error-invalid-argument+ (progn (mem-write 32 state +ao2-loudness-min+ :le) 0)))

;; (*info flags): AudioOut2SpeakerInfo (80 bytes: u8 type, u32 available bits #x4, u32 flags #x8,
;; 16 angles {s16 azimuth, s16 elevation} #x10): a television (type 0), front left and right
(defhle "libSceAudioOut2" "sceAudioOut2GetSpeakerInfo" :ret :i32 :args ((info :addr) (flags :u32))
  (cond ((= *ao2-init* 0) +ao2-error-not-initialized+)
        ((= info 0) +ao2-error-invalid-pointer+)
        ((> (wrap 32 flags) 1) +ao2-error-invalid-param+)
        (t (dotimes (k 4) (mem-write 32 (+ info (* 4 k)) 0 :le))
           (mem-write 32 (+ info 4) 3 :le)
           (dotimes (k 16) (mem-write 32 (+ info 16 (* 4 k)) #xFE98FE98 :le))    ; -360, -360
           (mem-write 32 (+ info 16) 30 :le)
           (mem-write 32 (+ info 20) #xFFE2 :le)                                   ; -30, 0
           0)))

;; (user-id output): outputs 0..2; user 0, or #xFF with an output other than 0 ([ANYPS5]'s
;; arguments; [KYTYPS5] takes a latency as well, kept nowhere here)
(defhle "libSceAudioOut2" "sceAudioOut2Set3DLatency" :ret :i32 :args ((user :i32) (output :u32))
  (let ((u (wrap 32 user)) (o (wrap 32 output)))
    (if (or (> o 2) (and (/= u 0) (or (/= u #xFF) (= o 0)))) +ao2-error-invalid-param+ 0)))

;; (*param): AudioOut2SystemDebugStateParam {u32 id, s32, void *param #x8, u64 size #x10}: only
;; id 1 (loudness, 8 bytes) is taken; id 2 of 8 bytes answers #x80268000
(defhle "libSceAudioOut2" "sceAudioOut2SetSystemDebugState" :ret :i32 :args ((param :addr))
  (if (= *ao2-init* 0)
      +ao2-error-not-initialized+
      (if (= param 0)
          +ao2-error-invalid-pointer+
          (let ((id (mem-read 32 param :le)) (p (mem-read 64 (+ param 8) :le)) (n (mem-read 64 (+ param 16) :le)))
            (cond ((and (= id #x20) (= n 4)) 0)
                  ((and (or (= id 1) (= id 2)) (= p 0)) +ao2-error-invalid-pointer+)
                  ((and (= id 2) (= n 8)) #x80268000)
                  ((or (/= id 1) (/= n 8)) +ao2-error-invalid-param+)
                  (t 0))))))

;;; mastering: init (flags 0; Ex also #x80000000), parameters taken, states of zero meters

(defun ao2-mastering-init (flags accepted)
  (declare (type u64 flags accepted))
  (cond ((= *ao2-init* 0) +ao2-error-not-initialized+)
        ((= *ao2-mastering* 1) 0)
        ((/= (logand flags (lognot accepted)) 0) +ao2-error-mastering-invalid-api-param+)
        (t (setq *ao2-mastering* 1) 0)))
(defhle "libSceAudioOut2" "sceAudioOut2MasteringInit" :ret :i32 :args ((flags :u32)) (ao2-mastering-init (wrap 32 flags) 0))
(defhle "libSceAudioOut2" "sceAudioOut2MasteringInitEx" :ret :i32 :args ((flags :u32)) (ao2-mastering-init (wrap 32 flags) #x80000000))
(defhle "libSceAudioOut2" "sceAudioOut2MasteringTerm" :ret :i32 :args ()
  (cond ((= *ao2-init* 0) +ao2-error-not-initialized+)
        ((= *ao2-mastering* 0) +ao2-error-mastering-not-initialized+)
        (t (setq *ao2-mastering* 0) 0)))
(defhle "libSceAudioOut2" "sceAudioOut2MasteringSetParam" :ret :i32 :args ((param :addr) (output :u32) (flags :u32))
  (cond ((= *ao2-init* 0) +ao2-error-not-initialized+)
        ((= *ao2-mastering* 0) +ao2-error-mastering-not-initialized+)
        ((= param 0) +ao2-error-mastering-invalid-api-param+)
        ((> (wrap 32 flags) 1) +ao2-error-mastering-invalid-flag+)
        (t 0)))
;; (*state output user): states id 1: header, 12 reserved, compressor {id #x01010001, size 208,
;; 8 reserved, rms[3][8], coeff[3][8]} at 16, limiter {id #x01010003, size 112, ...} at 224: 336
;; bytes; id 2: the compressor #x01020001 of [4][8] (272 bytes), the limiter at 288: 400 bytes
(defhle "libSceAudioOut2" "sceAudioOut2MasteringGetState" :ret :i32 :args ((state :addr) (output :u32) (user :u64))
  (cond ((= *ao2-init* 0) +ao2-error-not-initialized+)
        ((= *ao2-mastering* 0) +ao2-error-mastering-not-initialized+)
        ((= state 0) +ao2-error-invalid-pointer+)
        (t (let* ((id (mem-read 32 state :le)) (v2 (= id 2)) (csize (if v2 272 208)))
             (if (and (/= id 1) (/= id 2))
                 +ao2-error-mastering-invalid-states-id+
                 (progn (dotimes (k (floor (+ 16 csize 112) 4)) (mem-write 32 (+ state (* 4 k)) 0 :le))
                        (mem-write 32 state id :le)
                        (mem-write 32 (+ state 16) (if v2 #x01020001 #x01010001) :le)
                        (mem-write 32 (+ state 20) csize :le)
                        (mem-write 32 (+ state 16 csize) #x01010003 :le)
                        (mem-write 32 (+ state 20 csize) 112 :le)
                        0))))))

;;; speaker arrays and ambisonics. A speaker array is the game's memory: {u32 magic "AKPS"
;;; (#x53504B41), u32 speakers, 32 directions {f32 x, y, z}} (392 bytes, [ANYPS5]); the memory size
;;; asked is [KYTYPS5]'s (#x400 + #x40 a speaker (#x100 with ambisonics) + #x200 in 3D), more than
;;; that. Panning ([ANYPS5]): the first two speakers at gain 1. Ambisonics: SN3D-normalised real
;;; spherical harmonics in ACN order to order 5 (FuMa to order 3 by its channel order and weights)

(defconstant +ao2-spk-magic+ #x53504B41)
(defun ao2-spk-p (h) (declare (type u64 h)) (and (/= h 0) (= (mem-read 32 h :le) +ao2-spk-magic+)))

(defun ao2-spk-size (n is3d ambi)
  (declare (type u64 n is3d ambi))
  (let ((n (wrap 32 n)))
    (if (or (= n 0) (> n 32))
        +ao2-error-invalid-param+
        (+ #x400 (* n (if (/= (wrap 8 ambi) 0) #x100 #x40)) (if (/= (wrap 8 is3d) 0) #x200 0)))))
(defhle "libSceAudioOut2" "sceAudioOut2GetSpeakerArrayMemorySize" :ret :usize :args ((n :u32) (is3d :u8) (ambi :u8)) (ao2-spk-size n is3d ambi))
;; (*handle vbap ambisonics): VbapParams {f32[3] *positions, u32 speakers #x8, u8 3d #xC, void
;; *memory #x10, u64 size #x18}
(defun ao2-spk-create (out vbap)
  (declare (type u64 out vbap))
  (if (or (= out 0) (= vbap 0))
      +ao2-error-invalid-param+
      (let ((pos (mem-read 64 vbap :le)) (n (mem-read 32 (+ vbap 8) :le)) (m (mem-read 64 (+ vbap 16) :le))
            (size (mem-read 64 (+ vbap 24) :le)))
        (if (or (= pos 0) (= n 0) (> n 32) (= m 0) (< size 392) (/= (logand m 3) 0))
            +ao2-error-invalid-param+
            (progn (mem-write 32 m +ao2-spk-magic+ :le)
                   (mem-write 32 (+ m 4) n :le)
                   (dotimes (k (* 3 n)) (mem-write 32 (+ m 8 (* 4 k)) (mem-read 32 (+ pos (* 4 k)) :le) :le))
                   (mem-write 64 out m :le)
                   0)))))
(defhle "libSceAudioOut2" "sceAudioOut2SpeakerArrayCreate" :ret :i32 :args ((out :addr) (vbap :addr) (ambi :addr)) (ao2-spk-create out vbap))
(defhle "libSceAudioOut2" "sceAudioOut2SpeakerArrayDestroy" :ret :i32 :args ((h :addr))
  (if (ao2-spk-p h) (progn (mem-write 32 h 0 :le) 0) +ao2-error-invalid-param+))
;; (handle, position and spread in XMM0..2, *coefficients, count, height-aware, radius in XMM3)
(defhle "libSceAudioOut2" "sceAudioOut2GetSpeakerArrayCoefficients" :ret :u64 :args ((h :u64) (coef :u64) (n :u64))
  (if (or (not (ao2-spk-p h)) (= coef 0) (/= (wrap 32 n) (mem-read 32 (+ h 4) :le)))
      +ao2-error-invalid-param+
      (progn (dotimes (k (wrap 32 n)) (mem-write 32 (+ coef (* 4 k)) (if (< k 2) #x3F800000 0) :le)) 0)))

;; libSceAudio3d's speaker arrays are AudioOut2's ([ANYPS5] libSceAudio3d/Export.cpp: its parameters
;; (32 bytes) as VbapParams, no ambisonics; the coefficients' arguments as AudioOut2's)
(defhle "libSceAudio3d" "sceAudio3dCreateSpeakerArray" :ret :i32 :args ((out :addr) (params :addr)) (ao2-spk-create out params))
(defhle "libSceAudio3d" "sceAudio3dGetSpeakerArrayMemorySize" :ret :usize :args ((n :u32) (is3d :u8)) (ao2-spk-size n is3d 0))
(defhle-as "libSceAudio3d" "sceAudio3dDeleteSpeakerArray" hle/sceaudioout2speakerarraydestroy)
(defhle-as "libSceAudio3d" "sceAudio3dGetSpeakerArrayMixCoefficients" hle/sceaudioout2getspeakerarraycoefficients)
(defhle-as "libSceAudio3d" "sceAudio3dGetSpeakerArrayMixCoefficients2" hle/sceaudioout2getspeakerarraycoefficients)

(defun ao2-sn3d (acn x y z)
 "the SN3D real spherical harmonic of ACN channel ACN in the direction (X Y Z)"
  (declare (type u64 acn) (type double-float x y z))
  (let* ((n (let ((k 0)) (loop while (<= (* (+ k 1) (+ k 1)) acn) do (setq k (+ k 1))) k))
         (m (- acn (* n n) n)) (am (abs m))
         (len (sqrt (+ (* x x) (* y y) (* z z))))
         (s (if (> len 0d0) (/ z len) 0d0))
         (c (sqrt (max 0d0 (- 1d0 (* s s)))))
         (az (if (and (= x 0d0) (= y 0d0)) 0d0 (atan y x)))
         (p 1d0))
    (declare (type double-float len s c az p))
    ;; P(am, am) = (2am-1)!! c^am, then up the degree to n
    (loop for i from 1 to am do (setq p (* p (- (* 2 i) 1) c)))
    (when (> n am)
      (let ((p0 p) (p1 (* s (+ (* 2 am) 1) p)))
        (declare (type double-float p0 p1))
        (loop for l from (+ am 2) to n
              do (let ((p2 (/ (- (* s (- (* 2 l) 1) p1) (* (+ l am -1) p0)) (- l am))))
                   (setq p0 p1 p1 p2)))
        (setq p p1)))
    (let ((r 1d0))
      (declare (type double-float r))
      (loop for i from (+ (- n am) 1) to (+ n am) do (setq r (/ r i)))
      (* (sqrt (* (if (= m 0) 1d0 2d0) r)) p
         (if (< m 0) (sin (* am az)) (cos (* am az)))))))

(defun ao2-fuma-acn (k)
  (declare (type u64 k))
  (case k (0 0) (1 3) (2 1) (3 2) (4 6) (5 7) (6 5) (7 8) (8 4) (9 12) (10 13) (11 11) (12 14) (13 10)
    (14 15) (otherwise 9)))
(defun ao2-fuma-weight (k)
  (declare (type u64 k))
  (cond ((= k 0) (/ 1d0 (sqrt 2d0)))
        ((<= k 4) 1d0)
        ((<= k 8) (/ 2d0 (sqrt 3d0)))
        ((= k 9) 1d0)
        ((<= k 11) (sqrt (/ 45d0 32d0)))
        ((<= k 13) (/ 3d0 (sqrt 5d0)))
        (t (sqrt (/ 8d0 5d0)))))

;; (*param *coefficients, the direction {f32 x, y, z} in XMM0 (x, y) and XMM1 (z)): param {u32 kind
;; (0 ACN, 1 FuMa), s32 order}; the harmonics of the direction (z, -x, y); none: W only
(defhle "libSceAudioOut2" "sceAudioOut2GetAmbisonicsEncodeCoefficients" :ret :u64 :args ((param :u64) (coef :u64))
  (if (or (= param 0) (= coef 0))
      +ao2-error-invalid-param+
      (let* ((kind (mem-read 32 param :le)) (order (sext 32 (mem-read 32 (+ param 4) :le)))
             (xy (wrap 64 (hle-xmm 0)))
             (x (float (bits-f32 (ldb (byte 32 0) xy)) 1d0)) (y (float (bits-f32 (ldb (byte 32 32) xy)) 1d0))
             (z (float (bits-f32 (ldb (byte 32 0) (wrap 64 (hle-xmm 1)))) 1d0))
             (zero (not (> (+ (* x x) (* y y) (* z z)) 0d0))) (acn (= kind 0)))
        (cond ((and (/= kind 0) (/= kind 1)) +ao2-error-invalid-param+)
              ((and (not acn) (or (> order 3) (< order 0))) +ao2-error-invalid-param+)
              ((and acn (or (< order 0) (> order 5))) (if zero +ao2-error-invalid-param+ 0))
              (t (let ((ch (* (+ order 1) (+ order 1))))
                   (dotimes (k ch)
                     (let ((v (cond (zero (if (= k 0) (if acn 1d0 (ao2-fuma-weight 0)) 0d0))
                                    (acn (ao2-sn3d k z (- x) y))
                                    (t (* (ao2-fuma-weight k) (ao2-sn3d (ao2-fuma-acn k) z (- x) y))))))
                       (mem-write 32 (+ coef (* 4 k)) (f32-bits (float v 1f0)) :le)))
                   0))))))

;; (handle channel *coefficients count): CHANNEL #x40 + its ACN; each speaker's harmonic / speakers,
;; 0 above the order (speakers - 1) / 2 (at least 1) can decode
(defhle "libSceAudioOut2" "sceAudioOut2GetSpeakerArrayAmbisonicsCoefficients" :ret :i32 :args ((h :addr) (chan :u32) (coef :addr) (n :u32))
  (let ((acn (logand (wrap 32 chan) (lognot #x40))))
    (if (or (not (ao2-spk-p h)) (= coef 0) (/= (wrap 32 n) (mem-read 32 (+ h 4) :le))
            (= (logand chan #x40) 0) (>= acn 36))
        +ao2-error-invalid-param+
        (let* ((ns (mem-read 32 (+ h 4) :le))
               (order (let ((k 0)) (loop while (<= (* (+ k 1) (+ k 1)) acn) do (setq k (+ k 1))) k))
               (dec (max 1 (floor (- ns 1) 2))))
          (dotimes (k ns)
            (let* ((d (+ h 8 (* 12 k)))
                   (v (if (> order dec)
                          0d0
                          (/ (ao2-sn3d acn (float (bits-f32 (mem-read 32 d :le)) 1d0)
                                       (float (bits-f32 (mem-read 32 (+ d 4) :le)) 1d0)
                                       (float (bits-f32 (mem-read 32 (+ d 8) :le)) 1d0))
                             ns))))
              (mem-write 32 (+ coef (* 4 k)) (f32-bits (float v 1f0)) :le)))
          0))))

;; (*state): the Ex state's layout is not known: left as it is
(defhle "libSceAudioOut2" "sceAudioOut2GetSystemStateEx" :ret :i32 :args ((state :addr))
  (if (= *ao2-init* 0) +ao2-error-not-initialized+ 0))
;; the PS4-style mastering of libSceAudioOut: flags 1 refused (INVALID_FLAGS #x80260201)
(defhle "libSceAudioOut" "sceAudioOutMasteringInit" :ret :i32 :args ((flags :u32))
  (if (= (wrap 32 flags) 1) #x80260201 (progn (setq *aout-mastering* 1) 0)))
(defhle "libSceAudioOut" "sceAudioOutMasteringSetParam" :ret :i32 :args ((param :addr) (flags :u32))
  (if (= param 0) #x80260004 0))

;;; ---- libSceAudioOut (both versions): the functions with no known behaviour (no source implements
;;; them; names unknown for the #NIDs), registered so that a call is reported
(defhle-todo "libSceAudioOut"
  "#-3HTIXaIx7U" :ret :i32 :args ()
  "#0E-UkHm+hZI" :ret :i32 :args ()
  "#0Oz9yG27ovw" :ret :i32 :args ()
  "#0rE3t9ZgyXE" :ret :i32 :args ()
  "#1pWftEwJg6w" :ret :i32 :args ()
  "#5ChfcHOf3SM"
  "#7uryG3ZsXQU" :ret :i32 :args ()
  "#87IcZgIbuxQ" :ret :i32 :args ()
  "#8qn2ceJ4HVg" :ret :i32 :args ()
  "#9rWEssK8GMk" :ret :i32 :args ()
  "#BDnwsIqujuQ" :ret :i32 :args ()
  "#DEpjrJh-flc" :ret :i32 :args ()
  "#EeEaULhU2-g" :ret :i32 :args ()
  "#ElgxuhkuY-k" :ret :i32 :args ()
  "#GIcJie+rjvM" :ret :i32 :args ()
  "#GKzVK6pYgTk" :ret :i32 :args ()
  "#KeHpCnAvtGw" :ret :i32 :args ()
  "#NuGwMXbT8RU" :ret :i32 :args ()
  "#PNeVjMfwq1M" :ret :i32 :args ()
  "#PSg2qlLNCqM" :ret :i32 :args ()
  "#QEcXEGqvnb4" :ret :i32 :args ()
  "#UAk5DtTuUMo" :ret :i32 :args ()
  "#WKpJvbBdcbU" :ret :i32 :args ()
  "#WOfIge9NmBA" :ret :i32 :args ()
  "#YSm2BXd3gfE" :ret :i32 :args ()
  "#aFxSMCVm5mQ" :ret :i32 :args ()
  "#bd5H255vnsk" :ret :i32 :args ()
  "#cRISiyyeyps" :ret :i32 :args ()
  "#cYDvFPDrl6g" :ret :i32 :args ()
  "#dDyfkQG1MPc" :ret :i32 :args ()
  "#f3xQNbru2m8" :ret :i32 :args ()
  "#fcv6kkqIs1Y" :ret :i32 :args ()
  "#g-JTbmmuf7M" :ret :i32 :args ()
  "#gaUU6uC15vs" :ret :i32 :args ()
  "#jEcHKuQ4k8I" :ret :i32 :args ()
  "#lyHeaetMYXg" :ret :i32 :args ()
  "#mWypJWwaLcc" :ret :i32 :args ()
  "#rSyeebu6wWI" :ret :i32 :args ()
  "#spvw78DsDzU" :ret :i32 :args ()
  "#tKumjQSzhys"
  "#tqTyWw6NgyU" :ret :i32 :args ()
  "#tvPlXmc4MHs" :ret :i32 :args ()
  "#tylNHKM16GA" :ret :i32 :args ()
  "#yd-81WQGSTw" :ret :i32 :args ()
  "#yt9g5kdJy1o" :ret :i32 :args ()
  "sceAudioOut2AllAudioMainToHeadphoneForDiag" :ret :i32 :args ()
  "sceAudioOut2ArbitrationInitialize" :ret :i32 :args ()
  "sceAudioOut2AssignHRTF" :ret :i32 :args ()
  "sceAudioOut2CustomHrtfIsExist" :ret :i32 :args ()
  "sceAudioOut2DebugStateCtrl" :ret :i32 :args ()
  "sceAudioOut2Enable3DAudioForUserForCronos" :ret :i32 :args ()
  "sceAudioOut2EnableCinematicVrRotation" :ret :i32 :args ()
  "sceAudioOut2EnableMonoHpOutput" :ret :i32 :args ()
  "sceAudioOut2EnableTVCorrection" :ret :i32 :args ()
  "sceAudioOut2EnableTVVirtual" :ret :i32 :args ()
  "sceAudioOut2GetDebugMemoryInfo" :ret :i32 :args ()
  "sceAudioOut2GetHrtfIdForCronos" :ret :i32 :args ()
  "sceAudioOut2GetIpcHandle" :ret :i32 :args ()
  "sceAudioOut2GetLoContextHandle" :ret :i32 :args ()
  "sceAudioOut2GetLoContextParam" :ret :i32 :args ()
  "sceAudioOut2GetMainUserHandle" :ret :i32 :args ()
  "sceAudioOut2GetSystemDebugState" :ret :i32 :args ()
  "sceAudioOut2GetTvCorrectionInfo" :ret :i32 :args ()
  "sceAudioOut2LoPortGetAttributes" :ret :i32 :args ((port :u64) (attributes :addr) (num :u32))
  "sceAudioOut2LoPortGetParam" :ret :i32 :args ()
  "sceAudioOut2MbusInit" :ret :i32 :args ()
  "sceAudioOut2MbusSetCaesarParam" :ret :i32 :args ()
  "sceAudioOut2MbusSetConnections" :ret :i32 :args ()
  "sceAudioOut2MbusSetDeviceConnections" :ret :i32 :args ()
  "sceAudioOut2MbusSetHeadphoneOutMode" :ret :i32 :args ()
  "sceAudioOut2MbusSetMorpheusParam" :ret :i32 :args ()
  "sceAudioOut2MbusSetPortConnections" :ret :i32 :args ()
  "sceAudioOut2MbusSetPortStatuses" :ret :i32 :args ()
  "sceAudioOut2MbusSetSparkParam" :ret :i32 :args ()
  "sceAudioOut2MbusUserLoginFor3DAudio" :ret :i32 :args ()
  "sceAudioOut2PortRegister" :ret :i32 :args ()
  "sceAudioOut2PortUnregister" :ret :i32 :args ()
  "sceAudioOut2ReportRegisterHandler" :ret :i32 :args ()
  "sceAudioOut2ReportUnregisterHandler" :ret :i32 :args ()
  "sceAudioOut2SetDebugAudioMode" :ret :i32 :args ()
  "sceAudioOut2SetDebugHeadphoneMode" :ret :i32 :args ()
  "sceAudioOut2SetHearingAssist" :ret :i32 :args ()
  "sceAudioOut2SetHrtfIdForCronos" :ret :i32 :args ()
  "sceAudioOut2SetSparkEQ" :ret :i32 :args ()
  "sceAudioOut2SetSpeakerInfo" :ret :i32 :args ()
  "sceAudioOut2SetSpeakerInfoForCronos" :ret :i32 :args ()
  "sceAudioOut2SetTvCorrectionInfo" :ret :i32 :args ()
  "sceAudioOutArbitrationInitialize" :ret :i32 :args ()
  "sceAudioOutAssignHRTF" :ret :i32 :args ()
  "sceAudioOutAttachToApplicationByPid" :ret :i32 :args ()
  "sceAudioOutChangeAppModuleState" :ret :i32 :args ()
  "sceAudioOutCustomHrtfIsExist" :ret :i32 :args ()
  "sceAudioOutDetachFromApplicationByPid" :ret :i32 :args ()
  "sceAudioOutDeviceIdOpen" :ret :i32 :args ((device-id :u64) (type :i32) (index :i32) (length :u32) (frequency :i32) (parameter :u32))
  "sceAudioOutEnable3DAudioByArbitration" :ret :i32 :args ()
  "sceAudioOutEnable3DAudioForUser" :ret :i32 :args ()
  "sceAudioOutEnableCinematicVrRotation" :ret :i32 :args ()
  "sceAudioOutEnableMonoHpOutput" :ret :i32 :args ()
  "sceAudioOutEnableTVCorrection" :ret :i32 :args ()
  "sceAudioOutEnableTVVirtual" :ret :i32 :args ()
  "sceAudioOutEnableVrControllerLowPowerMode" :ret :i32 :args ()
  "sceAudioOutExConfigureOutputMode" :ret :i32 :args ()
  "sceAudioOutExGetLastOutputTime" :ret :i32 :args ()
  "sceAudioOutExGetOutputInfo" :ret :i32 :args ()
  "sceAudioOutExGetSystemInfo" :ret :i32 :args ()
  "sceAudioOutExPtClose" :ret :i32 :args ()
  "sceAudioOutExPtGetLastOutputTime" :ret :i32 :args ()
  "sceAudioOutExPtOpen" :ret :i32 :args ()
  "sceAudioOutExSystemInfoIsSupportedAudioOutExMode" :ret :i32 :args ()
  "sceAudioOutGetFocusEnablePid" :ret :i32 :args ()
  "sceAudioOutGetHandleStatusInfo" :ret :i32 :args ()
  "sceAudioOutGetInfo" :ret :i32 :args ()
  "sceAudioOutGetInfoOpenNum" :ret :i32 :args ()
  "sceAudioOutGetSimulatedBusUsableStatusByBusType" :ret :i32 :args ()
  "sceAudioOutGetSimulatedHandleStatusInfo2" :ret :i32 :args ()
  "sceAudioOutOpenEx" :ret :i32 :args ()
  "sceAudioOutPtClose" :ret :i32 :args ()
  "sceAudioOutPtGetLastOutputTime" :ret :i32 :args ()
  "sceAudioOutPtOpen" :ret :i32 :args ()
  "sceAudioOutSetAllMute" :ret :i32 :args ()
  "sceAudioOutSetCaesarVolume" :ret :i32 :args ()
  "sceAudioOutSetChatBalance" :ret :i32 :args ()
  "sceAudioOutSetHeadphoneOutMode" :ret :i32 :args ()
  "sceAudioOutSetPadJackVolume" :ret :i32 :args ()
  "sceAudioOutSetPadSpkVolume" :ret :i32 :args ((handle :i32) (volume :i32))
  "sceAudioOutSetRecMode" :ret :i32 :args ()
  "sceAudioOutSetSparkEQ" :ret :i32 :args ()
  "sceAudioOutSetSystemDebugState" :ret :i32 :args ()
  "sceAudioOutSetUsbVolume" :ret :i32 :args ()
  "sceAudioOutSetVolumeDown" :ret :i32 :args ()
  "sceAudioOutSysConfigureOutputMode" :ret :i32 :args ()
  "sceAudioOutSysGetLastOutputTime" :ret :i32 :args ()
  "sceAudioOutSysGetMonitorInfo" :ret :i32 :args ()
  "sceAudioOutSysGetOutputInfo" :ret :i32 :args ()
  "sceAudioOutSysGetSystemInfo" :ret :i32 :args ()
  "sceAudioOutSysHdmiMonitorInfoIsSupportedAudioOutMode" :ret :i32 :args ())
