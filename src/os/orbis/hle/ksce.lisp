;;;; ksce.lisp - libkernel's other sce calls: asynchronous I/O, timer and file events, files, the process.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Asynchronous I/O (sceKernelAio*): a submission runs at once, each request read or written as
;;;; pread / pwrite, its result {value int64, state u32} SUBMITTED then COMPLETED (3) or ABORTED (4);
;;;; the submission gets an id (1..511, round) whose state a poll or wait reads (a read marks it
;;;; NOTIFIED, #x10000) and a delete frees (EBUSY while it runs, ESRCH unknown). A request:
;;;; {offset, nbyte, buf, *result, fd int32} (40 bytes). At most 128 requests a call.
;;;; Timer events (EVFILT_TIMER -7, HRTIMER -15), read and write events (-1, -2), file events (-4),
;;;; AMPR system events: kept in the queue (equeue.lisp) as a user event is, a timer's period not run
;;;; (nothing triggers them here: no timer thread, the files are ready).
;;;; Files: readv, writev, preadv, pwritev, getdirentries, fcntl (F_GETFL / F_SETFL / F_GETFD /
;;;; F_SETFD), futimes, fdatasync, sync as libkernel's POSIX forms with the kernel's errors.
;;;; The process: the compiled SDK version is the SCE_PROCPARAM's (at #x10); the ABI type 1 for the
;;;; game; the category 0 (an application); the CPU the thread's one of 7, the mask #x7F; the GPI 0;
;;;; the main SoC 0; the OpenPSID 16 zero bytes; a UUID v4 random; no Trinity mode; the sandbox's
;;;; word "gkbHtXc3Wq"; the CPU and SoC temperatures 45 C (the host's in [ANYPS5], here fixed; sensor 64
;;;; is -49), no power reading (EINVAL). As [KYTYPS5] src/libs/libKernel.cpp (Aio, the events) and
;;;; [ANYPS5] core/libs/prx/libkernel (SysExports.cpp, System/src/Process.cpp, ThermalSensors.cpp,
;;;; Sandbox.cpp, Error.cpp, Time/Time.cpp, Pthread/Posix/Once.cpp).

(in-package :os.orbis)

;;; ---- asynchronous I/O -------------------------------------------------------------------------------

(declaim (type (simple-array u32 (512)) *aio-state*) (type u32 *aio-next*))
(defparameter *aio-state* (make-array 512 :element-type 'u32 :initial-element 0))
(defparameter *aio-next* 1)

(defun aio-submit (req n id wr)
  "run the N requests at REQ (WR 1 writes) -> 0 or a kernel error; *ID their submission"
  (declare (type u64 req n id wr))
  (cond ((or (= req 0) (= id 0)) #x8002000E)
        ((or (= n 0) (> n 128)) #x80020016)
        (t (let ((sid *aio-next*) (err 0))
             (declare (type u64 err))
             (setq *aio-next* (+ 1 (mod *aio-next* 511)))
             (setf (aref *aio-state* sid) 2)
             (dotimes (i n)
               (let* ((r (+ req (* 40 i))) (res (mem-read 64 (+ r 24) :le)) (fd (mem-read 32 (+ r 32) :le)))
                 (if (= res 0)
                     (setq err #x8002000E)
                     (when (= err 0)
                       (mem-write 32 (+ res 8) 1 :le)
                       (let ((v (cond ((not (fd-ok fd)) (kerr -9))
                                      ((= wr 1) (file-write fd (mem-read 64 (+ r 16) :le) (mem-read 64 (+ r 8) :le) (mem-read 64 r :le)))
                                      (t (file-read fd (mem-read 64 (+ r 16) :le) (mem-read 64 (+ r 8) :le) (mem-read 64 r :le))))))
                         (mem-write 64 res v :le)
                         (mem-write 32 (+ res 8) (if (and (>= v #x80020000) (< v #x80030000)) 4 3) :le))))))
             (setf (aref *aio-state* sid) (if (= err 0) 3 4))
             (if (/= err 0) err (progn (mem-write 32 id sid :le) 0))))))
(defun aio-state (id notify)
  (declare (type u64 id notify))
  (let ((i (wrap 32 id)))
    (if (or (= i 0) (>= i 512) (= (aref *aio-state* i) 0))
        #x80020003
        (let ((s (aref *aio-state* i)))
          (when (and (= notify 1) (or (= s 3) (= s 4))) (setf (aref *aio-state* i) (logior s #x10000)))
          s))))
(defun aio-many (ids n out kind)
  "poll (0), wait (1) or delete (2) each of the N ids at IDS, the answers at OUT"
  (declare (type u64 ids n out kind))
  (cond ((or (= ids 0) (= out 0)) #x8002000E)
        ((or (= n 0) (> n 128)) #x80020016)
        (t (dotimes (i n)
             (let ((id (mem-read 32 (+ ids (* 4 i)) :le)))
               (mem-write 32 (+ out (* 4 i))
                          (if (= kind 2)
                              (let ((s (aio-state id 0)))
                                (cond ((= s #x80020003) s)
                                      ((or (= (logand s #xFFFF) 3) (= (logand s #xFFFF) 4)) (setf (aref *aio-state* (wrap 32 id)) 0) 0)
                                      (t #x80020010)))
                              (aio-state id 1))
                          :le)))
           0)))
(defhle "libkernel" "sceKernelAioSubmitReadCommands" :ret :i32 :args ((req :addr) (n :i32) (prio :i32) (id :addr)) (aio-submit req (wrap 32 n) id 0))
(defhle "libkernel" "sceKernelAioSubmitWriteCommands" :ret :i32 :args ((req :addr) (n :i32) (prio :i32) (id :addr)) (aio-submit req (wrap 32 n) id 1))
;; the Multiple forms give each request its own id (an array of N)
(defun aio-submit-each (req n ids wr)
  (declare (type u64 req n ids wr))
  (cond ((or (= req 0) (= ids 0)) #x8002000E)
        ((or (= n 0) (> n 128)) #x80020016)
        (t (let ((e 0)) (dotimes (i n) (when (= e 0) (setq e (aio-submit (+ req (* 40 i)) 1 (+ ids (* 4 i)) wr)))) e))))
(defhle "libkernel" "sceKernelAioSubmitReadCommandsMultiple" :ret :i32 :args ((req :addr) (n :i32) (prio :i32) (ids :addr)) (aio-submit-each req (wrap 32 n) ids 0))
(defhle "libkernel" "sceKernelAioSubmitWriteCommandsMultiple" :ret :i32 :args ((req :addr) (n :i32) (prio :i32) (ids :addr)) (aio-submit-each req (wrap 32 n) ids 1))
(defhle "libkernel" "sceKernelAioPollRequest" :ret :i32 :args ((id :i32) (out :addr))
  (if (= out 0) #x8002000E (progn (mem-write 32 out (aio-state id 1) :le) 0)))
(defhle "libkernel" "sceKernelAioPollRequests" :ret :i32 :args ((ids :addr) (n :i32) (out :addr)) (aio-many ids (wrap 32 n) out 0))
;; (id *state *usec) and (ids n *states mode *usec): every submission is done when it returns
(defhle "libkernel" "sceKernelAioWaitRequest" :ret :i32 :args ((id :i32) (out :addr) (usec :addr))
  (if (= out 0) #x8002000E (progn (mem-write 32 out (aio-state id 1) :le) 0)))
(defhle "libkernel" "sceKernelAioWaitRequests" :ret :i32 :args ((ids :addr) (n :i32) (out :addr) (mode :u32) (usec :addr))
  (if (and (/= (wrap 32 n) 1) (/= (wrap 32 mode) 1) (/= (wrap 32 mode) 2)) #x80020016 (aio-many ids (wrap 32 n) out 1)))
(defhle "libkernel" "sceKernelAioDeleteRequest" :ret :i32 :args ((id :i32) (out :addr))
  (if (= out 0)
      #x8002000E
      (let* ((top *stage-top*) (b (stage-alloc 4)))
        (mem-write 32 b id :le)
        (prog1 (aio-many b 1 out 2) (setq *stage-top* top)))))
(defhle "libkernel" "sceKernelAioDeleteRequests" :ret :i32 :args ((ids :addr) (n :i32) (out :addr)) (aio-many ids (wrap 32 n) out 2))
;; a request finishes before its cancel can come
(defhle "libkernel" "sceKernelAioCancelRequest" :ret :i32 :args ((id :i32) (out :addr))
  (if (= out 0) #x8002000E (progn (mem-write 32 out (aio-state id 0) :le) 0)))
(defhle "libkernel" "sceKernelAioCancelRequests" :ret :i32 :args ((ids :addr) (n :i32) (out :addr)) (aio-many ids (wrap 32 n) out 0))
;; (*param): the parameters' defaults are not kept
(defhle "libkernel" "sceKernelAioInitializeParam" :ret :void :args ((param :addr)) 0)
(defhle "libkernel" "sceKernelAioInitializeImpl" :ret :i32 :args ((param :addr) (size :i32)) 0)
(defhle "libkernel" "sceKernelAioSetParam" :ret :i32 :args ((param :addr) (scheduling-window-size :i32) (delayed-count-limit :i32) (enable-split :u32) (split-size :u32) (split-chunk-size :u32)) 0)

;;; ---- events --------------------------------------------------------------------------------------

(defmacro defevents (&rest specs)
  "(add-name delete-name filter): the add and delete calls of a filter's events, (eq ident ... udata)"
  `(progn
     ,@(mapcan (lambda (s)
                 (destructuring-bind (add del filter) s
                   (list `(defhle "libkernel" ,add (eq ident a2 a3) (equeue-add eq ident ,filter +ev-add+ a3))
                         `(defhle "libkernel" ,del (eq ident) (equeue-delete eq ident ,filter)))))
               specs)))
;; (eq ident usec/time udata); read and write (eq fd size udata); file (eq fd watch udata)
(defevents ("sceKernelAddTimerEvent" "sceKernelDeleteTimerEvent" #xFFF9)
           ("sceKernelAddHRTimerEvent" "sceKernelDeleteHRTimerEvent" #xFFF1)
           ("sceKernelAddReadEvent" "sceKernelDeleteReadEvent" #xFFFF)
           ("sceKernelAddWriteEvent" "sceKernelDeleteWriteEvent" #xFFFE)
           ("sceKernelAddFileEvent" "sceKernelDeleteFileEvent" #xFFFC)
           ("sceKernelAddAmprSystemEvent" "sceKernelDeleteAmprSystemEvent" #xFFEE))
(defhle "libkernel" "sceKernelDeleteAmprEvent" :ret :i32 :args ((eq :i64) (ident :i32)) (equeue-delete eq ident #xFFEF))

;;; ---- files ---------------------------------------------------------------------------------------

;; (fd buf n *base): the offset before the read to *BASE
(defun getdirentries (fd buf n basep)
  (declare (type u64 fd buf n basep))
  (if (not (fd-ok fd))
      (kerr -9)
      (let ((pos (aref *fd-pos* fd)))
        (when (/= basep 0) (mem-write 64 basep pos :le))
        (fd-getdents fd buf n))))
(defun iov-at (fd iov count off wr)
  "preadv / pwritev: each buffer of IOV at the offset after the last -> the bytes, or a kernel error"
  (declare (type u64 fd iov count off wr))
  (let ((total 0) (stop 0) (err 0))
    (declare (type u64 total stop err))
    (cond ((not (fd-ok fd)) (kerr -9))
          ((> count 1024) (kerr -22))
          (t (dotimes (i count)
               (when (= stop 0)
                 (let* ((b (mem-read 64 (+ iov (* 16 i)) :le)) (n (mem-read 64 (+ iov (* 16 i) 8) :le))
                        (r (if (= wr 1) (file-write fd b n (+ off total)) (file-read fd b n (+ off total)))))
                   (declare (type u64 r))
                   (cond ((>= r #x80000000) (setq stop 1 err r))
                         (t (setq total (+ total r)) (when (< r n) (setq stop 1)))))))
             (if (and (/= err 0) (= total 0)) err total)))))

(defhle "libkernel" "sceKernelReadv" :ret :i64 :args ((fd :i32) (iov :addr) (n :i32)) (iov-each fd iov n 0))
(defhle "libkernel" "sceKernelWritev" :ret :i64 :args ((fd :i32) (iov :addr) (n :i32)) (iov-each fd iov n 1))
(defhle "libkernel" "sceKernelPreadv" :ret :i64 :args ((fd :i32) (iov :addr) (n :i32) (off :i64)) (iov-at fd iov n off 0))
(defhle "libkernel" "sceKernelPwritev" :ret :i64 :args ((fd :i32) (iov :addr) (n :i32) (off :i64)) (iov-at fd iov n off 1))
(defhle "libkernel" "sceKernelGetdirentries" :ret :i32 :args ((fd :i32) (buf :addr) (n :i32) (base :addr)) (getdirentries fd buf n base))
(defhle "libkernel" "sceKernelFdatasync" :ret :i32 :args ((fd :i32)) (if (fd-ok fd) 0 (kerr -9)))
(defhle "libkernel" "sceKernelFutimes" :ret :i32 :args ((fd :i32) (times :addr)) (if (fd-ok fd) 0 (kerr -9)))
(defhle "libkernel" "sceKernelSync" :ret :void :args () 0)
;; fcntl(fd cmd arg): F_GETFD 1, F_SETFD 2, F_GETFL 3 (the mode the descriptor was opened with is
;; not kept: O_RDWR for a file, 0 for a socket), F_SETFL 4; another command EINVAL
(defhle "libkernel" "sceKernelFcntl" :ret :i32 :args ((fd :i32) (cmd :i32) (arg :u64)) :variadic 1
  (cond ((not (fd-ok fd)) (kerr -9))
        ((or (= cmd 1) (= cmd 2) (= cmd 4)) 0)
        ((= cmd 3) (if (= (aref *fd-kind* fd) +fd-sock+) 0 2))
        (t (kerr -22))))

;;; ---- the process ----------------------------------------------------------------------------------

(defun procparam-sdk ()
  (let ((p (aref *mod-procparam* 0))) (if (= p 0) 0 (mem-read 32 (+ p #x10) :le))))
(defhle "libkernel" "sceKernelGetCompiledSdkVersion" :ret :i32 :args ((out :addr))
  (if (= out 0) #x80020016 (progn (mem-write 32 out (procparam-sdk) :le) 0)))
(defhle "libkernel" "sceKernelGetProcessAbiType" :ret :i32 :args ((pid :i32))
  (cond ((or (= (wrap 32 pid) #xFFFFFFFF) (= (wrap 32 pid) 1)) 1) ((= (wrap 32 pid) 0) 0) (t #x80020003)))
;; (pid *category): an application
(defhle "libkernel" "sceKernelGetAppCategoryType" :ret :i32 :args ((pid :i32) (out :addr))
  (cond ((= out 0) #x80020016)
        ((logbitp 31 pid) (set-errno 3) #x80020003)
        ((not (or (= (wrap 32 pid) 0) (= (wrap 32 pid) 1))) #x80020003)
        (t (mem-write 32 out 0 :le) 0)))
(defhle "libkernel" "sceKernelGetCurrentCpu" :ret :i32 :args () (mod *cur-thread* 7))
(defhle "libkernel" "sceKernelGetAvailableCpumask" :ret :u64 :args () #x7F)
(defhle "libkernel" "sceKernelGetGPI" :ret :u64 :args () 0)
(defhle "libkernel" "sceKernelGetMainSocId" :ret :i32 :args () 0)
(defhle "libkernel" "sceKernelHasTrinityMode" :ret :i32 :args () 0)
(defhle "libkernel" "sceKernelGetOpenPsId" :ret :i32 :args ((out :addr))
  (if (= out 0) #x8002000E (progn (guest-zero (wrap 32 out) 16) 0)))
;; a random UUID, version 4 (RFC 4122 4.4)
(defhle "libkernel" "sceKernelCreateUuidV4" :ret :i32 :args ((out :addr))
  (if (= out 0)
      #x80020016
      (progn (mem-write 64 out (random-next) :le) (mem-write 64 (+ out 8) (random-next) :le)
             (mem-write 8 (+ out 6) (logior #x40 (logand (mem-read 8 (+ out 6)) 15)))
             (mem-write 8 (+ out 8) (logior #x80 (logand (mem-read 8 (+ out 8)) #x3F)))
             0)))
(defhle "libkernel" "sceKernelGetCpuTemperature" :ret :i32 :args ((out :addr))
  (if (= out 0) #x8002000E (progn (mem-write 32 out 45 :le) 0)))
(defhle "libkernel" "sceKernelGetSocSensorTemperature" :ret :i32 :args ((id :i32) (out :addr))
  (cond ((> (wrap 32 id) 64) #x80020016) ((= out 0) #x8002000E)
        (t (mem-write 32 out (if (= (wrap 32 id) 64) (wrap 32 -49) 45) :le) 0)))
(defhle "libkernel" "sceKernelGetSocPowerConsumption" :ret :i32 :args ((out :addr)) (if (= out 0) #x8002000E #x80020016))
(defhle "libkernel" "sceKernelGetFsSandboxRandomWord" :ret :addr :args ()
  (let ((w (+ +kdata-base+ #x10280))) (mem-write 8 (+ w (put-literal w "gkbHtXc3Wq")) 0) w))
;; (*workaround bit *enabled): the bits of the title's workaround words (none set here)
(defhle "libkernel" "sceKernelTitleWorkaroundIsEnabled" :ret :i32 :args ((w :addr) (bit :i32) (out :addr))
  (cond ((or (= w 0) (= out 0)) #x8002000E) ((> (wrap 32 bit) #x78) #x80020016) (t (mem-write 32 out 0 :le) 0)))
(defhle "libkernel" "sceKernelIsThreadSanitizerEnabled" :ret :i32 :args () 0)
(defhle "libkernel" "sceKernelGetSystemExVersion" :ret :i32 :args ((a :addr) (b :addr))
  (if (or (= a 0) (= b 0)) 22 (progn (mem-write 8 a 0) (mem-write 8 b 0) 0)))
(defhle "libkernel" "sceKernelError" :ret :i32 :args ((e :i32)) (if (= (wrap 32 e) 0) 0 (wrap 32 (+ e #x80020000))))
(defhle "libkernel" "sceKernelDebugOutText" :ret :i32 :args ((channel :i32) (text :addr))
  (when (/= text 0) (say 1 "kernel: " (text (wrap 32 text) (cstr-len (wrap 32 text) 1024))))
  0)
(defhle "libkernel" "LibcMonotonicNanos" :ret :u64 :args () (guest-nsec))
;; ResetOnce(*once): the once may run again
(defhle "libkernel" "ResetOnce" :ret :u64 :args ((o :u64)) (when (/= o 0) (mem-write 32 o 0 :le)) 0)
(defhle "libkernel" "sceKernelOpenEventFlag" :ret :i32 :args ((out :addr) (name :addr)) (if (= out 0) #x80020016 #x80020002))
(defhle "libkernel" "sceKernelCloseEventFlag" :ret :i32 :args ((ef :addr)) (if (= ef 0) #x80020016 0))
(defhle "libkernel" "sceKernelSetProcessProperty" :ret :i32 :args ((name :addr) (a :i64) (b :i64) (c :i64) (d :i64)) 0)
(defhle "libkernel" "sceKernelRtldSetApplicationHeapAPI" :ret :void :args ((api :addr)) 0)
(defhle "libkernel" "sceKernelRtldThreadAtexitIncrement" :ret :i32 :args ((dso :addr)) 0)
(defhle "libkernel" "sceKernelRtldThreadAtexitDecrement" :ret :i32 :args ((dso :addr)) 0)
(defhle "libkernel" "sceKernelSetThreadAtexitCount" :ret :void :args ((fn :addr)) 0)
(defhle "libkernel" "sceKernelSetThreadAtexitReport" :ret :void :args ((fn :addr)) 0)
(defhle "libkernel" "sceKernelSetThreadDtors" :ret :void :args ((fn :addr)) 0)
(defhle "libkernel" "sceKernelGetExecutableModuleHandle" :ret :i32 :args () 1)
(defhle "libkernel" "sceKernelGetCpuFrequency" :ret :i64 :args () 1600000000)
(defhle "libkernel" "sceKernelClockGetres" :ret :i32 :args ((clock :i32) (res :addr))
  (when (/= res 0) (mem-write 64 res 0 :le) (mem-write 64 (+ res 8) 1 :le))
  0)
;; (*timeval *timezone): UTC, no daylight saving
(defhle "libkernel" "sceKernelGettimezone" :ret :i32 :args ((tz :addr)) (when (/= tz 0) (mem-write 64 tz 0 :le)) 0)
