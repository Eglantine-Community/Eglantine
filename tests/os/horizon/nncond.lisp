;;;; nncond.lisp - the C++ library's mutexes and condition variable (src/os/horizon/nn/condvar.lisp) by address.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Two threads use a std::mutex and a std::condition_variable whose guest bytes hold the SDK's own state, a 1 in
;;;; their first word as an inlined constructor leaves it on SDKs whose mutex starts initialised. That word names
;;;; no thread; the hooks keep the mutex in their table and never read or write the object's bytes:
;;;;   1. thread 1 locks: it holds the mutex; thread 2's lock waits for it, and thread 1 runs at thread 2's
;;;;      better priority;
;;;;   2. thread 1 waits on the condition variable: the mutex goes to thread 2, thread 1 waits on the variable,
;;;;      at its own priority again;
;;;;   3. thread 2 notifies: thread 1 waits for the mutex thread 2 holds; thread 2's unlock hands it to thread 1;
;;;;   4. a recursive mutex held three times, freed by three unlocks; a try_lock of a std::mutex its owner holds
;;;;      fails;
;;;;   5. pthread_cond_timedwait past its deadline on a held mutex: ETIMEDOUT, the mutex still held, then a
;;;;      pthread_cond_wait on a mutex not in the table runs the function's own code;
;;;;   6. mutexes whose addresses share their first entry, locked and freed out of order: each found where it is.
(in-package :os.horizon.nn)

(defun check-eq (what got want)
  (format t "~A: ~:[FAIL (~S /= ~S)~;ok~]~%" what (equal got want) got want))

(defun owner-of (m)
  "the slot holding the mutex at M, or NIL when it is free"
  (let ((i (cvm-find m))) (if (< i cvm-max) (aref *cvm-owner* i) nil)))

(defun depth-of (m)
  (let ((i (cvm-find m))) (if (< i cvm-max) (aref *cvm-depth* i) 0)))

(defun words-of (a n)
  (loop for k below n collect (wr32 (+ a (* 4 k)))))

(kernel-reset)
(hook-install)
(os.horizon.kernel::vm-boot +code-base+)
(setq *thr-current* 0)
(let* ((s1 (os.horizon.kernel::thread-new #x08000000 0 #x07000000 44 0))
       (s2 (os.horizon.kernel::thread-new #x08000000 0 #x07010000 30 0))
       (c1 (aref *k-cpu* s1)) (c2 (aref *k-cpu* s2))
       (m #x06200000) (cv #x06200040) (lk #x06200080) (rm #x062000C0)
       (sdk (list 1 0 0 0 0 0 0 0)))
  (setf (aref *thr-state* s1) thread-ready (aref *thr-state* s2) thread-ready)
  ;; the SDK's state in both objects: a 1 in the first word
  (loop for k below 8 do (ww32 (+ m (* 4 k)) (nth k sdk)) (ww32 (+ cv (* 4 k)) (nth k sdk)))
  (ww64 lk m) (ww64 (+ lk 8) 1)                       ; a unique_lock<mutex>: the mutex, owned
  ;; 1. lock, then a contended lock
  (setq *thr-current* s1)
  (hk/sync-mutex-lock c1 m)
  (check-eq "thread 1 holds the mutex whose first word is 1" (owner-of m) s1)
  (setq *thr-current* s2)
  (hk/sync-mutex-lock c2 m)
  (check-eq "thread 2 waits for it" (list (aref *thr-state* s2) (aref *thr-wait* s2)) (list thread-waiting wait-lock))
  (check-eq "thread 1 runs at thread 2's priority" (aref *thr-prio* s1) 30)
  ;; 2. thread 1 waits on the condition variable: the mutex goes to thread 2
  (setq *thr-current* s1)
  (hk/sync-cond-wait c1 cv lk)
  (check-eq "thread 1 waits on the condition variable" (aref *thr-wait* s1) wait-cv)
  (check-eq "the mutex handed to thread 2, which runs" (list (owner-of m) (aref *thr-state* s2)) (list s2 thread-ready))
  (check-eq "thread 1 at its own priority again" (aref *thr-prio* s1) 44)
  ;; 3. thread 2 notifies, then unlocks
  (setq *thr-current* s2)
  (hk/sync-cond-notify-one c2 cv)
  (check-eq "thread 1 woken, waits for the mutex thread 2 holds" (aref *thr-wait* s1) wait-lock)
  (hk/sync-mutex-unlock c2 m)
  (check-eq "the unlock hands it to thread 1, which runs" (list (owner-of m) (aref *thr-state* s1))
            (list s1 thread-ready))
  (setq *thr-current* s1)
  (hk/sync-mutex-unlock c1 m)
  (check-eq "free after thread 1's unlock" (owner-of m) nil)
  (check-eq "the guest objects' bytes are the SDK's still" (list (words-of m 8) (words-of cv 8)) (list sdk sdk))
  ;; 4. a recursive mutex, and a try_lock of a held std::mutex
  (loop for k below 8 do (ww32 (+ rm (* 4 k)) (nth k sdk)))
  (hk/sync-recursive-init c1 rm)
  (hk/sync-recursive-lock c1 rm)
  (hk/sync-recursive-lock c1 rm)
  (check-eq "recursive: try_lock by its owner" (hk/sync-recursive-try-lock c1 rm) 1)
  (check-eq "  held three times" (depth-of rm) 3)
  (setq *thr-current* s2)
  (check-eq "  try_lock by another thread fails" (hk/sync-recursive-try-lock c2 rm) 0)
  (setq *thr-current* s1)
  (hk/sync-recursive-unlock c1 rm)
  (hk/sync-recursive-unlock c1 rm)
  (check-eq "  held once after two unlocks" (list (owner-of rm) (depth-of rm)) (list s1 1))
  (hk/sync-recursive-unlock c1 rm)
  (check-eq "  free after the third" (owner-of rm) nil)
  (hk/sync-mutex-lock c1 m)
  (check-eq "std::mutex: try_lock by its owner fails" (hk/sync-mutex-try-lock c1 m) 0)
  ;; 5. pthread_cond_timedwait past its deadline: ETIMEDOUT at once, the mutex held
  (let ((ts #x06200100))
    (ww64 ts 0) (ww64 (+ ts 8) 0)
    (check-eq "pthread_cond_timedwait past its deadline: ETIMEDOUT" (hk/sync-pthread-cond-timedwait c1 cv m ts)
              +guest-etimedout+)
    (check-eq "  the mutex still thread 1's" (owner-of m) s1))
  (hk/sync-mutex-unlock c1 m)
  (check-eq "pthread_cond_wait on a mutex not in the table: the function's own code (here none: 0)"
            (list (hk/sync-pthread-cond-wait c1 cv m) (aref *thr-wait* s1)) (list 0 wait-none))
  ;; 6. three mutexes with one first entry: locked, the middle one freed, the others found
  (let* ((home (cvm-home #x06300000))
         (same (loop for a from #x06300000 by 8 repeat 2000000
                     when (= (cvm-home a) home) collect a into r
                     until (>= (length r) 3)
                     finally (return r))))
    (check-eq "three addresses with one first entry" (length same) 3)
    (dolist (a same) (hk/sync-mutex-lock c1 a))
    (hk/sync-mutex-unlock c1 (second same))
    (check-eq "  after the middle one's unlock, the others held, it free"
              (mapcar #'owner-of same) (list s1 nil s1))
    (hk/sync-mutex-unlock c1 (first same))
    (hk/sync-mutex-unlock c1 (third same))
    (check-eq "  all free" (mapcar #'owner-of same) (list nil nil nil))))
