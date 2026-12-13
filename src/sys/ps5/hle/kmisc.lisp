;;;; kmisc.lisp - libkernel's other POSIX calls by the PS5's second names: files, memory, time, CPUs, bytes.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; As the console's libkernel within what the HLE has: dup and dup2 share the host's file (each
;;;; descriptor its own offset); flags and times of a file are not kept; the file systems are one
;;;; (statfs: 16 KiB blocks); a lock (flock) is always had, no other process holds one; memory is
;;;; always resident (mincore) and locked as asked; the clocks' resolution is 1 ns, setting one is
;;;; EPERM; the CPUs are one set (id 1) of 7; a thread's real-time priority reads normal (3, 0);
;;;; dlopen finds no module (dlerror says so), dlsym looks in a loaded one (kernel.lisp's). There
;;;; are no terminals (ENOTTY), pipes, FIFOs, shared-memory objects, mounts or kqueues: those calls
;;;; fail (EMFILE, EOPNOTSUPP, EPERM, ENOSYS). _umtx_op waits on and wakes an address (WAIT,
;;;; WAIT_UINT and their private forms, WAKE, WAKE_PRIVATE). As [ANYPS5] core/libs/prx/libkernel
;;;; (File/src/Stdio.cpp, DirectMemory/PosixMemory.cpp, Time/Time.cpp, Pthread/Posix/Thread.cpp,
;;;; Module/src/DynamicLoader.cpp: the checks and errors).

(in-package :os.orbis)

(defconstant +wait-umtx+ 24)

;;; ---- descriptors ----------------------------------------------------------------------------------

(defun fd-copy (from to)
  (declare (type u64 from to))
  (setf (aref *fd-host* to) (aref *fd-host* from) (aref *fd-pos* to) (aref *fd-pos* from)
        (aref *fd-size* to) (aref *fd-size* from) (aref *fd-kind* to) (aref *fd-kind* from))
  (when (= (aref *fd-kind* from) +fd-dirent+)
    (guest-move (wrap 32 (+ +fd-paths+ (* to +fd-path-max+))) (wrap 32 (+ +fd-paths+ (* from +fd-path-max+))) +fd-path-max+))
  to)
(defposix ("dup") (fd)
  (let ((n (fd-free))) (cond ((not (fd-ok fd)) (kerr -9)) ((< n 0) (kerr -24)) (t (fd-copy fd n)))))
(defposix ("dup2") (fd to)
  (cond ((or (not (fd-ok fd)) (>= to +max-fds+)) (kerr -9))
        ((= fd to) to)
        (t (when (fd-ok to) (fd-close to)) (fd-copy fd to))))
(defposix ("creat") (path mode) (let ((fd (file-open path #x601))) (if (< fd 0) (kerr fd) fd)))
(defposix ("fdatasync") (fd) (if (fd-ok fd) 0 (kerr -9)))
;; flock(fd op): LOCK_SH 1, LOCK_EX 2, LOCK_NB 4, LOCK_UN 8
(defposix ("flock") (fd op)
  (cond ((not (fd-ok fd)) (kerr -9))
        ((= (aref *fd-kind* fd) +fd-sock+) (kerr -45))
        ((= (logand op 11) 0) (kerr -22))
        (t 0)))
(defposix ("truncate") (path len) (path-truncate path len))
(defposix ("chflags") (path flags) (path-there path))
(defposix ("lutimes") (path times) (path-there path))
(defposix ("fchflags") (fd flags)
  (cond ((not (fd-ok fd)) (kerr -9)) ((= (aref *fd-kind* fd) +fd-sock+) (kerr -22)) (t 0)))
(defposix ("getdirentries") (fd buf n basep) (getdirentries fd buf n basep))
(defposix ("_getdirentries") (fd buf n basep) (getdirentries fd buf n basep))
;; struct statfs (FreeBSD's, version #x20140518): the version, type, flags, block and I/O sizes,
;; the blocks; the rest 0
(defposix ("_fstatfs") (fd st)
  (cond ((not (fd-ok fd)) (kerr -9))
        ((= (aref *fd-kind* fd) +fd-sock+) (kerr -45))
        ((= st 0) (kerr -14))
        (t (guest-zero (wrap 32 st) #x1D8)
           (mem-write 32 st #x20140518 :le) (mem-write 64 (+ st 16) #x4000 :le) (mem-write 64 (+ st 24) #x10000 :le)
           (mem-write 64 (+ st 32) #x100000 :le) (mem-write 64 (+ st 40) #x80000 :le) (mem-write 64 (+ st 48) #x80000 :le)
           0)))

(defposix ("preadv") (fd iov count off) (iov-at fd iov count off 0))
(defposix ("pwritev") (fd iov count off) (iov-at fd iov count off 1))

;; no pipes, FIFOs, socket pairs, shared-memory objects, mounts or kqueues here
(defposix ("pipe") (fds) (if (= fds 0) (kerr -14) (kerr -24)))
(defposix ("pipe2") (fds flags) (cond ((= fds 0) (kerr -14)) ((/= (logand flags (lognot #x100004)) 0) (kerr -22)) (t (kerr -24))))
(defposix ("socketpair") (domain type proto fds) (if (= fds 0) (kerr -14) (kerr -45)))
(defposix ("mkfifo") (path mode) (if (= (path-there path) 0) (kerr -17) (kerr -45)))
(defposix ("shm_open") (path flags mode) (kerr -45))
(defposix ("shm_unlink") (path) (kerr -2))
(defposix ("physhm_open") (path flags mode) (kerr -45))
(defposix ("physhm_unlink") (path) (kerr -2))
(defposix ("nmount") (iov n flags) (if (or (/= (logand n 1) 0) (< n 4) (> n 1024)) (kerr -22) (kerr -1)))
(defposix ("kqueue") () (kerr -78))
(defposix ("kevent") (kq changes nch events nev ts) (kerr -9))
(defposix ("sendfile") (fd s off n hdtr sbytes) (if (= (sock-of s) +net-sockets+) (sock-bad s) (kerr -45)))
(defposix ("sockatmark") (s) (if (= (sock-of s) +net-sockets+) (sock-bad s) 0))
;; pselect(nfds rd wr ex *timespec *sigmask): select's answer, the mask not used (no signals)
(defposix ("pselect") (nfds rd wr ex ts mask)
  (let* ((n (min (wrap 32 nfds) 1024)) (ready (select-scan n rd wr ex 0)))
    (declare (type u64 n ready))
    (cond ((logbitp 31 nfds) (kerr -22))
          ((= ready #xFFFFFFFF) (kerr -9))
          ((or (> ready 0) (and (/= ts 0) (= (timespec-usec ts) 0))) (select-scan n rd wr ex 1))
          (t (let ((r (thread-sleep (if (= ts 0) 1000 (min 1000 (timespec-usec ts))))))
               (if (= (thread-phase) 1) r (select-scan n rd wr ex 1)))))))

;; terminals: none; cfsetspeed sets a termios' speeds (c_ispeed at 36, c_ospeed at 40)
(defun tty-check (fd) (declare (type u64 fd)) (if (or (fd-ok fd) (< fd 3)) (kerr -25) (kerr -9)))
(defposix ("tcgetattr") (fd t1) (tty-check fd))
(defposix ("tcsetattr") (fd act t1) (tty-check fd))
(defposix ("tcdrain") (fd) (tty-check fd))
(defposix ("tcflow") (fd act) (tty-check fd))
(defposix ("tcflush") (fd q) (tty-check fd))
(defposix ("tcsendbreak") (fd d) (tty-check fd))
(defposix ("tcgetpgrp") (fd) (tty-check fd))
(defposix ("tcsetpgrp") (fd g) (tty-check fd))
(defposix ("tcgetsid") (fd) (tty-check fd))
(defposix ("cfsetspeed") (t1 speed)
  (if (= t1 0) (kerr -14) (progn (mem-write 32 (+ t1 36) speed :le) (mem-write 32 (+ t1 40) speed :le) 0)))

;;; ---- memory -------------------------------------------------------------------------------------

(defposix ("mincore") (addr len vec)
  (if (= vec 0)
      (kerr -14)
      (let ((pages (floor (+ (- (+ addr len) (logand addr (lognot #x3FFF))) #x3FFF) #x4000)))
        (dotimes (i (min pages #x100000)) (mem-write 8 (+ vec i) 1))
        0)))
(defposix ("mlock") (addr len) 0)
(defposix ("munlock") (addr len) 0)
(defposix ("mlockall") (how) (if (or (= how 0) (/= (logand how (lognot 3)) 0)) (kerr -22) 0))
(defposix ("munlockall") () 0)
(defhle "libkernel" "sceKernelMunlock" :ret :u64 :args ((addr :u64) (len :u64)) 0)
(defhle "libkernel" "sceKernelMunlockall" :ret :u64 :args () 0)
;; posix_madvise -> the errno itself: an advice of 0..8
(defhle "libkernel" "posix_madvise" :ret :u64 :args ((addr :u64) (len :u64) (advice :u64)) (if (> (wrap 32 advice) 8) 22 0))

;;; ---- time, CPUs, scheduling ---------------------------------------------------------------------

(defposix ("clock_getres") (clock res)
  (when (/= res 0) (mem-write 64 res 0 :le) (mem-write 64 (+ res 8) 1 :le))
  0)
(defposix ("clock_settime") (clock ts) (if (= ts 0) (kerr -22) (kerr -1)))
;; cpuset(*setid): a new set is the one there is
(defposix ("cpuset") (out) (if (= out 0) (kerr -14) (progn (mem-write 32 out 1 :le) 0)))
(defposix ("cpuset_getid") (level which id out)
  (if (= out 0) (kerr -14) (progn (mem-write 32 out 1 :le) 0)))
(defposix ("cpuset_setid") (which id set) (if (= (wrap 32 set) 1) 0 (kerr -22)))
;; (level which id size *mask): the mask is kept as each thread's (thread.lisp keeps none)
(defposix ("cpuset_setaffinity") (level which id size mask)
  (cond ((= mask 0) (kerr -14)) ((> size 32) (kerr -34)) (t 0)))
;; rtprio_thread(function id *rtprio): RTP_LOOKUP 0 reads {type, prio} (u16 each), RTP_SET 1 sets
(defposix ("rtprio_thread") (fn id rtp)
  (cond ((= rtp 0) (kerr -14))
        ((= fn 0) (mem-write 16 rtp 3 :le) (mem-write 16 (+ rtp 2) 0 :le) 0)
        ((= fn 1) 0)
        (t (kerr -22))))
(defposix ("sched_getparam") (pid param)
  (cond ((not (self-pid-p pid)) (kerr -3)) ((= param 0) (kerr -14)) (t (mem-write 32 param 700 :le) 0)))
(defposix ("sched_setparam") (pid param)
  (cond ((not (self-pid-p pid)) (kerr -3)) ((= param 0) (kerr -14)) (t 0)))
(defposix ("sched_getscheduler") (pid) (if (self-pid-p pid) 2 (kerr -3)))

;;; ---- the dynamic loader ---------------------------------------------------------------------------

(defparameter *dl-error* 0)
(declaim (type u64 *dl-error*))
(defun dl-message ()
  "the text dlerror gives (in the kernel's data, made once)"
  (let ((m (+ +kdata-base+ #x10200)))
    (mem-write 8 (+ m (put-literal m "dlopen: the module is not loaded (the HLE loads none at run time)")) 0)
    m))
;; dlopen(path mode): NULL the program (handle 1: dlsym's 0); a path finds nothing
(defhle "libkernel" "dlopen" :ret :u64 :args ((path :u64) (mode :u64))
  (cond ((or (/= (logand mode (lognot #x3103)) 0) (= (logand mode 3) 0) (= (logand mode 3) 3)) (setq *dl-error* 1) 0)
        ((= path 0) 1)
        (t (setq *dl-error* 1) 0)))
(defhle "libkernel" "dlsym" :ret :u64 :args ((handle :u64) (sym :u64))
  (let ((r (if (= sym 0) 0 (dlsym-addr (if (= handle 1) 0 handle) sym)))) (when (= r 0) (setq *dl-error* 1)) r))
(defhle "libkernel" "dlclose" :ret :u64 :args ((handle :u64)) 0)
(defhle "libkernel" "dlerror" :ret :u64 :args () (if (= *dl-error* 0) 0 (progn (setq *dl-error* 0) (dl-message))))

;;; ---- bytes and addresses ------------------------------------------------------------------------

(defun bswap32 (v) (declare (type u64 v))
  (logior (ash (logand v #xFF) 24) (ash (logand v #xFF00) 8) (logand (ash v -8) #xFF00) (logand (ash v -24) #xFF)))
(defhle "libkernel" "htonl" :ret :u64 :args ((v :u64)) (bswap32 (wrap 32 v)))
(defhle "libkernel" "ntohl" :ret :u64 :args ((v :u64)) (bswap32 (wrap 32 v)))
(defhle "libkernel" "htons" :ret :u64 :args ((v :u64)) (logior (ash (logand v #xFF) 8) (logand (ash v -8) #xFF)))
(defhle "libkernel" "ntohs" :ret :u64 :args ((v :u64)) (logior (ash (logand v #xFF) 8) (logand (ash v -8) #xFF)))
;; inet_ntop(af src dst size) -> DST, or NULL and errno (EAFNOSUPPORT, ENOSPC)
(defun inet-ntop (af src dst size)
  (declare (type u64 af src dst size))
  (let ((a (wrap 32 af)))
    (if (and (/= a 2) (/= a 28))
        (progn (set-errno 47) 0)
        (let* ((top *stage-top*) (buf (stage-alloc 64)) (n (if (= a 2) (ntop-v4 buf src) (ntop-v6 buf src))))
          (declare (type u64 n))
          (mem-write 8 (+ buf n) 0)
          (let ((r (if (> (+ n 1) (wrap 32 size))
                       (progn (set-errno 28) 0)
                       (progn (guest-move (wrap 32 dst) (wrap 32 buf) (+ n 1)) dst))))
            (setq *stage-top* top)
            r)))))
(defhle "libkernel" "inet_ntop" :ret :u64 :args ((af :u64) (src :u64) (dst :u64) (size :u64)) (inet-ntop af src dst size))
(defhle "libkernel" "__inet_ntop" :ret :u64 :args ((af :u64) (src :u64) (dst :u64) (size :u64)) (inet-ntop af src dst size))

;;; ---- _umtx_op ---------------------------------------------------------------------------------------

;; (obj op val uaddr1 uaddr2): WAIT 2 (u64), WAKE 3, WAIT_UINT 11, WAIT_UINT_PRIVATE 15, WAKE_PRIVATE 16;
;; a wait whose word is not VAL returns at once; a timeout (uaddr2, a timespec) is not kept
(defposix ("_umtx_op") (obj op val u1 u2)
  (let ((o (wrap 32 op)))
    (cond ((= obj 0) (kerr -14))
          ((or (= o 2) (= o 11) (= o 15))
           (cond ((= (thread-phase) 1) (set-thread-phase 0) 0)
                 ((/= (if (= o 2) (mem-read 64 obj :le) (mem-read 32 obj :le)) (if (= o 2) val (wrap 32 val))) 0)
                 (t (set-thread-phase 1) (when (= (thread-block +wait-umtx+ obj 0) 0) (set-thread-phase 0)) 0)))
          ((or (= o 3) (= o 16))
           (let ((n 0))
             (declare (type u64 n))
             (loop while (and (< n (wrap 32 val)) (= (thread-wake-one +wait-umtx+ obj) 1)) do (setq n (+ n 1)))
             0))
          (t (kerr -22)))))

;;; ---- the event queues' and loader's inner calls -----------------------------------------------------

;; (eq *event): a struct kevent (ident 0, filter 8, flags 10, fflags 12, data 16, udata 24) added
(defhle "libkernel" "EqueueAddEvent" :ret :u64 :args ((eq :u64) (ev :u64))
  (if (= ev 0)
      (+ #x80020000 22)
      (equeue-add eq (mem-read 64 ev :le) (sext 16 (mem-read 16 (+ ev 8) :le)) (mem-read 16 (+ ev 10) :le)
                  (mem-read 64 (+ ev 24) :le))))
(defhle "libkernel" "EqueueDeleteEvent" :ret :u64 :args ((eq :u64) (ident :u64) (filter :u64)) (equeue-delete eq ident (sext 16 (wrap 16 filter))))
(defhle "libkernel" "EqueueTriggerEvent" :ret :u64 :args ((eq :u64) (ident :u64) (filter :u64) (data :u64))
  (if (>= (eq-index eq) +eq-max+) (+ #x80020000 9) (progn (equeue-trigger ident (sext 16 (wrap 16 filter)) data) 0)))
;; no direct memory is mapped twice here
(defhle "libkernel" "DirectMemoryAliased" :ret :u64 :args ((addr :u64) (bytes :u64)) 0)

;; no known behaviour (AnyPS5 does not implement it, KytyPS5 lacks it): rfork_thread
(defhle-todo "libkernel" "#tu76u73q9dI")
