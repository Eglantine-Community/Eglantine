;;;; thread.lisp - threads: a deterministic scheduler of guest threads on the one CPU, and their synchronisation.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The guest's threads run one at a time on *CPU*; a thread's registers are
;;;; kept here while another runs. A thread runs until it blocks in a call (a
;;;; semaphore, a mutex, an event flag, a condition, a join, a delay, a
;;;; vblank), exits, or its time slice ends (hle-tick, the run loop's hook,
;;;; every million instructions); the next runnable thread in index order
;;;; then runs. All of it follows from the instructions run, so a run is the
;;;; same each time. The guest's clock is the instruction count (params.lisp:
;;;; 444 an microsecond); when every thread waits, it jumps to the first
;;;; wake-up, the display's vblanks done on the way. This is the Orbis HLE's
;;;; scheduler (src/os/orbis/hle/thread.lisp) on the A32 state. The
;;;; console's kernel runs the ready threads of the best priority on its
;;;; three cores; here the next thread is the ready one of the best priority
;;;; (round robin among equals), and a ready thread that did not run for 8
;;;; slices runs next, for the cores this single CPU does not have
;;;; (thread-pick). ScarletNX's runtime also runs one guest thread at a time
;;;; [SCARLETNX src/vita/runtime/run.c].
;;;;
;;;; Blocking. A call that must wait marks its thread blocked on (KIND
;;;; OBJECT), optionally until a time, and switches threads leaving the
;;;; thread's pc at the call's thunk (thread-block): woken (thread-wake on
;;;; the same KIND and OBJECT, or its time come), it makes the call again with
;;;; the same arguments, which then finds what it waited for or blocks again.
;;;; A call that must remember where it was (a condition wait that has given
;;;; up its mutex) keeps a phase in its thread. Inside a guest call (cpu.lisp)
;;;; nothing switches: a block then fails and the call goes on as if woken.
;;;;
;;;; The objects (mem.lisp's table): a thread's object holds its index; a
;;;; semaphore its count, maximum and attributes; a mutex its owner (thread
;;;; index + 1), count and attributes; a lightweight mutex the same, its UID
;;;; kept in the first word of the guest's SceKernelLwMutexWork; an event flag
;;;; its pattern and attributes; a condition its mutex's UID (a lightweight
;;;; condition its lightweight mutex's work area). Calls, their arguments,
;;;; their errors and their meaning as vita-headers declares them
;;;; [VITAHEADERS psp2/kernel/threadmgr.h] and ScarletNX's kernel.c answers
;;;; them; a timeout is a guest SceUInt32 of microseconds, 0 a pointer of none.

(in-package :sys.vita)

(defconstant +max-threads+ 64)
(defconstant +tls-base+ (+ +kdata-base+ #x40000))   ; thread I's TLS area, 4 KiB (thread 0's: +main-tls+)
(defconstant +tls-size+ #x1000)
(defconstant +slice+ 1000000)

;; thread states
(defconstant +thr-free+ 0)
(defconstant +thr-dormant+ 1)
(defconstant +thr-run+ 2)
(defconstant +thr-blocked+ 3)
(defconstant +thr-exited+ 4)

;; what a blocked thread waits for
(defconstant +w-sema+ 1)
(defconstant +w-mutex+ 2)
(defconstant +w-lwmutex+ 3)
(defconstant +w-evf+ 4)
(defconstant +w-cond+ 5)
(defconstant +w-lwcond+ 6)
(defconstant +w-join+ 7)
(defconstant +w-sleep+ 8)
(defconstant +w-vblank+ 9)

(defmacro define-thread-table (type &rest names)
  `(progn
     (declaim (type (simple-array ,type (64)) ,@names))
     ,@(mapcar (lambda (n) `(defparameter ,n (make-array 64 :element-type ',type :initial-element 0))) names)))
(define-thread-table u32 *thr-state* *thr-uid* *thr-wait-kind* *thr-wait-obj* *thr-timed-out* *thr-phase*
  *thr-pc* *thr-cpsr* *thr-tls* *thr-tp* *thr-entry* *thr-stack* *thr-stack-size* *thr-prio* *thr-status*
  *thr-signaled* *thr-attr* *thr-saved* *thr-result* *thr-name*)
(define-thread-table u64 *thr-wake-at* *thr-seq*)
(declaim (type (simple-array u32 (1024)) *thr-r*) (type u32 *cur-thread* *thr-count*) (type u64 *wait-seq* *slice-end*))
(defparameter *thr-r* (make-array 1024 :element-type 'u32 :initial-element 0))
(defparameter *cur-thread* 0)
(defparameter *thr-count* 1)          ; rows ever used (the main thread is 0)
(defparameter *wait-seq* 0)
(defparameter *slice-end* +slice+)

(defun thread-of-uid (uid)
  "the thread of UID, or 64"
  (declare (type u32 uid))
  (let ((o (obj-of uid +obj-thread+)))
    (if (= o +max-objects+) +max-threads+ (aref *obj-a* o))))
(defun thread-phase () (aref *thr-phase* *cur-thread*))
(defun set-thread-phase (p) (declare (type u32 p)) (setf (aref *thr-phase* *cur-thread*) p))
(defun thread-timed-out-p () "1 when the current thread's wait timed out" (aref *thr-timed-out* *cur-thread*))

;;; ---- switching ----------------------------------------------------------------------------------

;; a thread's VFP and NEON registers (D0-D31) and FPSCR; a switch clears the exclusive monitor, as the
;; kernel's exception return does on the console (Arm ARM A3.4.4), so a STREX begun on another thread fails
(declaim (type (simple-array u64 (2048)) *thr-d*) (type (simple-array u32 (64)) *thr-fpscr*))
(defparameter *thr-d* (make-array 2048 :element-type 'u64 :initial-element 0))
(defparameter *thr-fpscr* (make-array 64 :element-type 'u32 :initial-element 0))
(declaim (notinline cpu-ext-save cpu-ext-load))
(defun cpu-ext-save (i)
  (declare (type u32 i))
  (let ((c *cpu*))
    (dotimes (r 32) (setf (aref *thr-d* (+ (* i 32) r)) (aref (arm-d c) r)))
    (setf (aref *thr-fpscr* i) (arm-fpscr c))
    nil))
(defun cpu-ext-load (i)
  (declare (type u32 i))
  (let ((c *cpu*))
    (dotimes (r 32) (setf (aref (arm-d c) r) (aref *thr-d* (+ (* i 32) r))))
    (setf (arm-fpscr c) (aref *thr-fpscr* i))
    (arm-clear-exclusive c)
    nil))

(defun thread-save (i)
  (declare (type u32 i))
  (let ((c *cpu*))
    (dotimes (r 15) (setf (aref *thr-r* (+ (* i 16) r)) (aref (arm-r c) r)))
    (setf (aref *thr-pc* i) (arm-pc c) (aref *thr-cpsr* i) (arm-cpsr c) (aref *thr-tp* i) *tpidruro*)
    (cpu-ext-save i)
    nil))

(defun thread-load (i)
  (declare (type u32 i))
  (let ((c *cpu*))
    (dotimes (r 15) (setf (aref (arm-r c) r) (aref *thr-r* (+ (* i 16) r))))
    (setf (arm-pc c) (aref *thr-pc* i) (arm-cpsr c) (aref *thr-cpsr* i))
    (cpu-set-tpidruro c (aref *thr-tp* i))
    (cpu-ext-load i)
    nil))

(defun thread-wake-sleepers ()
  "the blocked threads whose time has come: runnable, timed out"
  (dotimes (i *thr-count*)
    (when (and (= (aref *thr-state* i) +thr-blocked+) (/= (aref *thr-wake-at* i) 0)
               (<= (aref *thr-wake-at* i) *cpu-insns*))
      (setf (aref *thr-state* i) +thr-run+ (aref *thr-timed-out* i) 1 (aref *thr-wake-at* i) 0))))

(defconstant +starve-slices+ 8)
(declaim (type (simple-array u32 (64)) *thr-waited*))
(defparameter *thr-waited* (make-array 64 :element-type 'u32 :initial-element 0))   ; slices runnable, not run

(defun thread-eff-prio (i)
  "thread I's priority, lower first: the user's 64 to 191; one relative to the default
   (#x10000000 set: SCE_KERNEL_DEFAULT_PRIORITY_USER #x10000100 and around it) from 160 (unverified)"
  (declare (type u32 i))
  (let ((p (aref *thr-prio* i)))
    (if (logbitp 28 p) (wrap 32 (+ 160 (logand p #xFFFF) (- #x100))) p)))

(defun thread-pick ()
  "the runnable thread to run next, or 64: the one of the best priority, the one after the current
   first among equals (the current one last); but a thread runnable for +STARVE-SLICES+ slices without
   running goes first (the console's three cores would have run it)"
  (let ((r +max-threads+) (best #xFFFFFFFF) (starved +max-threads+))
    (declare (type u32 r best starved))
    (dotimes (k *thr-count*)
      (let ((i (mod (+ *cur-thread* 1 k) *thr-count*)))
        (declare (type u32 i))
        (when (= (aref *thr-state* i) +thr-run+)
          (when (and (= starved +max-threads+) (>= (aref *thr-waited* i) +starve-slices+)) (setq starved i))
          (when (< (thread-eff-prio i) best) (setq best (thread-eff-prio i) r i)))))
    (if (< starved +max-threads+) starved r)))

(defun thread-aged (n)
  "thread N runs: each other runnable thread waited one slice more"
  (declare (type u32 n))
  (dotimes (i *thr-count*)
    (setf (aref *thr-waited* i)
          (if (and (/= i n) (= (aref *thr-state* i) +thr-run+)) (wrap 32 (+ (aref *thr-waited* i) 1)) 0)))
  nil)

(defun thread-next ()
  "the runnable thread after the current one (itself last), or 64; with none, the clock jumps to
   the first wake-up (the vblanks on the way done)"
  (thread-wake-sleepers)
  (let ((r (thread-pick)))
    (declare (type u32 r))
    (loop while (= r +max-threads+) do
      (let ((first 0))
        (declare (type u64 first))
        (dotimes (i *thr-count*)
          (when (and (= (aref *thr-state* i) +thr-blocked+) (/= (aref *thr-wake-at* i) 0)
                     (or (= first 0) (< (aref *thr-wake-at* i) first)))
            (setq first (aref *thr-wake-at* i))))
        (when (= first 0) (return))
        (setq *cpu-insns* (max *cpu-insns* first))
        (loop while (= (display-tick) 1))
        (thread-wake-sleepers)
        (setq r (thread-pick))))
    r))

(declaim (notinline thread-block thread-switch thread-next))
(defun thread-switch ()
  "run the next runnable thread in place of the current one (saved); with none, stop: a deadlock, or
   the end when every thread has exited"
  (let ((n (thread-next)))
    (if (= n +max-threads+)
        (let ((waiting 0))
          (dotimes (i *thr-count*)
            (when (= (aref *thr-state* i) +thr-blocked+)
              (setq waiting 1)
              (host-write-string "kernel: thread ") (host-write-udec i) (host-write-string " (")
              (host-write-bytes (aref *thr-name* i) (cstr-len (aref *thr-name* i) 31))
              (say 0 ") waits (" (udec (aref *thr-wait-kind* i)) " " (hex (aref *thr-wait-obj* i) 8) ") at "
                   (hex (aref *thr-pc* i) 8) " from " (hex (aref *thr-r* (+ (* i 16) 14)) 8))))
          (if (= waiting 1)
              (progn (say 0 "kernel: every thread waits: a deadlock") (setq *cpu-faulted* 1))
              (say 1 "kernel: every thread has exited"))
          (setq *cpu-stopped* 1))
        (progn
          (thread-aged n)
          (unless (= n *cur-thread*)
            (thread-save *cur-thread*)
            (setq *cur-thread* n)
            (thread-load n))))
    (setq *slice-end* (wrap 64 (+ *cpu-insns* +slice+)))
    nil))

(defun hle-tick ()
  "the end of a time slice: the next runnable thread, if another is"
  (when (and (= *cpu-nested* 0) (= *cpu-stopped* 0) (>= *cpu-insns* *slice-end*))
    (vnet-tick)
    (thread-wake-sleepers)
    (let ((other 0))
      (dotimes (i *thr-count*)
        (when (and (/= i *cur-thread*) (= (aref *thr-state* i) +thr-run+)) (setq other 1)))
      (if (= other 1) (thread-switch) (setq *slice-end* (wrap 64 (+ *cpu-insns* +slice+))))))
  nil)

(defun thread-block-until (kind obj at)
  "block the current thread on (KIND OBJ) until the guest time AT (0: no limit), and run another:
   the caller returns at once, and its call is made again when the thread is woken -> 1; 0 when it
   can't block (in a guest call), and the caller goes on"
  (declare (type u32 kind obj) (type u64 at))
  (if (/= *cpu-nested* 0)
      0
      (let ((i *cur-thread*))
        (setq *wait-seq* (wrap 64 (+ *wait-seq* 1)))
        (setf (aref *thr-state* i) +thr-blocked+ (aref *thr-wait-kind* i) kind (aref *thr-wait-obj* i) obj
              (aref *thr-timed-out* i) 0 (aref *thr-seq* i) *wait-seq* (aref *thr-wake-at* i) at)
        (setq *cpu-pc-set* 1)            ; the pc stays at the thunk: the call is made again
        (thread-switch)
        1)))

(defun thread-block (kind obj usec)
  "block for at most USEC microseconds (0: no limit): thread-block-until"
  (declare (type u32 kind obj) (type u64 usec))
  (thread-block-until kind obj (if (= usec 0) 0 (+ *cpu-insns* (max 1 (* usec +insns-per-usec+))))))

(defun thread-wait-seq () "the count of blocking waits begun so far" *wait-seq*)
(defun thread-call-done (seq th)
  "after an HLE call by thread TH, begun when THREAD-WAIT-SEQ was SEQ: a timed-out flag is for the
   one call made again after the time ran out; unless the call blocked once more, it is spent"
  (declare (type u64 seq) (type u32 th))
  (when (and (= seq *wait-seq*) (< th +max-threads+)) (setf (aref *thr-timed-out* th) 0))
  nil)

(defun thread-wake (kind obj)
  "wake every thread blocked on (KIND OBJ) -> how many"
  (declare (type u32 kind obj))
  (let ((n 0))
    (declare (type u32 n))
    (dotimes (i *thr-count*)
      (when (and (= (aref *thr-state* i) +thr-blocked+) (= (aref *thr-wait-kind* i) kind)
                 (= (aref *thr-wait-obj* i) obj))
        (setf (aref *thr-state* i) +thr-run+ (aref *thr-wake-at* i) 0)
        (setq n (+ n 1))))
    n))

(defun thread-wake-one (kind obj)
  "wake the thread blocked longest on (KIND OBJ), signaled -> 1, or 0 when none is"
  (declare (type u32 kind obj))
  (let ((best +max-threads+))
    (declare (type u32 best))
    (dotimes (i *thr-count*)
      (when (and (= (aref *thr-state* i) +thr-blocked+) (= (aref *thr-wait-kind* i) kind)
                 (= (aref *thr-wait-obj* i) obj)
                 (or (= best +max-threads+) (< (aref *thr-seq* i) (aref *thr-seq* best))))
        (setq best i)))
    (if (= best +max-threads+)
        0
        (progn (setf (aref *thr-state* best) +thr-run+ (aref *thr-wake-at* best) 0 (aref *thr-signaled* best) 1) 1))))

(defun timeout-usec (p)
  "the microseconds of the guest timeout at P (0: none), at least 1"
  (declare (type u32 p))
  (if (= p 0) 0 (max 1 (mem-read 32 p :le))))

(defun timeout-now-p (p)
  "a timeout of 0 microseconds: the wait gives up at once"
  (declare (type u32 p))
  (and (/= p 0) (= (mem-read 32 p :le) 0)))

;;; ---- threads ----------------------------------------------------------------------------------------

(defun cpu-main-thread (sp tls)
  "the main thread (row 0) begins, its stack at SP, its TLS area at TLS"
  (declare (type u32 sp tls) (ignorable sp))
  (let ((o (obj-new +obj-thread+ 0)) (pp (aref *mod-procparam* 0)))
    (put-literal (obj-name o) "main_thread")
    (setf (aref *obj-a* o) 0)
    (setq *cur-thread* 0 *thr-count* 1)
    (setf (aref *thr-state* 0) +thr-run+ (aref *thr-uid* 0) (obj-uid o) (aref *thr-tls* 0) tls
          (aref *thr-tp* 0) (+ tls #x800) (aref *thr-prio* 0) #x10000100 (aref *thr-name* 0) (obj-name o)
          (aref *thr-stack-size* 0) (main-stack-size) (aref *thr-stack* 0) (- +main-stack-top+ (main-stack-size)))
    ;; the process parameters' priority, when set
    (when (and (/= pp 0) (= (mem-read 32 (+ pp 4) :le) #x32505350) (/= (mem-read 32 (+ pp #x14) :le) 0))
      (setf (aref *thr-prio* 0) (mem-read 32 (mem-read 32 (+ pp #x14) :le) :le))))
  nil)

(defun thread-new (name entry prio stack-size attr)
  "a dormant thread -> its UID, or an error"
  (declare (type u32 name entry prio stack-size attr))
  (let ((i *thr-count*))
    (declare (type u32 i))
    (dotimes (k *thr-count*) (when (and (= i *thr-count*) (> k 0) (= (aref *thr-state* k) +thr-free+)) (setq i k)))
    (if (>= i +max-threads+)
        +kerr-no-memory+
        (let* ((size (max #x1000 (* #x1000 (ceiling stack-size #x1000)))) (stack (mem-alloc 0 size #x1000))
               (o (if (= stack 0) +max-objects+ (obj-new +obj-thread+ name))))
          (if (= o +max-objects+)
              (progn (when (/= stack 0) (mem-free stack)) +kerr-no-memory+)
              (progn
                (when (= i *thr-count*) (setq *thr-count* (wrap 32 (+ i 1))))
                (setf (aref *obj-a* o) i
                      (aref *thr-state* i) +thr-dormant+ (aref *thr-uid* i) (obj-uid o) (aref *thr-entry* i) entry
                      (aref *thr-prio* i) prio (aref *thr-attr* i) attr (aref *thr-stack* i) stack
                      (aref *thr-stack-size* i) size (aref *thr-tls* i) (+ +tls-base+ (* i +tls-size+))
                      (aref *thr-name* i) (obj-name o) (aref *thr-status* i) 0)
                (host-write-string "kernel: thread ") (host-write-udec i) (host-write-string " ")
                (host-write-bytes (obj-name o) (cstr-len (obj-name o) 31))
                (say 1 " created at " (hex entry 8) " stack " (hex size 1) " priority " (hex prio 1))
                (obj-uid o)))))))

(defun thread-start (i argsize argp)
  "start the dormant thread I: its entry with ARGSIZE and a copy of the ARGSIZE bytes at ARGP on its stack"
  (declare (type u32 i argsize argp))
  (let ((sp (+ (aref *thr-stack* i) (aref *thr-stack-size* i))) (entry (aref *thr-entry* i)) (tls (aref *thr-tls* i))
        (args 0))
    (declare (type u32 sp args))
    (dotimes (r 15) (setf (aref *thr-r* (+ (* i 16) r)) 0))
    (dotimes (r 32) (setf (aref *thr-d* (+ (* i 32) r)) 0))
    (setf (aref *thr-fpscr* i) 0)
    (when (and (/= argp 0) (/= argsize 0))
      (setq sp (logand (- sp argsize) #xFFFFFFF8))
      (guest-move sp argp argsize)
      (setq args sp))
    (setq sp (logand (- sp 16) #xFFFFFFF8))
    (guest-zero tls +tls-size+)
    (setf (aref *thr-r* (* i 16)) argsize (aref *thr-r* (+ (* i 16) 1)) args
          (aref *thr-r* (+ (* i 16) 13)) sp (aref *thr-r* (+ (* i 16) 14)) (kit-thunk +k-thread-return+)
          (aref *thr-pc* i) (logand entry #xFFFFFFFE) (aref *thr-cpsr* i) (if (logbitp 0 entry) #x30 #x10)
          (aref *thr-tp* i) (+ tls #x800) (aref *thr-state* i) +thr-run+ (aref *thr-phase* i) 0
          (aref *thr-timed-out* i) 0 (aref *thr-signaled* i) 0)
    nil))

(defun thread-end (i status)
  "thread I ends with STATUS: its joiners woken"
  (declare (type u32 i status))
  (setf (aref *thr-state* i) +thr-exited+ (aref *thr-status* i) status)
  (host-write-string "kernel: thread ") (host-write-udec i) (host-write-string " ")
  (host-write-bytes (aref *thr-name* i) (cstr-len (aref *thr-name* i) 31))
  (say 1 " ended (" (hex status 8) ")")
  (thread-wake +w-join+ (aref *thr-uid* i))
  nil)

(defun thread-exit-current (status)
  "the current thread ends with STATUS; the next runs. The main thread's exit inside a module_start
   (libc's ends with sceKernelExitThread) is that start's return"
  (declare (type u32 status))
  (if (and (= *cur-thread* 0) (= (aref *mod-started* 0) 0))
      (progn (setf (gr 0) status) (cpu-jump (kit-thunk +k-start-next+)) (setq *cpu-pc-set* 1))
      (progn
        (thread-end *cur-thread* status)
        (setq *cpu-pc-set* 1)
        (thread-switch)))
  0)

(defun thread-returned () (thread-exit-current (gr 0)) nil)

(defvhle "sceKernelCreateThread" :ret :u32 :args ((name :addr) (entry :u32) (prio :u32) (stack-size :u32) (attr :u32))
  (thread-new name entry prio stack-size attr))

(defvhle "sceKernelStartThread" :ret :u32 :args ((uid :u32) (size :u32) (block :addr))
  (let ((i (thread-of-uid uid)))
    (cond ((= i +max-threads+) +kerr-unknown-thread+)
          ((/= (aref *thr-state* i) +thr-dormant+) +kerr-not-dormant+)
          (t (thread-start i size block) 0))))

(defvhle "sceKernelExitThread" :ret :u32 :args ((status :u32)) (thread-exit-current status))
(defvhle "sceKernelExitDeleteThread" :ret :u32 :args ((status :i32)) (thread-exit-current status))

(defvhle "sceKernelDeleteThread" :ret :u32 :args ((uid :u32))
  (let ((i (thread-of-uid uid)))
    (if (or (= i +max-threads+) (= i 0) (= (aref *thr-state* i) +thr-run+) (= (aref *thr-state* i) +thr-blocked+))
        +kerr-unknown-thread+
        (progn (mem-free (aref *thr-stack* i)) (obj-delete (obj-of uid +obj-thread+))
               (setf (aref *thr-state* i) +thr-free+) 0))))

(defun wait-thread-end (uid status timeout)
  (declare (type u32 uid status timeout))
  (let ((i (thread-of-uid uid)))
    (cond ((= i +max-threads+) +kerr-unknown-thread+)
          ((= (aref *thr-state* i) +thr-exited+)
           (unless (= status 0) (mem-write 32 status (aref *thr-status* i) :le))
           0)
          ((= (thread-timed-out-p) 1) +kerr-wait-timeout+)
          ((timeout-now-p timeout) +kerr-wait-timeout+)
          (t (thread-block +w-join+ uid (timeout-usec timeout)) 0))))

(defvhle "sceKernelWaitThreadEnd" :ret :u32 :args ((uid :u32) (status :addr) (timeout :addr)) (wait-thread-end uid status timeout))
(defvhle "sceKernelWaitThreadEndCB" :ret :u32 :args ((uid :u32) (status :addr) (timeout :addr)) (wait-thread-end uid status timeout))

(defvhle "sceKernelGetThreadId" :ret :u32 :args () (aref *thr-uid* *cur-thread*))

(defun delay (usec)
  "the current thread sleeps USEC microseconds (its call made again once: phase 1)"
  (declare (type u32 usec))
  (if (= (thread-phase) 1)
      (progn (set-thread-phase 0) 0)
      (progn (when (= (thread-block +w-sleep+ 0 (max 1 usec)) 1) (set-thread-phase 1)) 0)))
(defvhle "sceKernelDelayThread" :ret :u32 :args ((usec :u32)) (delay usec))
(defvhle "sceKernelDelayThreadCB" :ret :u32 :args ((usec :u32)) (delay usec))

(defvhle "sceKernelGetThreadCurrentPriority" :ret :u32 :args () (aref *thr-prio* *cur-thread*))
(defvhle "sceKernelChangeThreadPriority" :ret :u32 :args ((uid :u32) (prio :u32))
  (let ((i (if (= uid 0) *cur-thread* (thread-of-uid uid))))
    (if (= i +max-threads+) +kerr-unknown-thread+ (progn (setf (aref *thr-prio* i) prio) 0))))
(defvhle "sceKernelCheckThreadStack" :ret :u32 :args () #x4000)
(defvhle "sceKernelGetThreadCpuAffinityMask" :ret :u32 :args ((uid :u32)) #x70000)
(defvhle "sceKernelChangeThreadCpuAffinityMask" :ret :u32 :args ((uid :u32)) 0)
(defvhle "sceKernelChangeThreadVfpException" :ret :u32 :args () 0)

;; SceKernelThreadInfo: size 0, process 4, name 8 (32), attr #x28, status #x2C, entry #x30, stack #x34,
;; stack size #x38, initial priority #x3C, current priority #x40, ... exit status #x50
(defvhle "sceKernelGetThreadInfo" :ret :u32 :args ((uid :u32) (info :addr))
  (let ((i (if (= uid 0) *cur-thread* (thread-of-uid uid))))
    (if (= i +max-threads+)
        +kerr-unknown-thread+
        ;; SceKernelThreadInfo [VITAHEADERS] psp2/kernel/threadmgr.h: the caller's size (0x60 to 0x80) zeroed
        ;; after the size word; status running 1, ready 2, waiting 8, dormant 0x10, dead 0x40; the exit
        ;; status at 0x5C
        (progn
          (guest-zero (+ info 4) (- (min (max (mem-read 32 info :le) #x60) #x80) 4))
          (guest-move (+ info 8) (aref *thr-name* i) 32)
          (mem-write 32 (+ info 4) #x10005 :le)
          (mem-write 32 (+ info #x28) (aref *thr-attr* i) :le)
          (mem-write 32 (+ info #x2C) (case (aref *thr-state* i) (1 #x10) (2 (if (= i *cur-thread*) 1 2)) (3 8) (t #x40)) :le)
          (mem-write 32 (+ info #x30) (aref *thr-entry* i) :le)
          (mem-write 32 (+ info #x34) (aref *thr-stack* i) :le)
          (mem-write 32 (+ info #x38) (aref *thr-stack-size* i) :le)
          (mem-write 32 (+ info #x3C) (aref *thr-prio* i) :le)
          (mem-write 32 (+ info #x40) (aref *thr-prio* i) :le)
          (mem-write 32 (+ info #x5C) (aref *thr-status* i) :le)
          0))))

;; the TLS area's slots: key K's word at 4 K (the TPIDRURO points at its middle) [SCARLETNX kernel.c]
(defvhle "sceKernelGetTLSAddr" :ret :u32 :args ((key :u32))
  (if (>= key #x200) 0 (+ (aref *thr-tls* *cur-thread*) (* 4 key))))

;;; ---- semaphores: a its count, b its maximum, c its attributes -------------------------------------

(defvhle "sceKernelCreateSema" :ret :u32 :args ((name :addr) (attr :u32) (count :i32) (max :i32))
  (let ((o (obj-new +obj-sema+ name)))
    (if (= o +max-objects+)
        +kerr-no-memory+
        (progn (setf (aref *obj-a* o) count (aref *obj-b* o) max (aref *obj-c* o) attr) (obj-uid o)))))

(defun sema-wait (uid need timeout)
  (declare (type u32 uid need timeout))
  (let ((o (obj-of uid +obj-sema+)))
    (cond ((= o +max-objects+) +kerr-unknown-uid+)
          ((>= (aref *obj-a* o) need) (setf (aref *obj-a* o) (- (aref *obj-a* o) need)) 0)
          ((= (thread-timed-out-p) 1) +kerr-wait-timeout+)
          ((timeout-now-p timeout) +kerr-wait-timeout+)
          (t (thread-block +w-sema+ uid (timeout-usec timeout)) 0))))
(defvhle "sceKernelWaitSema" :ret :u32 :args ((uid :u32) (need :i32) (timeout :addr)) (sema-wait uid need timeout))
(defvhle "sceKernelWaitSemaCB" :ret :u32 :args ((uid :u32) (need :i32) (timeout :addr)) (sema-wait uid need timeout))

(defvhle "sceKernelPollSema" :ret :u32 :args ((uid :u32) (need :i32))
  (let ((o (obj-of uid +obj-sema+)))
    (cond ((= o +max-objects+) +kerr-unknown-uid+)
          ((>= (aref *obj-a* o) need) (setf (aref *obj-a* o) (- (aref *obj-a* o) need)) 0)
          (t +kerr-sema-zero+))))

(defvhle "sceKernelSignalSema" :ret :u32 :args ((uid :u32) (n :i32))
  (let ((o (obj-of uid +obj-sema+)))
    (cond ((= o +max-objects+) +kerr-unknown-uid+)
          ((> (+ (aref *obj-a* o) n) (aref *obj-b* o)) +kerr-sema-ovf+)
          (t (setf (aref *obj-a* o) (+ (aref *obj-a* o) n)) (thread-wake +w-sema+ uid) 0))))

(defvhle "sceKernelDeleteSema" :ret :u32 :args ((uid :u32))
  (let ((o (obj-of uid +obj-sema+)))
    (if (= o +max-objects+) +kerr-unknown-uid+ (progn (obj-delete o) (thread-wake +w-sema+ uid) 0))))

;; SceKernelSemaInfo: size 0, uid 4, name 8 (32), attr #x28, initial count #x2C, count #x30, max #x34, waiting #x38
(defvhle "sceKernelGetSemaInfo" :ret :u32 :args ((uid :u32) (info :addr) (size :u32))
  (let ((o (obj-of uid +obj-sema+)))
    (if (= o +max-objects+)
        +kerr-unknown-uid+
        (progn (mem-write 32 (+ info 4) uid :le) (guest-move (+ info 8) (obj-name o) 32)
               (mem-write 32 (+ info #x28) (aref *obj-c* o) :le) (mem-write 32 (+ info #x30) (aref *obj-a* o) :le)
               (mem-write 32 (+ info #x34) (aref *obj-b* o) :le) 0))))

;;; ---- mutexes: a the owner (thread + 1, 0 none), b the lock count, c the attributes (2: recursive) ------

(defun mutex-lock (o kind key count timeout)
  "lock mutex O (waiting as (KIND KEY)) COUNT times"
  (declare (type u32 o kind key count timeout))
  (let ((me (+ *cur-thread* 1)))
    (cond ((= (aref *obj-a* o) 0) (setf (aref *obj-a* o) me (aref *obj-b* o) count) 0)
          ((= (aref *obj-a* o) me)
           (if (logbitp 1 (aref *obj-c* o))
               (progn (setf (aref *obj-b* o) (+ (aref *obj-b* o) count)) 0)
               +kerr-mutex-recursive+))
          ((= (thread-timed-out-p) 1) +kerr-wait-timeout+)
          ((timeout-now-p timeout) +kerr-wait-timeout+)
          (t (thread-block kind key (timeout-usec timeout)) 0))))

(defun mutex-unlock (o kind key count)
  (declare (type u32 o kind key count))
  (cond ((/= (aref *obj-a* o) (+ *cur-thread* 1)) (if (= kind +w-mutex+) +kerr-mutex-not-owned+ +kerr-lwmutex-not-owned+))
        ((< (aref *obj-b* o) count) (if (= kind +w-mutex+) +kerr-mutex-unlocked+ +kerr-lwmutex-unlocked+))
        (t (setf (aref *obj-b* o) (- (aref *obj-b* o) count))
           (when (= (aref *obj-b* o) 0)
             (setf (aref *obj-a* o) 0)
             (thread-wake kind key))
           0)))

(defvhle "sceKernelCreateMutex" :ret :u32 :args ((name :addr) (attr :u32) (count :i32))
  (let ((o (obj-new +obj-mutex+ name)))
    (if (= o +max-objects+)
        +kerr-no-memory+
        (progn (setf (aref *obj-a* o) (if (> count 0) (+ *cur-thread* 1) 0) (aref *obj-b* o) count (aref *obj-c* o) attr)
               (obj-uid o)))))

(defmacro with-mutex ((o uid) &body body)
  `(let ((,o (obj-of ,uid +obj-mutex+))) (if (= ,o +max-objects+) +kerr-unknown-uid+ (progn ,@body))))

(defvhle "sceKernelLockMutex" :ret :u32 :args ((uid :u32) (count :i32) (timeout :addr)) (with-mutex (o uid) (mutex-lock o +w-mutex+ uid count timeout)))
(defvhle "sceKernelLockMutexCB" :ret :u32 :args ((uid :u32) (count :i32) (timeout :addr)) (with-mutex (o uid) (mutex-lock o +w-mutex+ uid count timeout)))
(defvhle "sceKernelTryLockMutex" :ret :u32 :args ((uid :u32) (count :i32))
  (with-mutex (o uid)
    (if (or (= (aref *obj-a* o) 0) (= (aref *obj-a* o) (+ *cur-thread* 1)))
        (mutex-lock o +w-mutex+ uid count 0)
        #x80028145)))                                        ; SCE_KERNEL_ERROR_MUTEX_FAILED_TO_OWN
(defvhle "sceKernelUnlockMutex" :ret :u32 :args ((uid :u32) (count :i32)) (with-mutex (o uid) (mutex-unlock o +w-mutex+ uid count)))
(defvhle "sceKernelDeleteMutex" :ret :u32 :args ((uid :u32)) (with-mutex (o uid) (obj-delete o) (thread-wake +w-mutex+ uid) 0))

;;; ---- lightweight mutexes: a mutex whose UID is the first word of the guest's work area ------------------

(defvhle "sceKernelCreateLwMutex" :ret :u32 :args ((work :addr) (name :addr) (attr :u32) (count :i32))
  (let ((o (obj-new +obj-lwmutex+ name)))
    (if (= o +max-objects+)
        +kerr-no-memory+
        (progn (setf (aref *obj-a* o) (if (> count 0) (+ *cur-thread* 1) 0) (aref *obj-b* o) count (aref *obj-c* o) attr
                     (aref *obj-d* o) work)
               (guest-zero work 32)
               (mem-write 32 work (obj-uid o) :le)
               0))))

(defmacro with-lwmutex ((o work) &body body)
  `(let ((,o (obj-of (mem-read 32 ,work :le) +obj-lwmutex+)))
     (if (= ,o +max-objects+) +kerr-unknown-uid+ (progn ,@body))))

(defvhle "sceKernelLockLwMutex" :ret :u32 :args ((work :u32) (count :i32) (timeout :addr))
  (with-lwmutex (o work) (mutex-lock o +w-lwmutex+ work count timeout)))
(defvhle "sceKernelLockLwMutexCB" :ret :u32 :args ((work :u32) (count :i32) (timeout :addr))
  (with-lwmutex (o work) (mutex-lock o +w-lwmutex+ work count timeout)))
(defvhle "sceKernelTryLockLwMutex" :ret :u32 :args ((work :u32) (count :i32))
  (with-lwmutex (o work)
    (if (or (= (aref *obj-a* o) 0) (= (aref *obj-a* o) (+ *cur-thread* 1)))
        (mutex-lock o +w-lwmutex+ work count 0)
        #x80028185)))                                        ; SCE_KERNEL_ERROR_LW_MUTEX_FAILED_TO_OWN
(defvhle "sceKernelUnlockLwMutex" :ret :u32 :args ((work :u32) (count :i32)) (with-lwmutex (o work) (mutex-unlock o +w-lwmutex+ work count)))
(defvhle "sceKernelUnlockLwMutex2" :ret :u32 :args ((work :u32) (count :i32)) (with-lwmutex (o work) (mutex-unlock o +w-lwmutex+ work count)))
(defvhle "sceKernelDeleteLwMutex" :ret :u32 :args ((work :addr))
  (with-lwmutex (o work) (obj-delete o) (mem-write 32 work 0 :le) (thread-wake +w-lwmutex+ work) 0))

;;; ---- event flags: a the pattern, b the attributes ---------------------------------------------------

(defun evf-match (o bits mode out)
  "the wait of (BITS MODE) on event flag O met -> 1, the pattern written at OUT and cleared as MODE
   says (#x10 all, #x20 the bits); 0 when not"
  (declare (type u32 o bits mode out))
  (let* ((p (aref *obj-a* o)) (met (if (logbitp 0 mode) (/= (logand p bits) 0) (= (logand p bits) bits))))
    (if met
        (progn
          (unless (= out 0) (mem-write 32 out p :le))
          (cond ((logbitp 4 mode) (setf (aref *obj-a* o) 0))
                ((logbitp 5 mode) (setf (aref *obj-a* o) (logand p (lognot bits)))))
          1)
        0)))

(defvhle "sceKernelCreateEventFlag" :ret :u32 :args ((name :addr) (attr :u32) (pattern :u32))
  (let ((o (obj-new +obj-evf+ name)))
    (if (= o +max-objects+)
        +kerr-no-memory+
        (progn (setf (aref *obj-a* o) pattern (aref *obj-b* o) attr) (obj-uid o)))))

(defun evf-wait (uid bits mode out timeout)
  (declare (type u32 uid bits mode out timeout))
  (let ((o (obj-of uid +obj-evf+)))
    (cond ((= o +max-objects+) +kerr-unknown-uid+)
          ((= (evf-match o bits mode out) 1) 0)
          ((or (= (thread-timed-out-p) 1) (timeout-now-p timeout))
           (unless (= out 0) (mem-write 32 out (aref *obj-a* o) :le))
           +kerr-wait-timeout+)
          (t (thread-block +w-evf+ uid (timeout-usec timeout)) 0))))
(defvhle "sceKernelWaitEventFlag" :ret :u32 :args ((uid :u32) (bits :u32) (mode :u32) (out :addr) (timeout :addr)) (evf-wait uid bits mode out timeout))
(defvhle "sceKernelWaitEventFlagCB" :ret :u32 :args ((uid :u32) (bits :u32) (mode :u32) (out :addr) (timeout :addr)) (evf-wait uid bits mode out timeout))
(defvhle "sceKernelPollEventFlag" :ret :u32 :args ((uid :u32) (bits :u32) (mode :u32) (out :u32))
  (let ((o (obj-of uid +obj-evf+)))
    (cond ((= o +max-objects+) +kerr-unknown-uid+)
          ((= (evf-match o bits mode out) 1) 0)
          (t +kerr-evf-cond+))))
(defvhle "sceKernelSetEventFlag" :ret :u32 :args ((uid :u32) (pattern :u32))
  (let ((o (obj-of uid +obj-evf+)))
    (if (= o +max-objects+)
        +kerr-unknown-uid+
        (progn (setf (aref *obj-a* o) (logior (aref *obj-a* o) pattern)) (thread-wake +w-evf+ uid) 0))))
(defvhle "sceKernelClearEventFlag" :ret :u32 :args ((uid :u32) (pattern :u32))
  (let ((o (obj-of uid +obj-evf+)))
    (if (= o +max-objects+) +kerr-unknown-uid+ (progn (setf (aref *obj-a* o) (logand (aref *obj-a* o) pattern)) 0))))
(defvhle "sceKernelDeleteEventFlag" :ret :u32 :args ((uid :u32))
  (let ((o (obj-of uid +obj-evf+)))
    (if (= o +max-objects+) +kerr-unknown-uid+ (progn (obj-delete o) (thread-wake +w-evf+ uid) 0))))

;;; ---- conditions: a the mutex (a UID, or a lightweight mutex's work area) --------------------------------
;;; A wait gives up its mutex (its count kept in the thread's *thr-saved*) and blocks on the condition
;;; (phase 1); signaled or timed out, it takes the mutex again (phase 2, blocking on the mutex while
;;; another holds it), and returns 0 or the timeout (kept in *thr-result*).

(defun cond-wait (ckind cobj o mkind mkey timeout)
  "wait on the condition (CKIND COBJ) with mutex row O, which waiters block on as (MKIND MKEY)"
  (declare (type u32 ckind cobj o mkind mkey timeout))
  (let ((i *cur-thread*))
    (case (thread-phase)
      (0 (if (/= (aref *obj-a* o) (+ i 1))
             (if (= mkind +w-mutex+) +kerr-mutex-not-owned+ +kerr-lwmutex-not-owned+)
             (progn
               (setf (aref *thr-saved* i) (aref *obj-b* o) (aref *obj-a* o) 0 (aref *obj-b* o) 0
                     (aref *thr-signaled* i) 0 (aref *thr-result* i) 0)
               (thread-wake mkind mkey)
               (if (= (thread-block ckind cobj (timeout-usec timeout)) 1)
                   (progn (set-thread-phase 1) 0)
                   (progn (setf (aref *obj-a* o) (+ i 1) (aref *obj-b* o) (aref *thr-saved* i)) 0)))))
      (t
       (when (and (= (thread-phase) 1) (= (thread-timed-out-p) 1)) (setf (aref *thr-result* i) +kerr-wait-timeout+))
       (set-thread-phase 2)
       (if (= (aref *obj-a* o) 0)
           (progn (setf (aref *obj-a* o) (+ i 1) (aref *obj-b* o) (aref *thr-saved* i))
                  (set-thread-phase 0)
                  (aref *thr-result* i))
           (progn (thread-block mkind mkey 0) 0))))))

(defvhle "sceKernelCreateCond" :ret :u32 :args ((name :addr) (attr :u32) (mutex :u32))
  (let ((o (obj-new +obj-cond+ name)))
    (if (= o +max-objects+) +kerr-no-memory+ (progn (setf (aref *obj-a* o) mutex) (obj-uid o)))))
(defun kcond-wait (uid timeout)
  (declare (type u32 uid timeout))
  (let ((c (obj-of uid +obj-cond+)))
    (if (= c +max-objects+)
        +kerr-unknown-uid+
        (let ((m (obj-of (aref *obj-a* c) +obj-mutex+)))
          (if (= m +max-objects+) +kerr-unknown-uid+ (cond-wait +w-cond+ uid m +w-mutex+ (aref *obj-a* c) timeout))))))
(defvhle "sceKernelWaitCond" :ret :u32 :args ((uid :u32) (timeout :addr)) (kcond-wait uid timeout))
(defvhle "sceKernelWaitCondCB" :ret :u32 :args ((uid :u32) (timeout :addr)) (kcond-wait uid timeout))
(defvhle "sceKernelSignalCond" :ret :u32 :args ((uid :u32)) (thread-wake-one +w-cond+ uid) 0)
(defvhle "sceKernelSignalCondAll" :ret :u32 :args ((uid :u32))
  (loop while (= (thread-wake-one +w-cond+ uid) 1))
  0)
(defvhle "sceKernelDeleteCond" :ret :u32 :args ((uid :u32))
  (let ((o (obj-of uid +obj-cond+))) (if (= o +max-objects+) +kerr-unknown-uid+ (progn (obj-delete o) 0))))

;; lightweight conditions: the UID in the first word of the work area, a the lightweight mutex's work area
(defvhle "sceKernelCreateLwCond" :ret :u32 :args ((work :addr) (name :addr) (attr :u32) (mutex-work :addr) (options :u32))
  (let ((o (obj-new +obj-lwcond+ name)))
    (if (= o +max-objects+)
        +kerr-no-memory+
        (progn (setf (aref *obj-a* o) mutex-work (aref *obj-d* o) work)
               (guest-zero work 16)
               (mem-write 32 work (obj-uid o) :le)
               0))))
(defun lwcond-wait (work timeout)
  (declare (type u32 work timeout))
  (let ((c (obj-of (mem-read 32 work :le) +obj-lwcond+)))
    (if (= c +max-objects+)
        +kerr-unknown-uid+
        (let* ((mw (aref *obj-a* c)) (m (obj-of (mem-read 32 mw :le) +obj-lwmutex+)))
          (if (= m +max-objects+) +kerr-unknown-uid+ (cond-wait +w-lwcond+ work m +w-lwmutex+ mw timeout))))))
(defvhle "sceKernelWaitLwCond" :ret :u32 :args ((work :u32) (timeout :addr)) (lwcond-wait work timeout))
(defvhle "sceKernelWaitLwCondCB" :ret :u32 :args ((work :u32) (timeout :addr)) (lwcond-wait work timeout))
(defvhle "sceKernelSignalLwCond" :ret :u32 :args ((work :u32)) (thread-wake-one +w-lwcond+ work) 0)
(defvhle "sceKernelSignalLwCondAll" :ret :u32 :args ((work :u32))
  (loop while (= (thread-wake-one +w-lwcond+ work) 1))
  0)
(defvhle "sceKernelSignalLwCondTo" :ret :u32 :args ((work :u32) (uid :u32))
  (let ((i (thread-of-uid uid)))
    (when (and (< i +max-threads+) (= (aref *thr-state* i) +thr-blocked+) (= (aref *thr-wait-kind* i) +w-lwcond+)
               (= (aref *thr-wait-obj* i) work))
      (setf (aref *thr-state* i) +thr-run+ (aref *thr-wake-at* i) 0 (aref *thr-signaled* i) 1))
    0))
(defvhle "sceKernelDeleteLwCond" :ret :u32 :args ((work :addr))
  (let ((o (obj-of (mem-read 32 work :le) +obj-lwcond+)))
    (if (= o +max-objects+) +kerr-unknown-uid+ (progn (obj-delete o) (mem-write 32 work 0 :le) 0))))

;;; ---- reader-writer locks: a the writer (thread + 1), b its count, c the readers ------------------------

(defconstant +w-rwlock+ 10)
(defconstant +w-signal+ 11)

(defvhle "sceKernelCreateRWLock" :ret :u32 :args ((name :addr) (attr :u32))
  (let ((o (obj-new +obj-rwlock+ name)))
    (if (= o +max-objects+) +kerr-no-memory+ (progn (setf (aref *obj-d* o) attr) (obj-uid o)))))

(defun rwlock-lock (uid write timeout)
  (declare (type u32 uid write timeout))
  (let ((o (obj-of uid +obj-rwlock+)) (me (+ *cur-thread* 1)))
    (cond ((= o +max-objects+) +kerr-unknown-uid+)
          ((and (= write 1) (= (aref *obj-a* o) me)) (setf (aref *obj-b* o) (+ (aref *obj-b* o) 1)) 0)
          ((and (= write 1) (= (aref *obj-a* o) 0) (= (aref *obj-c* o) 0))
           (setf (aref *obj-a* o) me (aref *obj-b* o) 1) 0)
          ((and (= write 0) (or (= (aref *obj-a* o) 0) (= (aref *obj-a* o) me)))
           (setf (aref *obj-c* o) (+ (aref *obj-c* o) 1)) 0)
          ((or (= (thread-timed-out-p) 1) (timeout-now-p timeout)) +kerr-wait-timeout+)
          (t (thread-block +w-rwlock+ uid (timeout-usec timeout)) 0))))

(defun rwlock-unlock (uid write)
  (declare (type u32 uid write))
  (let ((o (obj-of uid +obj-rwlock+)))
    (cond ((= o +max-objects+) +kerr-unknown-uid+)
          ((= write 1)
           (if (/= (aref *obj-a* o) (+ *cur-thread* 1))
               #x800281C6                                   ; SCE_KERNEL_ERROR_RW_LOCK_NOT_OWNED
               (progn (setf (aref *obj-b* o) (- (aref *obj-b* o) 1))
                      (when (= (aref *obj-b* o) 0) (setf (aref *obj-a* o) 0) (thread-wake +w-rwlock+ uid))
                      0)))
          ((= (aref *obj-c* o) 0) #x800281C5)               ; SCE_KERNEL_ERROR_RW_LOCK_UNLOCKED
          (t (setf (aref *obj-c* o) (- (aref *obj-c* o) 1))
             (when (= (aref *obj-c* o) 0) (thread-wake +w-rwlock+ uid))
             0))))

(defvhle "sceKernelLockReadRWLock" :ret :u32 :args ((uid :u32) (timeout :addr)) (rwlock-lock uid 0 timeout))
(defvhle "sceKernelLockReadRWLockCB" :ret :u32 :args ((uid :u32) (timeout :addr)) (rwlock-lock uid 0 timeout))
(defvhle "sceKernelLockWriteRWLock" :ret :u32 :args ((uid :u32) (timeout :addr)) (rwlock-lock uid 1 timeout))
(defvhle "sceKernelLockWriteRWLockCB" :ret :u32 :args ((uid :u32) (timeout :addr)) (rwlock-lock uid 1 timeout))
(defvhle "sceKernelUnlockReadRWLock" :ret :u32 :args ((uid :u32)) (rwlock-unlock uid 0))
(defvhle "sceKernelUnlockWriteRWLock" :ret :u32 :args ((uid :u32)) (rwlock-unlock uid 1))
(defvhle "sceKernelDeleteRWLock" :ret :u32 :args ((uid :u32))
  (let ((o (obj-of uid +obj-rwlock+)))
    (if (= o +max-objects+) +kerr-unknown-uid+ (progn (obj-delete o) (thread-wake +w-rwlock+ uid) 0))))
(defvhle "sceKernelCloseMutex" :ret :u32 :args () 0)

;;; ---- thread signals: sceKernelSendSignal sets the thread's flag; its next wait takes it ------------------

(defun signal-wait (timeout)
  (declare (type u32 timeout))
  (let ((i *cur-thread*))
    (cond ((= (aref *thr-signaled* i) 2) (setf (aref *thr-signaled* i) 0) 0)
          ((or (= (thread-timed-out-p) 1) (timeout-now-p timeout)) +kerr-wait-timeout+)
          (t (thread-block +w-signal+ (aref *thr-uid* i) (timeout-usec timeout)) 0))))
(defvhle "sceKernelWaitSignal" :ret :u32 :args ((a :u32) (b :u32) (timeout :addr)) (signal-wait timeout))
(defvhle "sceKernelWaitSignalCB" :ret :u32 :args ((a :u32) (b :u32) (timeout :addr)) (signal-wait timeout))
(defvhle "sceKernelSendSignal" :ret :u32 :args ((uid :u32))
  (let ((i (thread-of-uid uid)))
    (if (= i +max-threads+)
        +kerr-unknown-thread+
        (progn (setf (aref *thr-signaled* i) 2) (thread-wake +w-signal+ uid) 0))))

;;; ---- the summary --------------------------------------------------------------------------------------

(defun thread-say-all ()
  (dotimes (i *thr-count*)
    (unless (= (aref *thr-state* i) +thr-free+)
      (host-write-string "kernel: thread ") (host-write-udec i) (host-write-string " ")
      (host-write-bytes (aref *thr-name* i) (cstr-len (aref *thr-name* i) 31))
      (say 0 " state " (udec (aref *thr-state* i)) " wait " (udec (aref *thr-wait-kind* i)) " "
           (hex (aref *thr-wait-obj* i) 8) " pc " (hex (if (= i *cur-thread*) (arm-pc *cpu*) (aref *thr-pc* i)) 8))))
  nil)
