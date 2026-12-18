;;;; sync.lisp - the waits on the kernel objects (events, semaphores, mutexes, threads) and the TLS slots.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A thread that waits (the wait kind +XWAIT-OBJECT+, on the machinery of src/core/sched) has its list of handle
;;;; indexes (*XS-WLIST*, +XS-MAX-WAIT+ a thread, the handle table's indexes, handle.lisp) and whether it waits for
;;;; all of them (*XS-WALL*). The objects are re-examined after each change of one (XS-REEVALUATE): the waiter that
;;;; blocked first and whose objects now satisfy its wait takes them, and is woken with its result (WAIT_OBJECT_0 + the
;;;; position of the object it took, for "all" 0). Until none does. A thread object is signaled when its thread exits.
;;;;
;;;; The objects' rules (Win32, [MSDOCS-EVENTS] [MSDOCS-SEMAPHORES] [MSDOCS-MUTEXES] [MSDOCS-WAITFORMULTIPLEOBJECTS]):
;;;;   an event is signaled by SetEvent; a manual-reset event stays signaled until ResetEvent, an auto-reset one is
;;;;   taken by one waiter (the first); a semaphore's count is taken by one unit a waiter; a mutex is owned by the
;;;;   thread that takes it (a recursive take counts), and a release by the owner hands it to the first waiter.
;;;;
;;;; TLS (TlsAlloc and friends): 64 indexes ([MSDOCS-TLSALLOC]), a value per index and thread (*TLS-VAL*): zero for a
;;;; new thread and for a freed index, the value a thread set otherwise.
;;;;
;;;; Not done: named objects (the body refuses a name), abandoned mutexes (a thread that exits holding one keeps it),
;;;; the alertable waits' APCs (no APC is queued: an alertable wait is an ordinary one).

(in-package :os.xbox)

(defconstant +xwait-object+ 2)                   ; the wait kind of a wait on handles (nonzero: WAIT-NONE is 0)
(defconstant +xs-max-wait+ 64)                   ; MAXIMUM_WAIT_OBJECTS
(defconstant +tls-count+ 64)                     ; TLS_MINIMUM_AVAILABLE
(defconstant +wait-failed+ #xFFFFFFFF)
(defconstant +error-too-many-posts+ 298)
(defconstant +error-not-owner+ 288)

(declaim (type (simple-array (unsigned-byte 8) (256)) *xs-wcount* *xs-wall*)
         (type (simple-array (unsigned-byte 8) (64)) *tls-used*)
         (type (simple-array (unsigned-byte 32) (16384)) *xs-wlist*)
         (type (simple-array (unsigned-byte 64) (16384)) *tls-val*))
(defparameter *xs-wcount* (make-array 256 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *xs-wall* (make-array 256 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *xs-wlist* (make-array 16384 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *tls-used* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *tls-val* (make-array 16384 :element-type '(unsigned-byte 64) :initial-element 0))

(defun xs-ready-p (slot idx)
  "T when thread SLOT could take the object of handle index IDX now"
  (declare (type (unsigned-byte 32) slot) (type (unsigned-byte 32) idx))
  (let ((k (aref *hk-kind* idx)))
    (cond ((= k +hk-event+) (= (aref *ob-a* idx) 1))
          ((= k +hk-semaphore+) (> (aref *ob-a* idx) 0))
          ((= k +hk-mutex+) (or (= (aref *ob-a* idx) 0) (= (aref *ob-a* idx) (+ slot 1))))
          ((= k +hk-thread+) (= (aref *xt-exited* (aref *hk-obj* idx)) 1))
          (t nil))))

(defun xs-take (slot idx)
  "thread SLOT takes the object of handle index IDX (it was ready)"
  (declare (type (unsigned-byte 32) slot) (type (unsigned-byte 32) idx))
  (let ((k (aref *hk-kind* idx)))
    (cond ((= k +hk-event+) (when (= (aref *ob-b* idx) 0) (setf (aref *ob-a* idx) 0)))
          ((= k +hk-semaphore+) (setf (aref *ob-a* idx) (- (aref *ob-a* idx) 1)))
          ((= k +hk-mutex+) (setf (aref *ob-a* idx) (+ slot 1) (aref *ob-b* idx) (+ (aref *ob-b* idx) 1)))
          (t nil))
    nil))

(defun xs-pick (slot)
  "the result SLOT's wait would have now, without taking anything: WAIT_OBJECT_0 + the first object ready (any),
   0 when all are ready (all), -1 when it has to wait"
  (declare (type (unsigned-byte 32) slot))
  (let ((n (aref *xs-wcount* slot)) (base (* slot +xs-max-wait+)) (r -1))
    (declare (type (signed-byte 32) r))
    (if (= (aref *xs-wall* slot) 1)
        (progn
          (dotimes (j n)
            (unless (xs-ready-p slot (aref *xs-wlist* (+ base j))) (return-from xs-pick -1)))
          0)
        (progn
          (dotimes (j n)
            (when (and (< r 0) (xs-ready-p slot (aref *xs-wlist* (+ base j)))) (setq r j)))
          r))))

(defun xs-consume (slot p)
  "thread SLOT takes what its wait of result P (xs-pick) took: every object when it waits for all"
  (declare (type (unsigned-byte 32) slot) (type (signed-byte 32) p))
  (let ((base (* slot +xs-max-wait+)))
    (if (= (aref *xs-wall* slot) 1)
        (dotimes (j (aref *xs-wcount* slot)) (xs-take slot (aref *xs-wlist* (+ base j))))
        (xs-take slot (aref *xs-wlist* (+ base p))))
    nil))

;; the waiter that blocked first and whose objects are ready now takes them and wakes -> 1, or 0 when none is
(defun xs-wake-one ()
  (let ((best thread-max) (pick -1))
    (declare (type (unsigned-byte 32) best) (type (signed-byte 32) pick))
    (dotimes (i thread-max)
      (when (and (= (aref *thr-state* i) thread-waiting) (= (aref *thr-wait* i) +xwait-object+)
                 (or (= best thread-max) (< (aref *thr-seq* i) (aref *thr-seq* best))))
        (let ((p (xs-pick i)))
          (when (>= p 0)
            (setq best i pick p)))))
    (if (= best thread-max)
        0
        (progn (xs-consume best pick)
               (sched-wake best pick)
               1))))

(defun xs-reevaluate ()
  "an object changed: the waiters whose waits now end are woken, the first to block first, until none does"
  (loop while (= (xs-wake-one) 1))
  (xw-check-all)                          ; the registrations of XTaskQueueRegisterWaiter (xwait.lisp)
  nil)

(defun xs-set-entry (slot j h)
  "waiter SLOT's entry J is handle H -> 1, or 0 when H is not a waitable handle"
  (declare (type (unsigned-byte 32) slot j) (type (unsigned-byte 64) h))
  (let ((k (handle-kind h)))
    (if (or (= k +hk-event+) (= k +hk-semaphore+) (= k +hk-mutex+) (= k +hk-thread+))
        (progn (setf (aref *xs-wlist* (+ (* slot +xs-max-wait+) j)) (handle-index h)) 1)
        0)))

(defun xs-wait-now (slot n all ms)
  "the wait of SLOT on its N entries (xs-set-entry), ALL or ANY, for MS milliseconds (0xFFFFFFFF forever): the
   result now when it ends, else the thread blocks and its result comes with the wake -> the result (0 when it blocks)"
  (declare (type (unsigned-byte 32) slot n all ms))
  (setf (aref *xs-wcount* slot) n (aref *xs-wall* slot) all)
  (let ((p (xs-pick slot)))
    (declare (type (signed-byte 32) p))
    (cond ((>= p 0) (xs-consume slot p) p)
          ((= ms 0) +wait-timeout+)
          (t (sched-block slot +xwait-object+ 0 (if (= ms #xFFFFFFFF) 0 (* ms 1000)))
             0))))

;;; ---- TLS ------------------------------------------------------------------------------------

(defun xs-tls-reset (slot)
  "a thread's TLS values are zero (a new thread)"
  (declare (type (unsigned-byte 32) slot))
  (dotimes (i +tls-count+) (setf (aref *tls-val* (+ (* slot +tls-count+) i)) 0))
  nil)

(defun xs-tls-alloc ()
  "an unused TLS index with zero values, or 0xFFFFFFFF when all are used"
  (dotimes (i +tls-count+ #xFFFFFFFF)
    (when (= (aref *tls-used* i) 0)
      (setf (aref *tls-used* i) 1)
      (dotimes (s thread-max) (setf (aref *tls-val* (+ (* s +tls-count+) i)) 0))
      (return i))))

(defun xs-tls-free (i)
  "TLS index I is free again -> T, or NIL when it is not in use"
  (declare (type (unsigned-byte 64) i))
  (if (and (< i +tls-count+) (= (aref *tls-used* i) 1))
      (progn (setf (aref *tls-used* i) 0)
             (dotimes (s thread-max) (setf (aref *tls-val* (+ (* s +tls-count+) i)) 0))
             t)
      nil))

(defun xs-tls-set (i v)
  "the running thread's value of TLS index I is V -> T, or NIL when I is not in use"
  (declare (type (unsigned-byte 64) i v))
  (if (and (< i +tls-count+) (= (aref *tls-used* i) 1))
      (progn (setf (aref *tls-val* (+ (* *thr-current* +tls-count+) i)) v) t)
      nil))

(defun xs-tls-live-p (i)
  "T when TLS index I is in use"
  (declare (type (unsigned-byte 64) i))
  (and (< i +tls-count+) (= (aref *tls-used* i) 1)))

(defun xs-tls-get (i)
  "the running thread's value of TLS index I (0 when I is not in use: see XS-TLS-LIVE-P)"
  (declare (type (unsigned-byte 64) i))
  (if (xs-tls-live-p i)
      (aref *tls-val* (+ (* *thr-current* +tls-count+) i))
      0))
