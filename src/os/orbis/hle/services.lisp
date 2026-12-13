;;;; services.lisp - the system services a game initializes: dialogs, system
;;;; modules, notifications, the disc map, the mouse, audio out, signals,
;;;; exception handlers.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; What a game asks of the system at start-up before it draws (its user:
;;;; user.lisp; its content: appcont.lisp; the input method: ime.lisp): every
;;;; system module "loaded" (the HLE is the module), no system dialogs, the system UI never over
;;;; the game (pads: pad.lisp). Audio out paces its caller as the device would (a port's
;;;; output call returns when its previous buffer has played) and plays
;;;; nothing yet. Names, NIDs, arguments, structures and error codes as
;;;; shadPS4's src/core/libraries (sysmodule,
;;;; disc_map, audio/audioout, ajm) declare them
;;;; [SHADPS4]; signals as FreeBSD's (sys/signal.h).

(in-package :os.orbis)

;;; ---- dialogs, system modules ----------------------------------------------------------

(defhle "libSceCommonDialog" "sceCommonDialogInitialize" :ret :i32 :args () 0)
(defhle "libSceCommonDialog" "sceCommonDialogIsUsed" :ret :bool :args () 0)
;; A system module the game ships (sysmodule's "game" modules, flag 4 in shadPS4's
;; sysmodule_table.h: /app0/sce_module/<name>.prx) is loaded and started as guest code (LLE),
;; once (load-start-module); the others are the HLE, "loaded" already. The names by id, as the table
;; shadPS4's sysmodule_table.h has them:
(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *sysmodule-game*
    '((#x38 "libSceFace") (#x39 "libSceSmart") (#x86 "libSceS3DConversion") (#x93 "libSceHand")
      (#xCB "libSceHeadTracker") (#xD8 "libSceFaceTracker") (#xD9 "libSceHandTracker")
      (#xE8 "libSceAudioLatencyEstimation") (#xF7 "libSceNpToolkit") (#xFE "libSceJobManager")
      (#x102 "libSceNpToolkit2") (#x115 "libSceNpCppWebApi") (#x135 "libSceFontGsm"))))
(defmacro define-sysmodule-game-load ()
  `(defun sysmodule-game-load (id)
     "load the game's module for sysmodule ID -> 0, an error, or #xFFFFFFFF when ID is not a game module"
     (declare (type u64 id))
     (case id
       ,@(mapcar (lambda (p)
                   `(,(first p)
                     (let* ((top *stage-top*) (buf (stage-alloc 256))
                            (n (put-literal buf ,(format nil "/app0/sce_module/~A.prx" (second p)))))
                       (mem-write 8 (+ buf n) 0)
                       (let ((r (load-start-module buf 0 0 0)))
                         (setq *stage-top* top)
                         r))))
                 *sysmodule-game*)
       (otherwise #xFFFFFFFF))))
(define-sysmodule-game-load)
;; 1 when module M is one of them (<name>.prx)
(defmacro define-sysmodule-game-p ()
  `(defun sysmodule-game-p (m)
     (declare (type u32 m))
     (b2i (or ,@(mapcar (lambda (p) `(guest-str= (aref *mod-name* m) (aref *mod-namelen* m) ,(format nil "~A.prx" (second p))))
                        *sysmodule-game*)))))
(define-sysmodule-game-p)

(defhle "libSceSysmodule" "sceSysmoduleLoadModule" :ret :i32 :args ((id :u16))
  (let ((r (sysmodule-game-load id))) (if (= r #xFFFFFFFF) 0 r)))
(defhle "libSceSysmodule" "sceSysmoduleLoadModuleInternal" :ret :i32 :args ((id :u32)) 0)
(defhle "libSceSysmodule" "sceSysmoduleLoadModuleInternalWithArg" :ret :i32 :args ((id :u32) (argc :i32) (argv :addr) (unk :u64) (ret :addr)) 0)
(defhle "libSceSysmodule" "sceSysmoduleUnloadModule" :ret :i32 :args ((id :u16)) 0)
(defhle "libSceSysmodule" "sceSysmoduleIsLoaded" :ret :i32 :args ((id :u16)) 0)
;; the Internal calls ([ANYPS5] core/libs/prx/libSceSysmodule/Export.cpp): an id of 0 (its top bit aside)
;; is SCE_SYSMODULE_ERROR_INVALID_VALUE; any other is a module loaded (the HLE's), unloaded with success
;; (it stays, as sceSysmoduleUnloadModule's do); WithArg's *RET 0
(defconstant +sysmodule-invalid+ #x805A1000)
(defhle "libSceSysmodule" "sceSysmoduleIsLoadedInternal" :ret :i32 :args ((id :u32))
  (if (= (logand id #x7FFFFFFF) 0) +sysmodule-invalid+ 0))
(defhle "libSceSysmodule" "sceSysmoduleUnloadModuleInternal" :ret :i32 :args ((id :u32))
  (if (= (logand id #x7FFFFFFF) 0) +sysmodule-invalid+ 0))
(defhle "libSceSysmodule" "sceSysmoduleUnloadModuleInternalWithArg" :ret :i32
  :args ((id :u32) (argc :i32) (argv :addr) (unk :u64) (ret :addr))
  (cond ((= (logand id #x7FFFFFFF) 0) +sysmodule-invalid+)
        (t (unless (= ret 0) (mem-write 32 ret 0 :le)) 0)))
;; the system's module FNAME from /system/.../lib/FNAME.sprx: the kit has no firmware, so none is found
;; (ENOENT, as AnyPS5 when every path fails)
(defhle "libSceSysmodule" "sceSysmoduleLoadModuleByNameInternal" :ret :i32
  :args ((fname :addr) (args :usize) (argp :addr) (flags :u32) (res :addr))
  (if (= fname 0)
      (kerr -22)
      (progn (say 1 "sysmodule: the system's module " (text (wrap 32 fname) (cstr-len (wrap 32 fname) 64))
                  " is not in the kit (no firmware): ENOENT")
             (kerr -2))))
;; sceKernelStopUnloadModule's checks with no options (posix.lisp)
(defhle "libSceSysmodule" "sceSysmoduleUnloadModuleByNameInternal" :ret :i32
  :args ((handle :i32) (args :usize) (argp :addr) (flags :u32) (res :addr))
  (cond ((or (/= flags 0) (= handle 0)) (kerr -22))
        ((> handle *mod-count*) (kerr -3))
        (t (unless (= res 0) (mem-write 32 res 0 :le)) 0)))
;; 1 when ADDRESS is in a system module's image: here only the game's own copies the sysmodule loads
;; (the HLE's modules have no code in the guest's memory)
(defhle "libSceSysmodule" "sceSysmoduleIsCalledFromSysModule" :ret :i32 :args ((address :addr))
  (let ((m (module-of-addr address))) (if (< m 0) 0 (sysmodule-game-p (wrap 32 m)))))

;;; ---- notifications --------------------------------------------------------------------------------

;; (device *request size blocking): a notification the system shows over the program, here said on
;; the log. The request's message is a C string at offset #x2D of the request (of #xC30 bytes) and the
;; result 0 *unverified*: neither reference declares the function; the layout is the homebrew SDKs'
;; OrbisNotificationRequest as remembered, and a PS5 test program writes its text at #x2D with a size
;; of #xC30
(defhle "libkernel" "sceKernelSendNotificationRequest" :ret :i32 :args ((device :i32) (req :addr) (size :usize) (blocking :i32))
  (when (and (/= req 0) (> size #x2D))
    (let ((msg (wrap 32 (+ req #x2D))))
      (say 0 "notification: " (text msg (cstr-len msg (wrap 32 (min 1023 (- size #x2E))))))))
  0)

;;; ---- the disc map (libSceDiscMap: Fios2 asks where a file's bytes lie) -----------------------------
;;; no bitmap: every request is read from the package, as shadPS4's src/core/libraries/disc_map

(defconstant +disc-map-error-no-bitmap-info+ #x81100004)
(defhle "libSceDiscMap" "sceDiscMapIsRequestOnHDD" :ret :i32 :args ((path :addr) (offset :i64) (nbytes :i64) (ret :addr)) +disc-map-error-no-bitmap-info+)
(defhle "libSceDiscMap" "sceDiscMapGetPackageSize" :ret :i32 :args ((flags :i64) (r1 :addr) (r2 :addr)) +disc-map-error-no-bitmap-info+)
(defhle "libSceDiscMap" "Func_7C980FFB0AA27E7A" :ret :u64 :args ((path :u64) (offset :u64) (nbytes :u64) (flags :u64) (r1 :u64) (r2 :u64))
  (when (/= flags 0) (mem-write 32 flags 0 :le))
  (when (/= r1 0) (mem-write 32 r1 0 :le))
  (when (/= r2 0) (mem-write 32 r2 0 :le))
  0)

;;; ---- signals --------------------------------------------------------------------------------------
;;; masks and POSIX actions are kept nowhere: an old set or action reads empty (sigset_t: 128 bits;
;;; struct sigaction: handler, flags, mask: 32 bytes). The exception handlers (sceKernelRaiseException's
;;; signals) are thread.lisp's

(defhle "libkernel" "_sigprocmask" :ret :i32 :args ((how :i32) (set :addr) (oset :addr)) (when (/= oset 0) (mem-write 128 oset 0 :le)) 0)
(defhle "libkernel" "sigprocmask" :ret :i32 :args ((how :i32) (set :addr) (oset :addr)) (when (/= oset 0) (mem-write 128 oset 0 :le)) 0)
(defhle "libkernel" "_sigaction" :ret :i32 :args ((sig :i32) (act :addr) (oact :addr))
  (when (/= oact 0) (mem-write 128 oact 0 :le) (mem-write 128 (+ oact 16) 0 :le))
  0)
(defhle "libkernel" "sigaction" :ret :i32 :args ((sig :i32) (act :addr) (oact :addr))
  (when (/= oact 0) (mem-write 128 oact 0 :le) (mem-write 128 (+ oact 16) 0 :le))
  0)
;; signal sets (sigset_t: four 32-bit words, signal N at bit N - 1), as shadPS4's
;; src/core/libraries/kernel/threads/exception.cpp
(defhle "libkernel" "sigemptyset" :ret :i32 :args ((set :addr)) (mem-write 128 set 0 :le) 0)
(defhle "libkernel" "sigfillset" :ret :i32 :args ((set :addr)) (mem-write 128 set (1- (ash 1 128)) :le) 0)
(defun sigset-bit (set sig on)
  (declare (type u64 set sig on))
  (if (or (< sig 1) (> sig 128))
      (progn (set-errno 22) #xFFFFFFFF)                ; EINVAL, -1
      (let* ((w (+ set (* 4 (floor (- sig 1) 32)))) (b (ash 1 (mod (- sig 1) 32))) (v (mem-read 32 w :le)))
        (mem-write 32 w (if (= on 1) (logior v b) (logand v (lognot b))) :le)
        0)))
(defhle "libkernel" "sigaddset" :ret :i32 :args ((set :addr) (sig :i32)) (sigset-bit set sig 1))
(defhle "libkernel" "sigdelset" :ret :i32 :args ((set :addr) (sig :i32)) (sigset-bit set sig 0))
;; the page size: 16 KiB (shadPS4's kernel.cpp posix_getpagesize)
(defhle "libkernel" "getpagesize" :ret :i32 :args () #x4000)
(defhle "libkernel" "_sceKernelRtldSetApplicationHeapAPI" :ret :void :args ((api :addr)) 0)
(defhle "libkernel" "sceLibcHeapGetTraceInfo" :ret :void :args ((info :addr)) 0)

;;; ---- the mouse and the motion controller ------------------------------------------------------------

;; the mouse (libSceMouse, KytyPS5's): one, never moved; a read gives no samples
(defhle "libSceMouse" "sceMouseInit" :ret :i32 :args () 0)
(defhle "libSceMouse" "sceMouseOpen" :ret :i32 :args ((user :i32) (type :i32) (index :i32) (param :addr))
  (if (or (/= (wrap 32 type) 0) (> (wrap 32 index) 1)) #x80DF0001 1))
(defhle "libSceMouse" "sceMouseClose" :ret :i32 :args ((handle :i32)) (if (= (wrap 32 handle) 0) #x80DF0003 0))
(defhle "libSceMouse" "sceMouseRead" :ret :i32 :args ((handle :i32) (data :addr) (num :i32))
  (cond ((or (= (wrap 32 handle) 0) (>= (wrap 32 handle) #x80000000)) #x80DF0003)
        ((or (= data 0) (= (wrap 32 num) 0) (>= (wrap 32 num) #x80000000)) #x80DF0001)
        (t 0)))

;; the motion controller (libSceMove): none attached
(defhle "libSceMove" "sceMoveInit" :ret :i32 :args () 0)
(defhle "libSceMove" "sceMoveTerm" :ret :i32 :args () 0)

;;; ---- audio out (libSceAudioOut) ---------------------------------------------------------------------
;;; Ports by handle (1..8): their grain (samples per output call), rate, type and format (the low
;;; byte of the open's param: 0..2 s16 mono, stereo, 8 channels, 3..5 the same in float, 6 and 7 s16
;;; and float 8 channels in the standard order, as [KYTYPS5] src/libs/audio.cpp AudioOutOpen reads
;;; it). An output call sleeps for its buffer's time (grain / rate), which is what paces a game's
;;; mixer thread; the samples are not played yet (TODO: to the host's audio sink, hosts.lisp's
;;; host-audio-block). The port state and pad speaker calls are audio.lisp's. Error codes as
;;; [KYTYPS5] src/libs/errno.h (INVALID_PORT #x80260003; #x80260004 is INVALID_POINTER)

(declaim (type (simple-array u32 (9)) *aout-grain* *aout-rate* *aout-type* *aout-format*))
(defparameter *aout-grain* (make-array 9 :element-type 'u32 :initial-element 0))
(defparameter *aout-rate* (make-array 9 :element-type 'u32 :initial-element 0))
(defparameter *aout-type* (make-array 9 :element-type 'u32 :initial-element 0))
(defparameter *aout-format* (make-array 9 :element-type 'u32 :initial-element 0))
(declaim (type (simple-array u64 (9)) *aout-last*))
(defparameter *aout-last* (make-array 9 :element-type 'u64 :initial-element 0))   ; the last output's time
(defconstant +aout-error-port-full+ #x80260005)
(defconstant +aout-error-invalid-port+ #x80260003)

(defhle "libSceAudioOut" "sceAudioOutInit" :ret :i32 :args () 0)
(defhle "libSceAudioOut" "sceAudioOutOpen" :ret :i32 :args ((user :i32) (type :i32) (index :i32) (len :u32) (freq :u32) (param :u32))
  (let ((h 0))
    (dotimes (k 8) (when (and (= h 0) (= (aref *aout-grain* (+ k 1)) 0)) (setq h (+ k 1))))
    (if (= h 0)
        +aout-error-port-full+
        (progn (setf (aref *aout-last* h) 0 (aref *aout-grain* h) (max 1 (wrap 32 len)) (aref *aout-rate* h) (max 1 (wrap 32 freq))
                     (aref *aout-type* h) (wrap 32 type) (aref *aout-format* h) (logand param #xFF))
               h))))
(defhle "libSceAudioOut" "sceAudioOutClose" :ret :i32 :args ((h :i32))
  (if (and (>= h 1) (<= h 8)) (progn (setf (aref *aout-grain* h) 0) 0) +aout-error-invalid-port+))
(defhle "libSceAudioOut" "sceAudioOutSetVolume" :ret :i32 :args ((h :i32) (flag :u32) (vol :addr)) 0)
(defhle "libSceAudioOut" "sceAudioOutOutput" :ret :i32 :args ((h :i32) (ptr :addr))
  (if (and (>= h 1) (<= h 8) (/= (aref *aout-grain* h) 0))
      (if (= ptr 0)
          0
          (progn (setf (aref *aout-last* h) (floor *cpu-insns* 1600))
                 (thread-sleep (floor (* 1000000 (aref *aout-grain* h)) (aref *aout-rate* h)))))
      +aout-error-invalid-port+))

;;; ---- the audio codec manager (libSceAjm): a context, no codec yet -----------------------------------

(defhle "libSceAjm" "sceAjmInitialize" :ret :i32 :args ((reserved :i64) (ctx :addr)) (mem-write 32 ctx 1 :le) 0)
(defhle "libSceAjm" "sceAjmModuleRegister" :ret :i32 :args ((ctx :u32) (codec :u32) (reserved :i64)) 0)
(defhle "libSceAjm" "sceAjmModuleUnregister" :ret :i32 :args ((ctx :u32) (codec :u32)) 0)
(defhle "libSceAjm" "sceAjmFinalize" :ret :i32 :args ((ctx :u32)) 0)

;;; ---- the PS5's system state ---------------------------------------------------------------------
;;; Not a PS5 Pro ("Trinity"): the operation mode 2, submode 0; the GPO lights set nothing; a UUID
;;; from a counter (a run is the same each time). As [KYTYPS5] src/libs/libKernel.cpp answers them.
(declaim (type u64 *uuid-seq*))
(defparameter *uuid-seq* 0)
(defhle "libkernel" "sceKernelIsTrinityMode" :ret :i32 :args () 0)
(defhle "libkernel" "sceKernelGetOperationMode" :ret :void :args ((mode :addr) (submode :addr))
  (when (/= mode 0) (mem-write 32 mode 2 :le))
  (when (/= submode 0) (mem-write 32 submode 0 :le))
  0)
(defhle "libkernel" "sceKernelSetGPO" :ret :void :args ((bits :u32)) 0)
(defhle "libkernel" "sceKernelUuidCreate" :ret :i32 :args ((uuid :addr))
  (if (= uuid 0)
      #x80020016
      (progn (setq *uuid-seq* (wrap 64 (+ *uuid-seq* 1)))
             (mem-write 64 uuid #x4B49543A55554944 :le)       ; "DIUU:TIK", then the counter
             (mem-write 64 (+ uuid 8) *uuid-seq* :le)
             0)))

;;; ---- no known behaviour -----------------------------------------------------------------------------
;;; Neither reference describes these libSceCommonDialog functions (AnyPS5 says only NotImplemented; "#" names: NIDs whose names are
;;; not known): each logs its name at its first call and returns 0.

(defhle-todo "libSceCommonDialog"
  "_ZN3sce16CommonDialogUtil12getSelfAppIdEv" :ret :i32 :args ()
  "_ZN3sce16CommonDialogUtil6Client11closeModuleEv" :ret :i32 :args ((self :addr))
  "_ZN3sce16CommonDialogUtil6Client11updateStateEv" :ret :i32 :args ((self :addr))
  "_ZN3sce16CommonDialogUtil6Client15launchCmnDialogEv" :ret :i32 :args ((self :addr))
  "_ZN3sce16CommonDialogUtil6ClientD0Ev" :ret :void :args ((self :addr))
  "_ZN3sce16CommonDialogUtil6ClientD1Ev" :ret :void :args ((self :addr))
  "_ZN3sce16CommonDialogUtil6ClientD2Ev" :ret :void :args ((self :addr))
  "_ZNK3sce16CommonDialogUtil6Client10isCloseReqEv" :ret :i32 :args ((self :addr))
  "_ZNK3sce16CommonDialogUtil6Client13getFinishDataEPvm" :ret :i32 :args ((self :addr) (data :addr) (size :u64))
  "_ZNK3sce16CommonDialogUtil6Client14getClientStateEv" :ret :i32 :args ((self :addr))
  "_ZNK3sce16CommonDialogUtil6Client19isInitializedStatusEv" :ret :i32 :args ((self :addr))
  "_ZNK3sce16CommonDialogUtil6Client8getAppIdEv" :ret :i32 :args ((self :addr))
  "_ZNK3sce16CommonDialogUtil6Client8isFinishEv" :ret :i32 :args ((self :addr))
  "_ZNK3sce16CommonDialogUtil6Client9getResultEv" :ret :i32 :args ((self :addr))
  "#8q7icGBWIrA"
  "#D-V35OhFeIM" :ret :i32 :args ()
  "#QXFsLON5QWw"
  "#SDpCfY9uB0g" :ret :i32 :args ((self :addr))
  "#Zaa6fhiKQDE" :ret :i32 :args ((self :addr))
  "#aUS4PgJye98" :ret :i32 :args ((self :addr))
  "#afLdI6i0lQw" :ret :i32 :args ((param :addr))
  "#mVRnPerBcK0" :ret :i32 :args ((self :addr))
  "#p9TTq4bLdFU" :ret :i32 :args ()
  "#q3-8WWCG2N0" "#txNJzxX6yrA"
  "#yxjgDvqUbGQ" :ret :i32 :args ((self :addr)))
