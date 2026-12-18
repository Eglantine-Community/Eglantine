;;;; thread.lisp - the process's threads on the one x86-64 CPU: the scheduler and the wait interface.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A system call that waits (nt/sync.lisp) calls THREAD-BLOCK: the thread stops, its call is made
;;;; again when THREAD-WAKE names its wait or its time runs out, and the body returns at once (its
;;;; result is not used). It is the model of src/os/orbis/hle/thread.lisp:
;;;;
;;;;   (thread-current)            -> the current thread's id (TEB ClientId.UniqueThread)
;;;;   (thread-block kind obj us)  -> 1: blocked, the call is made again; 0: it cannot block (a nested
;;;;                                  guest call): the body goes on
;;;;   (thread-timed-out-p)        -> T in the call made again after the wait's US microseconds ran out
;;;;   (thread-wake kind obj)      -> every thread blocked on (KIND OBJ) runs its call again
;;;;
;;;; The kinds: +WAIT-OBJECTS+ (OBJ 0: a wait on handles; any object signalled wakes every such wait,
;;;; and each checks its own handles again), +WAIT-KEYED+ (OBJ the key), +WAIT-ALERT+ (OBJ the thread
;;;; id), +WAIT-DELAY+ (only the time). US 0 is no limit.
;;;;
;;;; The threads: +MAX-THREADS+, thread I's id 14h + 4 I, its block (TEB, TLS) +TEB-BASE+ + 10000h I,
;;;; its stack from the top of the stacks' range down (the main thread's the top 8 MiB, then 1 MiB or
;;;; its reserve each). A thread not running has its registers here (THREAD-SAVE), its FXSAVE image
;;;; (x87, XMM, MXCSR) at its block + F000h. THREAD-BLOCK only marks the thread: the switch is made after
;;;; the thunk's call ends (THREAD-SWITCH-PENDING, from THUNK-CALL), so a system call's own register
;;;; changes (syscall.lisp) are undone first. The run loop (THREAD-TICK, src/sys/win32/main.lisp)
;;;; switches every slice. When every thread waits, the host sleeps to the earliest time limit; with
;;;; none, the run stops: a deadlock.
;;;;
;;;; A new thread ([WINESRC] dlls/ntdll/unix/thread.c, NtCreateThreadEx; signal_x86_64.c,
;;;; call_init_thunk) starts as the main one: LdrInitializeThunk with a CONTEXT whose Rip is
;;;; RtlUserThreadStart, Rcx the start routine and Rdx its argument (start.lisp's START-CONTEXT).

(in-package :os.win32)

(defconstant +wait-objects+ 1)
(defconstant +wait-keyed+ 2)
(defconstant +wait-alert+ 3)
(defconstant +wait-delay+ 4)

(defconstant +max-threads+ 64)
(defconstant +thr-free+ 0)
(defconstant +thr-run+ 1)
(defconstant +thr-blocked+ 2)
(defconstant +thr-exited+ 3)
(defconstant +slice+ 200000 "instructions a thread runs before another runnable one")
(defconstant +fx-offset+ #xF000 "the FXSAVE image's offset in a thread's block")

(declaim (type (simple-array u8 (#.+max-threads+)) *thr-state* *thr-timed-out-at*)
         (type (simple-array u32 (#.+max-threads+)) *thr-suspend* *thr-wait-kind* *thr-exit*)
         (type (simple-array u64 (#.+max-threads+)) *thr-wait-obj* *thr-wake-at* *thr-rip* *thr-rflags*
               *thr-fs* *thr-gs* *thr-stack-low*)
         (type (simple-array u64 (#.(* 16 +max-threads+))) *thr-gpr*)
         (type (simple-array (unsigned-byte 128) (#.(* 16 +max-threads+))) *thr-ymmh*)
         (type u32 *thr-cur* *thr-count* *thr-current-id*)
         (type u8 *thr-timed-out* *thr-switch-pending*)
         (type u64 *thr-slice-end* *thr-stack-next*))
(defparameter *thr-state* (make-array +max-threads+ :element-type 'u8 :initial-element 0))
(defparameter *thr-timed-out-at* (make-array +max-threads+ :element-type 'u8 :initial-element 0))
(defparameter *thr-suspend* (make-array +max-threads+ :element-type 'u32 :initial-element 0))
(defparameter *thr-wait-kind* (make-array +max-threads+ :element-type 'u32 :initial-element 0))
(defparameter *thr-exit* (make-array +max-threads+ :element-type 'u32 :initial-element 0))
(defparameter *thr-wait-obj* (make-array +max-threads+ :element-type 'u64 :initial-element 0))
(defparameter *thr-wake-at* (make-array +max-threads+ :element-type 'u64 :initial-element 0))
(defparameter *thr-rip* (make-array +max-threads+ :element-type 'u64 :initial-element 0))
(defparameter *thr-rflags* (make-array +max-threads+ :element-type 'u64 :initial-element 0))
(defparameter *thr-fs* (make-array +max-threads+ :element-type 'u64 :initial-element 0))
(defparameter *thr-gs* (make-array +max-threads+ :element-type 'u64 :initial-element 0))
(defparameter *thr-stack-low* (make-array +max-threads+ :element-type 'u64 :initial-element 0))
(defparameter *thr-gpr* (make-array (* 16 +max-threads+) :element-type 'u64 :initial-element 0))
(defparameter *thr-ymmh* (make-array (* 16 +max-threads+) :element-type '(unsigned-byte 128) :initial-element 0))
(defparameter *thr-cur* 0)
(defparameter *thr-count* 1)
(defparameter *thr-current-id* #x14)
(defparameter *thr-timed-out* 0)
(defparameter *thr-switch-pending* 0)
(defparameter *thr-slice-end* 0)
(defparameter *thr-stack-next* 0)

(defun w32-usec ()
  "the host's monotonic clock in microseconds (core's host-dev-now-ns; the run package's clock loads after
   this area)"
  (floor (host-dev-now-ns) 1000))

(defun thread-reset ()
  (dotimes (i +max-threads+)
    (setf (aref *thr-state* i) +thr-free+ (aref *thr-suspend* i) 0 (aref *thr-wake-at* i) 0
          (aref *thr-timed-out-at* i) 0 (aref *thr-exit* i) 0))
  (setf (aref *thr-state* 0) +thr-run+ (aref *thr-stack-low* 0) (- +stack-end+ +main-stack-size+))
  (setq *thr-cur* 0 *thr-count* 1 *thr-current-id* #x14 *thr-timed-out* 0 *thr-switch-pending* 0
        *thr-slice-end* +slice+ *thr-stack-next* (- +stack-end+ +main-stack-size+))
  nil)

(defun thread-id-of (i) (declare (type u32 i)) (+ #x14 (* 4 i)))
(defun thread-index-of (tid)
  "the index of the thread TID, +MAX-THREADS+ when none"
  (declare (type u64 tid))
  (let ((i (floor (- tid #x14) 4)))
    (if (and (>= tid #x14) (= (logand tid 3) 0) (< i *thr-count*) (/= (aref *thr-state* i) +thr-free+))
        (wrap 32 i)
        +max-threads+)))
(defun thread-teb (i) (declare (type u32 i)) (+ +teb-base+ (* +teb-block+ i)))

(defun thread-current () "the current thread's id" *thr-current-id*)
(defun thread-timed-out-p () "the call is made again after its wait's time ran out" (= *thr-timed-out* 1))

;;; ---- the registers of a thread not running ---------------------------------------------------------

(defun thread-save (i)
  (declare (type u32 i))
  (let ((c *cpu*))
    (dotimes (r 16)
      (setf (aref *thr-gpr* (+ (* i 16) r)) (aref (isa.x86:x86-gprs c) r)
            (aref *thr-ymmh* (+ (* i 16) r)) (aref (isa.x86:x86-ymmh c) r)))
    (isa.x86::x87-fxsave c (+ (thread-teb i) +fx-offset+))
    (setf (aref *thr-rip* i) (isa.x86:x86-rip c) (aref *thr-rflags* i) (isa.x86:x86-rflags c)
          (aref *thr-fs* i) (isa.x86:x86-fsbase c) (aref *thr-gs* i) (isa.x86:x86-gsbase c))
    nil))

(defun thread-load (i)
  (declare (type u32 i))
  (let ((c *cpu*))
    (dotimes (r 16)
      (setf (aref (isa.x86:x86-gprs c) r) (aref *thr-gpr* (+ (* i 16) r))
            (aref (isa.x86:x86-ymmh c) r) (aref *thr-ymmh* (+ (* i 16) r))))
    (isa.x86::x87-fxrstor c (+ (thread-teb i) +fx-offset+))
    (setf (isa.x86:x86-rip c) (aref *thr-rip* i) (isa.x86:x86-rflags c) (aref *thr-rflags* i)
          (isa.x86:x86-fsbase c) (aref *thr-fs* i) (isa.x86:x86-gsbase c) (aref *thr-gs* i))
    nil))

;;; ---- the scheduler ---------------------------------------------------------------------------------------

(defun thread-runnable-p (i)
  (declare (type u32 i))
  (and (= (aref *thr-state* i) +thr-run+) (= (aref *thr-suspend* i) 0)))

(defun thread-wake-due ()
  "the blocked threads whose time ran out made runnable, their call to see THREAD-TIMED-OUT-P"
  (let ((now (w32-usec)))
    (dotimes (i *thr-count*)
      (when (and (= (aref *thr-state* i) +thr-blocked+) (/= (aref *thr-wake-at* i) 0) (>= now (aref *thr-wake-at* i)))
        (setf (aref *thr-state* i) +thr-run+ (aref *thr-wake-at* i) 0 (aref *thr-timed-out-at* i) 1))))
  nil)

(defun thread-next ()
  "the next runnable thread after the current one (the current one last), +MAX-THREADS+ when none"
  (let ((r +max-threads+))
    (declare (type u32 r))
    (dotimes (k *thr-count*)
      (let ((i (mod (+ *thr-cur* 1 k) *thr-count*)))
        (when (and (= r +max-threads+) (thread-runnable-p (wrap 32 i))) (setq r (wrap 32 i)))))
    r))

(defun thread-earliest-wake ()
  "the earliest time limit of a blocked thread, 0 when none has one"
  (let ((t0 0))
    (declare (type u64 t0))
    (dotimes (i *thr-count*)
      (when (and (= (aref *thr-state* i) +thr-blocked+) (/= (aref *thr-wake-at* i) 0)
                 (or (= t0 0) (< (aref *thr-wake-at* i) t0)))
        (setq t0 (aref *thr-wake-at* i))))
    t0))

(defun thread-switch ()
  "run the next runnable thread in place of the current one; when every thread waits, sleep to the
   earliest time limit; with none, stop: a deadlock"
  (setq *thr-switch-pending* 0)
  (thread-wake-due)
  (let ((n (thread-next)))
    (loop while (and (= n +max-threads+) (/= (thread-earliest-wake) 0))
          do (let ((now (w32-usec)) (at (thread-earliest-wake)))
               ;; core has no host sleep: the loop spins to the time limit *(a gap)*
               (declare (ignorable now at))
               (thread-wake-due)
               (setq n (thread-next))))
    (if (= n +max-threads+)
        (progn
          (say 0 "win32: every thread waits, with no time limit: a deadlock")
          (dotimes (i *thr-count*)
            (when (= (aref *thr-state* i) +thr-blocked+)
              (say 0 "win32: thread " (hex (thread-id-of (wrap 32 i)) 1) " waits (" (udec (aref *thr-wait-kind* i)) " "
                   (hex (aref *thr-wait-obj* i) 1) ") from " (hex (mem-read 64 (aref *thr-gpr* (+ (* i 16) 4)) :le) 1))))
          (setq *cpu-stopped* 1 *exit-code* 1))
        (progn
          (unless (= n *thr-cur*)
            (thread-save *thr-cur*)
            (setq *thr-cur* n *thr-current-id* (thread-id-of n))
            (thread-load n))
          (setq *thr-timed-out* (aref *thr-timed-out-at* n))
          (setf (aref *thr-timed-out-at* n) 0))))
  (setq *thr-slice-end* (wrap 64 (+ *cpu-insns* +slice+)))
  nil)

(defun thread-switch-pending ()
  "after a thunk's call: the switch THREAD-BLOCK asked for"
  (when (and (= *thr-switch-pending* 1) (= *cpu-stopped* 0)) (thread-switch))
  nil)

(defun thread-tick ()
  "the run loop's hook: at the end of a slice, the next runnable thread"
  (when (and (= *cpu-nested* 0) (= *cpu-stopped* 0) (>= *cpu-insns* *thr-slice-end*))
    (thread-wake-due)
    (if (/= (thread-next) *thr-cur*)
        (thread-switch)
        (setq *thr-slice-end* (wrap 64 (+ *cpu-insns* +slice+)))))
  nil)

(defun thread-block (kind obj usec)
  "block the current thread on (KIND OBJ) for at most USEC microseconds (0: no limit) -> 1 blocked, 0 not"
  (declare (type u32 kind) (type u64 obj usec))
  (if (/= *cpu-nested* 0)
      0
      (let ((i *thr-cur*))
        (setf (aref *thr-state* i) +thr-blocked+ (aref *thr-wait-kind* i) kind (aref *thr-wait-obj* i) obj
              (aref *thr-wake-at* i) (if (= usec 0) 0 (wrap 64 (+ (w32-usec) usec))))
        (setq *cpu-rip-set* 1 *thr-switch-pending* 1 *thr-timed-out* 0)
        1)))

(defun thread-wake (kind obj)
  "every thread blocked on (KIND OBJ) makes its call again"
  (declare (type u32 kind) (type u64 obj))
  (dotimes (i *thr-count*)
    (when (and (= (aref *thr-state* i) +thr-blocked+) (= (aref *thr-wait-kind* i) kind) (= (aref *thr-wait-obj* i) obj))
      (setf (aref *thr-state* i) +thr-run+ (aref *thr-wake-at* i) 0 (aref *thr-timed-out-at* i) 0)))
  nil)

(defun thread-exit (i code)
  "thread I ended with CODE; the process ends when it was the last"
  (declare (type u32 i code))
  (setf (aref *thr-state* i) +thr-exited+ (aref *thr-exit* i) code)
  (thread-wake +wait-objects+ 0)
  (let ((live 0))
    (declare (type u32 live))
    (dotimes (k *thr-count*) (when (/= (aref *thr-state* k) +thr-exited+) (setq live (+ live 1))))
    (if (= live 0)
        (w32-exit code)
        (when (= i *thr-cur*)
          (setq *cpu-rip-set* 1 *thr-switch-pending* 1))))
  nil)
