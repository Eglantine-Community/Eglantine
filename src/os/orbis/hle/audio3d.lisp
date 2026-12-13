;;;; audio3d.lisp - libSceAudio3d: the 3D audio port, its objects and beds, paced and mute.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; One port (id 0), opened by the system user at 48 kHz in the advance-and-push mode: a game
;;;; reserves objects, gives them attributes (PCM, position, spread, gain, ...) and beds (2, 6 or 8
;;;; channels), advances (a grain mixed into the port's queue) and pushes (the queue played, as an
;;;; AudioOut port would, a grain at a time: a push returns when the last grain it gave has started).
;;;; Nothing is heard: the mix is not computed. AudioOut ports a game opens through the library are
;;;; AudioOut's own, their grains taken at the next push. The speaker array functions are AudioOut2's
;;;; (src/sys/ps5/hle/aout2.lisp).
;;;;
;;;; Facts from [ANYPS5] core/libs/prx/libSceAudio3d (Export.cpp: the error codes, the open
;;;; parameters' defaults and checks, the queue and its depth, the beds' and attributes' checks, the
;;;; port's attributes, status and report handlers, the errors' texts) and [KYTYPS5] src/libs/audio3d.cpp
;;;; (ObjectSetAttribute as SetAttributes of one; the attribute's layout). No code taken.

(in-package :os.orbis)

(defconstant +a3d-port+ #x80EA0002)
(defconstant +a3d-object+ #x80EA0003)
(defconstant +a3d-param+ #x80EA0004)
(defconstant +a3d-resources+ #x80EA0006)
(defconstant +a3d-not-ready+ #x80EA0007)
(defconstant +a3d-not-supported+ #x80EA0008)
(defconstant +a3d-objects+ 512)

(defmacro defa3d-state (type &rest names)
  `(progn (declaim (type ,type ,@names)) ,@(loop for s in names collect `(defparameter ,s 0))))
;; initialized; the port: open, queue depth, grain (samples), buffer mode, max objects, beds, the
;; queue's grains, beds waiting, the device's end (us of the guest clock), the next object id
(defa3d-state u32 *a3d-init* *a3d-open* *a3d-depth* *a3d-grain* *a3d-mode* *a3d-max* *a3d-nbeds* *a3d-level*
  *a3d-beds* *a3d-next*)
(defa3d-state u64 *a3d-due*)
(declaim (type (simple-array u32 (512)) *a3d-ids*))
(defparameter *a3d-ids* (make-array 512 :element-type 'u32 :initial-element 0))
;; AudioOut ports opened through the library: handle (0 free), grains waiting, closed with the port
(declaim (type (simple-array u32 (8)) *a3d-ao* *a3d-ao-pending* *a3d-ao-closed*))
(defparameter *a3d-ao* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *a3d-ao-pending* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *a3d-ao-closed* (make-array 8 :element-type 'u32 :initial-element 0))

(defun a3d-port-p (id) (declare (type u64 id)) (and (= *a3d-open* 1) (= (wrap 32 id) 0)))
(defun a3d-object (id)
  "object ID's slot, 512 when none"
  (declare (type u64 id))
  (let ((s +a3d-objects+))
    (dotimes (i +a3d-objects+) (when (and (/= id 0) (= (aref *a3d-ids* i) id)) (setq s i)))
    s))
(defun a3d-ao (h)
  "an AudioOut handle's slot among the library's, 8 when none"
  (declare (type u64 h))
  (let ((s 8)) (dotimes (i 8) (when (and (/= h 0) (= (aref *a3d-ao* i) h)) (setq s i))) s))

(defhle "libSceAudio3d" "sceAudio3dInitialize" :ret :i32 :args ((reserved :i64))
  (if (/= reserved 0) +a3d-param+ (progn (setq *a3d-init* 1) 0)))
(defhle "libSceAudio3d" "sceAudio3dTerminate" :ret :i32 :args ()
  (if (or (= *a3d-init* 0) (= *a3d-open* 1)) +a3d-not-ready+ (progn (setq *a3d-init* 0) 0)))

;;; Audio3dOpenParameters (#x28 bytes; #x20 without the beds): size u64, grain #x8, rate #xC (0: 48
;;; kHz), max objects #x10, queue depth #x14, buffer mode #x18 (2: advance and push), beds #x20.
;;; Defaults #x20, 256, 0, 512, 2, 2.
(defhle "libSceAudio3d" "sceAudio3dGetDefaultOpenParameters" :ret :void :args ((p :addr))
  (when (/= p 0)
    (dotimes (k 4) (mem-write 64 (+ p (* 8 k)) 0 :le))
    (mem-write 64 p #x20 :le) (mem-write 32 (+ p 8) 256 :le) (mem-write 32 (+ p #x10) 512 :le)
    (mem-write 32 (+ p #x14) 2 :le) (mem-write 32 (+ p #x18) 2 :le))
  0)
(defun a3d-open (user p out)
  (declare (type u64 user p out))
  (let ((size (if (= p 0) 0 (mem-read 64 p :le))))
    (cond ((= *a3d-init* 0) +a3d-not-ready+)
          ((or (= p 0) (= out 0)) +a3d-param+)
          ((and (/= size #x20) (/= size #x28)) +a3d-param+)
          (t (let ((grain (mem-read 32 (+ p 8) :le)))
               (cond ((/= (wrap 32 user) #xFF) +a3d-param+)
                     ((/= (mem-read 32 (+ p #xC) :le) 0) +a3d-param+)
                     ((or (< grain #x100) (/= (logand grain #xFF) 0)) +a3d-param+)
                     ((or (= (mem-read 32 (+ p #x10) :le) 0) (= (mem-read 32 (+ p #x14) :le) 0)) +a3d-param+)
                     ((/= (mem-read 32 (+ p #x18) :le) 2) +a3d-param+)
                     ((= *a3d-open* 1) +a3d-resources+)
                     (t (setq *a3d-open* 1 *a3d-depth* (mem-read 32 (+ p #x14) :le) *a3d-grain* grain *a3d-mode* 2
                              *a3d-max* (min +a3d-objects+ (mem-read 32 (+ p #x10) :le))
                              *a3d-nbeds* (if (= size #x28) (mem-read 32 (+ p #x20) :le) 2)
                              *a3d-level* 0 *a3d-beds* 0 *a3d-due* 0 *a3d-next* 0)
                        (dotimes (i +a3d-objects+) (setf (aref *a3d-ids* i) 0))
                        (mem-write 32 out 0 :le)
                        0)))))))
(defhle "libSceAudio3d" "sceAudio3dPortOpen" :ret :i32 :args ((user :i32) (p :addr) (out :addr)) (a3d-open user p out))
(defhle "libSceAudio3d" "sceAudio3dPortOpenEx" :ret :i32 :args ((user :i32) (p :addr) (out :addr)) (a3d-open user p out))
(defhle "libSceAudio3d" "sceAudio3dPortClose" :ret :i32 :args ((id :u32))
  (if (not (a3d-port-p id))
      +a3d-port+
      (progn (dotimes (i 8) (when (/= (aref *a3d-ao* i) 0) (setf (aref *a3d-ao-closed* i) 1)))
             (setq *a3d-open* 0)
             0)))
(defhle "libSceAudio3d" "sceAudio3dPortDestroy" :ret :i32 :args ((id :u32))
  (if (not (a3d-port-p id)) +a3d-port+ (progn (dotimes (i 8) (when (/= (aref *a3d-ao* i) 0) (setf (aref *a3d-ao-closed* i) 1)))
                                              (setq *a3d-open* 0) 0)))

;;; ---- objects -----------------------------------------------------------------------------------------
;;; ids from 1 up (never #xFFFFFFFF); the attribute ids 1 (PCM) .. 11 (output route), 7 resetting the
;;; state; Audio3dAttribute (24 bytes): id, value #x8, size #x10; Audio3dPcm: format (0 s16, 1 f32),
;;; samples #x8, count #x10.

(defhle "libSceAudio3d" "sceAudio3dObjectReserve" :ret :i32 :args ((id :u32) (out :addr))
  (cond ((not (a3d-port-p id)) +a3d-port+)
        ((= out 0) +a3d-param+)
        (t (mem-write 32 out #xFFFFFFFF :le)
           (let ((used 0) (free +a3d-objects+))
             (dotimes (i +a3d-objects+)
               (if (/= (aref *a3d-ids* i) 0) (setq used (+ used 1)) (when (= free +a3d-objects+) (setq free i))))
             (if (or (>= used *a3d-max*) (= free +a3d-objects+))
                 +a3d-resources+
                 (progn (setq *a3d-next* (wrap 32 (+ *a3d-next* 1)))
                        (loop while (or (= *a3d-next* 0) (= *a3d-next* #xFFFFFFFF) (/= (a3d-object *a3d-next*) +a3d-objects+))
                              do (setq *a3d-next* (wrap 32 (+ *a3d-next* 1))))
                        (setf (aref *a3d-ids* free) *a3d-next*)
                        (mem-write 32 out *a3d-next* :le)
                        0))))))
(defhle "libSceAudio3d" "sceAudio3dObjectUnreserve" :ret :i32 :args ((id :u32) (obj :u32))
  (cond ((not (a3d-port-p id)) +a3d-port+)
        ((= (a3d-object (wrap 32 obj)) +a3d-objects+) +a3d-object+)
        (t (setf (aref *a3d-ids* (a3d-object (wrap 32 obj))) 0) 0)))

(defun a3d-attr (a)
  "attribute A's check -> 0, the parameter error, or 1 when its value is missing"
  (declare (type u64 a))
  (let ((id (mem-read 32 a :le)) (v (mem-read 64 (+ a 8) :le)))
    (cond ((or (< id 1) (> id 11)) +a3d-param+)
          ((= id 1) (if (or (= v 0) (= (mem-read 32 (+ v #x10) :le) 0) (> (mem-read 32 v :le) 1)) +a3d-param+ 0))
          ((and (/= id 7) (= v 0)) 1)
          (t 0))))
(defun a3d-set-attrs (id obj n attrs)
  (declare (type u64 id obj n attrs))
  (cond ((or (= n 0) (= attrs 0)) +a3d-param+)
        ((not (a3d-port-p id)) +a3d-port+)
        (t (let ((r 0) (missing 0))
             (dotimes (i n)
               (when (= r 0)
                 (let ((c (a3d-attr (+ attrs (* 24 i))))) (if (= c 1) (setq missing 1) (setq r c)))))
             (cond ((/= r 0) r)
                   ((= (a3d-object (logand obj #x7FFFFFFF)) +a3d-objects+) +a3d-object+)
                   ((= missing 1) +a3d-param+)
                   (t 0))))))                                     ; taken, not applied (no mix)
(defhle "libSceAudio3d" "sceAudio3dObjectSetAttributes" :ret :i32 :args ((id :u32) (obj :u32) (n :u64) (attrs :addr)) (a3d-set-attrs id (wrap 32 obj) n attrs))
;; (port object attribute value size): one attribute, built in a scratch block of the kernel's
(declaim (type u64 *a3d-one*))
(defparameter *a3d-one* 0)
(defhle "libSceAudio3d" "#V1FBFpNIAzk" :ret :i32 :args ((id :u32) (obj :u32) (attr :u32) (v :addr) (size :usize))       ; ObjectSetAttribute
  (when (= *a3d-one* 0) (setq *a3d-one* (kmem-alloc 32 16)))
  (mem-write 32 *a3d-one* (wrap 32 attr) :le) (mem-write 32 (+ *a3d-one* 4) 0 :le)
  (mem-write 64 (+ *a3d-one* 8) v :le) (mem-write 64 (+ *a3d-one* 16) size :le)
  (a3d-set-attrs id (wrap 32 obj) 1 *a3d-one*))

;;; ---- beds, the queue, pushes ---------------------------------------------------------------------------

;; (port channels format buffer samples [route]): 2, 6 or 8 channels; s16 or f32, the buffer aligned to
;; a sample; the route both (a PS5 process); at most the queue's depth of beds waiting
(defun a3d-bed (id ch fmt buf n route)
  (declare (type u64 id ch fmt buf n route))
  (cond ((not (a3d-port-p id)) +a3d-port+)
        ((not (or (= ch 2) (= ch 6) (= ch 8))) +a3d-param+)
        ((> fmt 1) +a3d-param+)
        ((/= route 0) +a3d-param+)
        ((or (= buf 0) (= n 0)) +a3d-param+)
        ((/= (logand buf (if (= fmt 0) 1 3)) 0) +a3d-param+)
        ((>= *a3d-beds* *a3d-depth*) +a3d-not-ready+)
        (t (setq *a3d-beds* (+ *a3d-beds* 1)) 0)))
(defhle "libSceAudio3d" "sceAudio3dBedWrite" :ret :i32 :args ((id :u32) (ch :u32) (fmt :u32) (buf :addr) (n :u32)) (a3d-bed id (wrap 32 ch) (wrap 32 fmt) buf (wrap 32 n) 0))
(defhle "libSceAudio3d" "sceAudio3dBedWrite2" :ret :i32 :args ((id :u32) (ch :u32) (fmt :u32) (buf :addr) (n :u32) (route :u32) (a6 :bool))
  (a3d-bed id (wrap 32 ch) (wrap 32 fmt) buf (wrap 32 n) (wrap 32 route)))

(defhle "libSceAudio3d" "sceAudio3dPortAdvance" :ret :i32 :args ((id :u32))
  (cond ((not (a3d-port-p id)) +a3d-port+)
        ((/= *a3d-mode* 2) +a3d-not-supported+)
        ((>= *a3d-level* *a3d-depth*) +a3d-not-ready+)
        (t (when (> *a3d-beds* 0) (setq *a3d-beds* (- *a3d-beds* 1)))
           (setq *a3d-level* (+ *a3d-level* 1))
           0)))
;; (port blocking): the grains past the last (async) or all (sync) given to the device, which plays
;; them one after another from its end or now; the call waits until the last has started. The
;; library's AudioOut ports' grains are taken with them
(defhle "libSceAudio3d" "sceAudio3dPortPush" :ret :i32 :args ((id :u32) (blocking :u32))
  (cond ((not (a3d-port-p id)) +a3d-port+)
        ((= (thread-phase) 1) (thread-sleep 1))                       ; the wait's second half
        (t (let* ((keep (if (= (wrap 32 blocking) 1) 0 (- *a3d-depth* 1))) (n (if (> *a3d-level* keep) (- *a3d-level* keep) 0))
                  (now (floor *cpu-insns* 1600)) (g (floor (* 1000000 *a3d-grain*) 48000)))
             (dotimes (i 8) (setf (aref *a3d-ao-pending* i) 0))
             (if (= n 0)
                 0
                 (progn (setq *a3d-level* keep *a3d-due* (+ (max *a3d-due* now) (* n g)))
                        (if (> (- *a3d-due* g) now) (thread-sleep (- *a3d-due* g now)) 0)))))))
(defhle "libSceAudio3d" "sceAudio3dPortGetQueueLevel" :ret :i32 :args ((id :u32) (level :addr) (avail :addr))
  (cond ((not (a3d-port-p id)) +a3d-port+)
        ((and (= level 0) (= avail 0)) +a3d-param+)
        (t (when (/= level 0) (mem-write 32 level *a3d-level* :le))
           (when (/= avail 0) (mem-write 32 avail (- *a3d-depth* *a3d-level*) :le))
           0)))
(defhle "libSceAudio3d" "sceAudio3dPortFlush" :ret :i32 :args ((id :u32))
  (if (not (a3d-port-p id))
      +a3d-port+
      (progn (setq *a3d-level* 0) (dotimes (i 8) (setf (aref *a3d-ao-pending* i) 0)) 0)))

;;; ---- the port's attributes and status --------------------------------------------------------------
;;; #x10001 the late reverb level (f32 0..1), #x10002 the downmix spread radius (0.1..2), #x10003 the
;;; downmix spread's height awareness (any value). The status: downmix (1), "Downmix ()".

(defhle "libSceAudio3d" "sceAudio3dPortGetAttributesSupported" :ret :i32 :args ((id :u32) (attrs :addr) (n :addr))
  (cond ((not (a3d-port-p id)) +a3d-port+)
        ((= n 0) +a3d-param+)
        (t (mem-write 32 n 3 :le)
           (when (/= attrs 0) (dotimes (k 3) (mem-write 32 (+ attrs (* 4 k)) (+ #x10001 k) :le)))
           0)))
(defun a3d-f32-in (v size lo hi)
  "a f32 attribute at V of SIZE bytes in LO..HI (f32 bits, both positive) -> 0 or the parameter error"
  (declare (type u64 v size lo hi))
  (if (or (= v 0) (/= size 4))
      +a3d-param+
      (let ((x (mem-read 32 v :le)))
        ;; positive floats order as their bits; a negative one or a NaN is out
        (if (and (= (ldb (byte 1 31) x) 0) (>= x lo) (<= x hi)) 0 +a3d-param+))))
(defhle "libSceAudio3d" "sceAudio3dPortSetAttribute" :ret :i32 :args ((id :u32) (attr :u32) (v :addr) (size :usize))
  (cond ((not (a3d-port-p id)) +a3d-port+)
        ((= (wrap 32 attr) #x10001) (a3d-f32-in v size 0 #x3F800000))
        ((= (wrap 32 attr) #x10002) (a3d-f32-in v size #x3DCCCCCD #x40000000))
        ((= (wrap 32 attr) #x10003) (if (= v 0) +a3d-param+ 0))
        (t +a3d-param+)))
(defmacro a3d-cstr (p s)
  "the string S and a NUL written at P"
  `(progn ,@(loop for c across s for i from 0 collect `(mem-write 8 (+ ,p ,i) ,(char-code c)))
          (mem-write 8 (+ ,p ,(length s)) 0)))
(defhle "libSceAudio3d" "sceAudio3dPortGetStatus" :ret :i32 :args ((id :u32) (status :addr) (desc :addr) (size :usize))
  (cond ((not (a3d-port-p id)) +a3d-port+)
        (t (when (/= status 0) (mem-write 32 status 1 :le))
           (when (and (/= desc 0) (/= size 0))
             (let ((tmp (+ (a3d-texts) 224)) (n (min (- size 1) 10)))
               (dotimes (i n) (mem-write 8 (+ desc i) (mem-read 8 (+ tmp i))))
               (mem-write 8 (+ desc n) 0)))
           0)))
;; the errors' texts and the status's: one block of the kernel's, made once
(declaim (type u64 *a3d-texts*))
(defparameter *a3d-texts* 0)
(defun a3d-texts ()
  (when (= *a3d-texts* 0)
    (setq *a3d-texts* (kmem-alloc 256 16))
    (a3d-cstr *a3d-texts* "port does not exist") (a3d-cstr (+ *a3d-texts* 32) "object does not exist")
    (a3d-cstr (+ *a3d-texts* 64) "invalid parameter") (a3d-cstr (+ *a3d-texts* 96) "out of memory")
    (a3d-cstr (+ *a3d-texts* 128) "out of resources") (a3d-cstr (+ *a3d-texts* 160) "not ready")
    (a3d-cstr (+ *a3d-texts* 192) "(unknown)") (a3d-cstr (+ *a3d-texts* 224) "Downmix ()"))
  *a3d-texts*)
(defhle "libSceAudio3d" "sceAudio3dStrError" :ret :addr :args ((err :i32))
  (let ((i (wrap 32 (- (wrap 32 err) #x80EA0002)))) (+ (a3d-texts) (* 32 (if (< i 6) i 6)))))

;;; ---- report handlers: 4 types of 8 slots; a handle the slot's number + 1 (no report is made) ----------
(declaim (type (simple-array u64 (32)) *a3d-reports*))
(defparameter *a3d-reports* (make-array 32 :element-type 'u64 :initial-element 0))
(defhle "libSceAudio3d" "sceAudio3dReportRegisterHandler" :ret :i32 :args ((type :u32) (fn :addr) (user :addr) (out :addr))
  (cond ((>= (wrap 32 type) 4) #xFFFFFFFC)
        ((= fn 0) #xFFFFFFFE)
        (t (let ((s 8))
             (dotimes (i 8) (when (and (= s 8) (= (aref *a3d-reports* (+ (* 8 (wrap 32 type)) i)) 0)) (setq s i)))
             (if (= s 8)
                 (progn (when (/= out 0) (mem-write 64 out #xFFFFFFFF :le)) #xFFFFFFFD)
                 (let ((k (+ (* 8 (wrap 32 type)) s)))
                   (setf (aref *a3d-reports* k) fn)
                   (when (/= out 0) (mem-write 64 out (+ k 1) :le))
                   0))))))
(defhle "libSceAudio3d" "sceAudio3dReportUnregisterHandler" :ret :i32 :args ((h :u64))
  (if (or (< h 1) (> h 32) (= (aref *a3d-reports* (- h 1)) 0))
      #xFFFFFFFF
      (progn (setf (aref *a3d-reports* (- h 1)) 0) 0)))

;;; ---- AudioOut ports through the library ------------------------------------------------------------------
;;; (port user type index len freq param): the port open, a type >= 0, LEN the port's grain; then an
;;; AudioOut port (sceAudioOutOpen's), kept with the library's; Output (handle data) takes a grain
;;; (at most the queue's depth waiting until the next push); Close closes it (also after the port's).

(defhle "libSceAudio3d" "sceAudio3dAudioOutOpen" :ret :i32 :args ((id :u32) (user :i32) (type :i32) (index :i32) (len :u32) (freq :u32) (param :u32))
  (cond ((not (a3d-port-p id)) +a3d-port+)
        ((or (logbitp 31 (wrap 32 type)) (/= (wrap 32 len) *a3d-grain*)) +a3d-param+)
        ((> (logand (stack-arg 0) #xFF) 7) #x80260007)                 ; AudioOut's INVALID_FORMAT
        (t (let ((s 8))
             (dotimes (i 8) (when (and (= s 8) (= (aref *a3d-ao* i) 0)) (setq s i)))
             (if (= s 8)
                 +a3d-resources+
                 (let ((h (aout-open-port (wrap 32 type) (wrap 32 len) (max 1 (wrap 32 freq)) (logand (stack-arg 0) #xFF))))
                   (when (and (>= h 1) (<= h 8))
                     (setf (aref *a3d-ao* s) h (aref *a3d-ao-pending* s) 0 (aref *a3d-ao-closed* s) 0))
                   h))))))
(defun a3d-ao-output (h p)
  (declare (type u64 h p))
  (let ((s (a3d-ao (wrap 32 h))))
    (cond ((= p 0) +a3d-param+)
          ((or (= s 8) (= (aref *a3d-ao-closed* s) 1)) +a3d-port+)
          ((>= (aref *a3d-ao-pending* s) *a3d-depth*) +a3d-not-ready+)
          (t (setf (aref *a3d-ao-pending* s) (+ (aref *a3d-ao-pending* s) 1)) 0))))
(defhle "libSceAudio3d" "sceAudio3dAudioOutOutput" :ret :i32 :args ((h :i32) (p :addr)) (a3d-ao-output h p))
;; (AudioOutOutputParam params[] {s32 handle, data #x8}, count)
(defhle "libSceAudio3d" "sceAudio3dAudioOutOutputs" :ret :i32 :args ((params :addr) (n :u32))
  (if (or (= params 0) (= (wrap 32 n) 0))
      +a3d-param+
      (let ((r 0))
        (dotimes (i (wrap 32 n))
          (when (= r 0) (setq r (a3d-ao-output (mem-read 32 (+ params (* 16 i)) :le) (mem-read 64 (+ params (* 16 i) 8) :le)))))
        r)))
(defhle "libSceAudio3d" "sceAudio3dAudioOutClose" :ret :i32 :args ((h :i32))
  (let ((s (a3d-ao (wrap 32 h))))
    (if (= s 8)
        +a3d-port+
        (progn (setf (aref *a3d-ao* s) 0)
               (setf (aref *aout-grain* (wrap 32 h)) 0)
               0))))

;; (grain rate reserved *id): the PS4's open, parameters of #x10 bytes: refused by a PS5 process's
;; open (its parameters #x20 or #x28 bytes), as [ANYPS5] has it
(defhle "libSceAudio3d" "sceAudio3dPortCreate" :ret :i32 :args ((grain :u32) (rate :u32) (reserved :i64) (out :addr))
  (cond ((/= reserved 0) +a3d-param+)
        ((= *a3d-init* 0) +a3d-not-ready+)
        (t +a3d-param+)))
