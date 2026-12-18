;;;; thread.lisp - the process's threads on the one x86-64 CPU: the interface a wait uses.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A system call that waits (nt/sync.lisp) calls THREAD-BLOCK: the thread stops, its call is made
;;;; again when THREAD-WAKE names its wait or its time runs out, and the body returns at once (its
;;;; result is not used). It is the model of src/os/orbis/hle/thread.lisp:
;;;;
;;;;   (thread-current)            -> the current thread's id (TEB ClientId.UniqueThread)
;;;;   (thread-block kind obj us)  -> 1: blocked, the call is made again; 0: it cannot block (a nested
;;;;                                  guest call, or no other thread can run): the body goes on
;;;;   (thread-timed-out-p)        -> T in the call made again after the wait's US microseconds ran out
;;;;   (thread-wake kind obj)      -> every thread blocked on (KIND OBJ) runs its call again
;;;;
;;;; The kinds: +WAIT-OBJECTS+ (OBJ 0: a wait on handles; any object signalled wakes every such wait,
;;;; and each checks its own handles again), +WAIT-KEYED+ (OBJ the key), +WAIT-ALERT+ (OBJ the thread
;;;; id), +WAIT-DELAY+ (only the time). US 0 is no limit.
;;;;
;;;; Not yet: a second thread (NtCreateThreadEx). With one thread THREAD-BLOCK gives 0.

(in-package :os.win32)

(defconstant +wait-objects+ 1)
(defconstant +wait-keyed+ 2)
(defconstant +wait-alert+ 3)
(defconstant +wait-delay+ 4)

(declaim (type u32 *thr-current-id*) (type u8 *thr-timed-out*))
(defparameter *thr-current-id* #x14)
(defparameter *thr-timed-out* 0)

(defun thread-current () "the current thread's id" *thr-current-id*)

(defun thread-block (kind obj usec)
  "block the current thread on (KIND OBJ) for at most USEC microseconds (0: no limit) -> 1 blocked, 0 not"
  (declare (type u32 kind) (type u64 obj usec) (ignorable kind obj usec))
  0)

(defun thread-timed-out-p () "the call is made again after its wait's time ran out" (= *thr-timed-out* 1))

(defun thread-wake (kind obj)
  "every thread blocked on (KIND OBJ) makes its call again"
  (declare (type u32 kind) (type u64 obj) (ignorable kind obj))
  nil)
