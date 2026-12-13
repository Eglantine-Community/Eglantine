;;;; kpthr.lisp - libkernel's POSIX thread calls by the PS5's second names: barriers, spin locks, the rest.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The calls give the errno itself (0 done). A barrier is a block (the count at 0, those arrived at 4,
;;;; the generation at 8, named at 12) its pointer stands for; its last arrival goes on with
;;;; PTHREAD_BARRIER_SERIAL_THREAD (-1), wakes the others (0). A barrier attribute keeps
;;;; process-shared (PRIVATE only). A spin lock is a block of its owner (thread + 1); one held by
;;;; another thread blocks the caller until it is free, held by the caller already is EDEADLK.
;;;; A relative time lock (the _np forms) waits as long as it takes, as thread.lisp's timed ones.
;;;; pthread_atfork keeps nothing: no process forks. pthread_getname_np gives the thread's name
;;;; (thread.lisp's). The concurrency level is a number kept. As [ANYPS5]
;;;; core/libs/prx/libkernel/Pthread/Posix (Barrier.cpp, Spinlock.cpp, Attr.cpp, Thread.cpp, Atfork.cpp)
;;;; and Pthread/src/Thread.cpp (the cleanup handlers).

(in-package :os.orbis)

(defconstant +wait-spin+ 22)
(defconstant +wait-barrier+ 23)

(defun pt-obj (p) (declare (type u64 p)) (if (= p 0) 0 (mem-read 64 p :le)))
(defun pt-block (p size)
  "a new zeroed block of SIZE at *P -> 0, EINVAL for no P, ENOMEM"
  (declare (type u64 p size))
  (if (= p 0)
      22
      (let ((b (heap-alloc size 16)))
        (if (= b 0) 12 (progn (guest-zero (wrap 32 b) size) (mem-write 64 p b :le) 0)))))
(defun pt-unblock (p)
  "free the block at *P -> 0, EINVAL when there is none"
  (declare (type u64 p))
  (let ((b (pt-obj p))) (if (= b 0) 22 (progn (mem-write 64 p 0 :le) (heap-free b) 0))))

;;; ---- barriers -----------------------------------------------------------------------------------

(defhle "libkernel" "pthread_barrierattr_init" :ret :u64 :args ((a :u64)) (pt-block a 16))
(defhle "libkernel" "pthread_barrierattr_destroy" :ret :u64 :args ((a :u64)) (pt-unblock a))
(defhle "libkernel" "pthread_barrierattr_getpshared" :ret :u64 :args ((a :u64) (out :u64))
  (let ((o (pt-obj a))) (cond ((= o 0) 22) ((= out 0) 22) (t (mem-write 32 out 0 :le) 0))))
(defhle "libkernel" "pthread_barrierattr_setpshared" :ret :u64 :args ((a :u64) (v :u64))
  (let ((o (pt-obj a))) (cond ((= o 0) 22) ((/= (wrap 32 v) 0) 22) (t 0))))
;; (*barrier *attr count)
(defhle "libkernel" "pthread_barrier_init" :ret :u64 :args ((b :u64) (a :u64) (n :u64))
  (cond ((or (= b 0) (= (wrap 32 n) 0) (> (wrap 32 n) #x7FFFFFFF)) 22)
        (t (let ((e (pt-block b 16))) (when (= e 0) (mem-write 32 (pt-obj b) (wrap 32 n) :le)) e))))
(defhle "libkernel" "pthread_barrier_wait" :ret :u64 :args ((b :u64))
  (let ((o (pt-obj b)))
    (cond ((= o 0) 22)
          ((= (thread-phase) 1) (set-thread-phase 0) 0)
          (t (let ((n (+ 1 (mem-read 32 (+ o 4) :le))))
               (if (>= n (mem-read 32 o :le))
                   (progn (mem-write 32 (+ o 4) 0 :le) (mem-write 32 (+ o 8) (wrap 32 (+ 1 (mem-read 32 (+ o 8) :le))) :le)
                          (thread-wake +wait-barrier+ o)
                          #xFFFFFFFF)
                   (progn (mem-write 32 (+ o 4) n :le)
                          (set-thread-phase 1)
                          (when (= (thread-block +wait-barrier+ o 0) 0) (set-thread-phase 0))
                          0)))))))
(defhle "libkernel" "pthread_barrier_destroy" :ret :u64 :args ((b :u64))
  (let ((o (pt-obj b))) (cond ((= o 0) 22) ((/= (mem-read 32 (+ o 4) :le) 0) 16) (t (pt-unblock b)))))
;; a name once: again EAGAIN, a NULL name EINVAL
(defhle "libkernel" "pthread_barrier_setname_np" :ret :u64 :args ((b :u64) (name :u64))
  (let ((o (pt-obj b)))
    (cond ((= o 0) 22) ((/= (mem-read 32 (+ o 12) :le) 0) 35) ((= name 0) 22)
          (t (mem-write 32 (+ o 12) 1 :le) 0))))

;;; ---- spin locks ---------------------------------------------------------------------------------

(defhle "libkernel" "pthread_spin_init" :ret :u64 :args ((l :u64) (pshared :u64)) (if (/= (wrap 32 pshared) 0) 22 (pt-block l 16)))
(defhle "libkernel" "pthread_spin_destroy" :ret :u64 :args ((l :u64))
  (let ((o (pt-obj l))) (cond ((= o 0) 22) ((/= (mem-read 32 o :le) 0) 16) (t (pt-unblock l)))))
(defun spin-take (l try)
  (declare (type u64 l try))
  (let ((o (pt-obj l)) (me (+ *cur-thread* 1)))
    (cond ((= o 0) 22)
          ((= (mem-read 32 o :le) 0) (mem-write 32 o me :le) 0)
          ((= try 1) 16)
          ((= (mem-read 32 o :le) me) 11)
          ((= (thread-block +wait-spin+ o 0) 1) 0)
          (t 16))))
(defhle "libkernel" "pthread_spin_trylock" :ret :u64 :args ((l :u64)) (spin-take l 1))
(defhle "libkernel" "pthread_spin_lock" :ret :u64 :args ((l :u64)) (spin-take l 0))
(defhle "libkernel" "pthread_spin_unlock" :ret :u64 :args ((l :u64))
  (let ((o (pt-obj l)))
    (cond ((= o 0) 22)
          ((/= (mem-read 32 o :le) (+ *cur-thread* 1)) 1)
          (t (mem-write 32 o 0 :le) (thread-wake-one +wait-spin+ o) 0))))

;;; ---- the rest -----------------------------------------------------------------------------------

(defhle "libkernel" "pthread_attr_getscope" :ret :u64 :args ((a :u64) (out :u64)) (pt-attr-getscope a out))
(defhle "libkernel" "pthread_attr_setscope" :ret :u64 :args ((a :u64) (v :u64)) (pt-attr-setscope a v))
(defhle "libkernel" "pthread_attr_setsolosched_np" :ret :u64 :args ((a :u64) (v :u64)) (pt-field-set a 48 v t))
(defhle "libkernel" "pthread_atfork" :ret :u64 :args ((prepare :u64) (parent :u64) (child :u64)) 0)
(defhle "libkernel" "pthread_getconcurrency" :ret :u64 :args () *pt-concurrency*)
(defhle "libkernel" "pthread_setconcurrency" :ret :u64 :args ((n :u64))
  (if (logbitp 31 n) 22 (progn (setq *pt-concurrency* (wrap 32 n)) 0)))
(defhle "libkernel" "pthread_getcpuclockid" :ret :u64 :args ((h :u64) (out :u64)) (pt-cpuclockid h out))
(defhle "libkernel" "pthread_getname_np" :ret :u64 :args ((h :u64) (out :u64))
  (cond ((= h 0) 3) ((= out 0) 14) ((= (pt-thread h) +max-threads+) 3)
        (t (let ((i (pt-thread h)))
             (dotimes (k 32) (mem-write 8 (+ out k) (aref *thr-name* (+ (* i 32) k))))
             0))))
(defhle "libkernel" "pthread_kill" :ret :u64 :args ((h :u64) (sig :u64)) (pt-kill h sig))
(defhle "libkernel" "pthread_timedjoin_np" :ret :u64 :args ((h :u64) (out :u64) (ts :u64)) (pt-timedjoin h out ts))
(defhle "libkernel" "pthread_mutexattr_getkind_np" :ret :u64 :args ((o :u64)) (pt-mutexattr-getkind o))
(defhle "libkernel" "pthread_mutex_reltimedlock_np" :ret :u64 :args ((m :u64) (usec :u64)) (mutex-lock m 0))
(defhle "libkernel" "pthread_rwlock_reltimedrdlock_np" :ret :u64 :args ((l :u64) (usec :u64)) (rwlock-lock l 0 0))
(defhle "libkernel" "pthread_rwlock_reltimedwrlock_np" :ret :u64 :args ((l :u64) (usec :u64)) (rwlock-lock l 1 0))
(defhle "libkernel" "pthread_rwlock_setname_np" :ret :u64 :args ((l :u64) (name :u64)) 0)
;; (routine arg *info): the caller's block; pthread_cleanup_push's own on the heap
(defhle "libkernel" "__pthread_cleanup_push_imp" :ret :u64 :args ((routine :u64) (arg :u64) (info :u64)) (pt-cleanup-push routine arg info 0))
(defhle "libkernel" "__pthread_cleanup_pop_imp" :ret :u64 :args ((execute :u64)) (pt-cleanup-pop execute))
(defhle "libkernel" "pthread_cleanup_push" :ret :u64 :args ((routine :u64) (arg :u64))
  (let ((b (heap-alloc 32 16))) (pt-cleanup-push routine arg b 1)))
(defhle "libkernel" "pthread_cleanup_pop" :ret :u64 :args ((execute :u64)) (pt-cleanup-pop execute))

