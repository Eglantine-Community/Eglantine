;;;; xwait.lisp - XTaskQueueRegisterWaiter and XTaskQueueUnregisterWaiter: a signaled handle queues a callback on a port.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A registration is (queue, port, handle, context, callback) and stays until XTaskQueueUnregisterWaiter gives its
;;;; token. The token is the registration's number + 1 (1 to 63). The handle must be an event, a semaphore or a thread
;;;; (a mutex is refused: E_NOT_SUPPORTED). A registration fires when its handle becomes ready (an event or a
;;;; semaphore that was not, a thread that exited): the fire takes what a wait would take (an auto-reset event is
;;;; cleared, a semaphore's count goes down by one) and queues the callback on the port (xtask.lisp's SUBMIT, the kind
;;;; +ITEM-WAITER+). It runs when the port is dispatched (a Manual port) or in the submit (an Immediate one), called
;;;; with (context, queue, port), as the monitors are. A handle that stays ready fires once: a registration fires again
;;;; after it was not ready. The check is made when an object changes (sync.lisp's XS-REEVALUATE).
;;;;
;;;; Facts: Blackwall (facts only, untrusted, no key in docs/refs.md yet) (XTaskQueueRegisterWaiter's checks, facts only: E_INVALIDARG for a null handle, callback or
;;;; token and a port above 1; E_ABORT for an inactive queue; E_OUTOFMEMORY at MAXIMUM_WAIT_OBJECTS - 1 waiters; the
;;;; token is the waiter's id; XTaskQueueUnregisterWaiter takes the token and returns nothing). The fire and the
;;;; mutex refusal are ours: Blackwall (facts only, untrusted, no key in docs/refs.md yet) has a wait thread for the Win32 handles, which this machine does not have.
;;;;
;;;; Not done: a registration on a mutex; the wait thread's order of fires between registrations (ours: by number).

(in-package :os.xbox)

(defconstant +xw-slots+ 64)
(defconstant +xw-max+ 63)                        ; MAXIMUM_WAIT_OBJECTS - 1

(declaim (type (simple-array (unsigned-byte 8) (64)) *xw-used* *xw-was*)
         (type (simple-array (unsigned-byte 32) (64)) *xw-idx* *xw-q* *xw-port*)
         (type (simple-array (unsigned-byte 64) (64)) *xw-ctx* *xw-cb*))
(defparameter *xw-used* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *xw-was* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *xw-idx* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *xw-q* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *xw-port* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *xw-ctx* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *xw-cb* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))

(defun xw-reset ()
  (dotimes (k +xw-slots+)
    (setf (aref *xw-used* k) 0 (aref *xw-was* k) 0))
  nil)

(defun xw-count ()
  (let ((n 0))
    (declare (type (unsigned-byte 32) n))
    (dotimes (k +xw-slots+ n)
      (when (= (aref *xw-used* k) 1) (setq n (+ n 1))))))

(defun xw-free ()
  "a registration slot not in use (one exists while XW-COUNT is below the maximum)"
  (dotimes (k +xw-slots+ 0)
    (when (= (aref *xw-used* k) 0) (return k))))

(defun xw-check-one (k)
  "registration K fires when its handle became ready since the last check"
  (declare (type (unsigned-byte 32) k))
  (let ((idx (aref *xw-idx* k)))
    (if (xs-ready-p 0 idx)
        (when (= (aref *xw-was* k) 0)
          (setf (aref *xw-was* k) 1)
          (xs-take 0 idx)
          (submit (aref *xw-q* k) (aref *xw-port* k) 0 (aref *xw-ctx* k) (aref *xw-cb* k) +item-waiter+))
        (setf (aref *xw-was* k) 0)))
  nil)

(defun xw-check-all ()
  "the registrations whose handles may have changed"
  (dotimes (k +xw-slots+)
    (when (= (aref *xw-used* k) 1) (xw-check-one k)))
  nil)

(defun xw-register (queue port h ctx cb token)
  "XTaskQueueRegisterWaiter -> an HRESULT; the token goes to TOKEN"
  (declare (type (unsigned-byte 64) queue h ctx cb token) (type (unsigned-byte 32) port))
  (let ((q (q-of queue)))
    (declare (type (signed-byte 32) q))
    (cond ((or (= h 0) (= cb 0) (= token 0) (> port 1)) +e-invalidarg+)
          ((< q 0) +e-invalidarg+)
          ((/= (aref *q-state* q) 1) +e-abort+)
          ((>= (xw-count) +xw-max+) +e-outofmemory+)
          ((= (handle-kind h) +hk-mutex+) +e-not-supported+)
          ((= (handle-kind h) +hk-free+) +e-invalidarg+)
          (t (let ((k (xw-free)))
               (setf (aref *xw-used* k) 1 (aref *xw-was* k) 0 (aref *xw-idx* k) (handle-index h)
                     (aref *xw-q* k) q (aref *xw-port* k) port (aref *xw-ctx* k) ctx (aref *xw-cb* k) cb)
               (mem-write 64 token (+ k 1) :le)
               (xw-check-one k)
               0)))))

(defun xw-unregister (token)
  "XTaskQueueUnregisterWaiter: the registration of TOKEN goes; a token that is not one is ignored"
  (declare (type (unsigned-byte 64) token))
  (when (and (>= token 1) (<= token +xw-slots+) (= (aref *xw-used* (- token 1)) 1))
    (setf (aref *xw-used* (- token 1)) 0 (aref *xw-was* (- token 1)) 0))
  nil)

(defxhle "xgameruntime.dll" "XTaskQueueRegisterWaiter" :ret :i32
  :args ((queue :addr) (port :u32) (wait-handle :addr) (callback-context :addr) (callback :addr) (token :addr))
  (xw-register queue port wait-handle callback-context callback token))

(defxhle "xgameruntime.dll" "XTaskQueueUnregisterWaiter" :ret :void
  :args ((queue :addr) (token :u64))
  (xw-unregister token))
