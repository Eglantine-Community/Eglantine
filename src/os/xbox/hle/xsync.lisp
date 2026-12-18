;;;; xsync.lisp - kernel32's events, semaphores, mutexes, the waits on handles, and the TLS slots.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The bodies over sync.lisp (the waits, the rules of each object) and handle.lisp (the handles). The prototypes are
;;;; the Win32 ones: [MSDOCS-CREATEEVENTW] [MSDOCS-SETEVENT] [MSDOCS-RESETEVENT] [MSDOCS-CREATESEMAPHOREEXW]
;;;; [MSDOCS-RELEASESEMAPHORE] [MSDOCS-CREATEMUTEXW] [MSDOCS-RELEASEMUTEX] [MSDOCS-WAITFORSINGLEOBJECT]
;;;; [MSDOCS-WAITFORMULTIPLEOBJECTS] [MSDOCS-TLSALLOC] [MSDOCS-TLSGETVALUE] [MSDOCS-TLSSETVALUE] [MSDOCS-TLSFREE]
;;;; (the table gen/exports.lisp has none of them with a prototype: each form gives :ret and :args). kernelbase's
;;;; CreateSemaphoreW is the same call as kernel32's CreateSemaphoreExW with no flags or access.
;;;;
;;;; Refused, with ERROR_INVALID_PARAMETER: a name (the objects are not named: a name would be a shared object of
;;;; another process's or this one's, and there is no object namespace yet).
;;;; Each wait returns WAIT_OBJECT_0 + the object's position (an ALL wait 0), WAIT_TIMEOUT (102h), or WAIT_FAILED
;;;; (FFFFFFFFh, with ERROR_INVALID_HANDLE or ERROR_INVALID_PARAMETER); the alertable forms are ordinary waits.

(in-package :os.xbox)

(defun xs-create-event (manual initial name)
  "CreateEvent: a new event (manual reset or not, signaled or not) -> its handle, or 0 with the last error"
  (declare (type (unsigned-byte 32) manual initial) (type (unsigned-byte 64) name))
  (if (/= name 0)
      (progn (xt-last-error +error-invalid-parameter+) 0)
      (let ((h (handle-new +hk-event+ 0)))
        (if (= h 0)
            (progn (xt-last-error +error-not-enough-memory+) 0)
            (let ((i (handle-index h)))
              (setf (aref *ob-a* i) (if (= initial 0) 0 1)
                    (aref *ob-b* i) (if (= manual 0) 0 1))
              h)))))

(defun xs-set-event (h signaled)
  "SetEvent (SIGNALED 1) or ResetEvent (0) -> 1, or 0 with the last error when H is not an event"
  (declare (type (unsigned-byte 64) h) (type (unsigned-byte 32) signaled))
  (if (/= (handle-kind h) +hk-event+)
      (progn (xt-last-error +error-invalid-handle+) 0)
      (progn (setf (aref *ob-a* (handle-index h)) signaled)
             (xs-reevaluate)
             1)))

(defun xs-create-semaphore (initial maximum name)
  "CreateSemaphore: a semaphore of MAXIMUM with INITIAL (0 <= INITIAL <= MAXIMUM, MAXIMUM > 0) -> its handle, or 0"
  (declare (type (unsigned-byte 32) initial maximum) (type (unsigned-byte 64) name))
  (cond ((/= name 0) (xt-last-error +error-invalid-parameter+) 0)
        ((or (= maximum 0) (> initial maximum)) (xt-last-error +error-invalid-parameter+) 0)
        (t (let ((h (handle-new +hk-semaphore+ 0)))
             (if (= h 0)
                 (progn (xt-last-error +error-not-enough-memory+) 0)
                 (let ((i (handle-index h)))
                   (setf (aref *ob-a* i) initial (aref *ob-b* i) maximum)
                   h))))))

(defun xs-release-semaphore (h count prev)
  "ReleaseSemaphore: the count goes up by COUNT (not past the maximum; the previous count goes to PREV when it is not
   0) -> 1, or 0 with the last error"
  (declare (type (unsigned-byte 64) h prev) (type (unsigned-byte 32) count))
  (let ((i (if (= (handle-kind h) +hk-semaphore+) (handle-index h) -1)))
    (declare (type (signed-byte 32) i))
    (cond ((< i 0) (xt-last-error +error-invalid-handle+) 0)
          ((or (= count 0) (> (+ (aref *ob-a* i) count) (aref *ob-b* i)))
           (xt-last-error +error-too-many-posts+) 0)
          (t (when (/= prev 0) (mem-write 32 prev (aref *ob-a* i) :le))
             (setf (aref *ob-a* i) (+ (aref *ob-a* i) count))
             (xs-reevaluate)
             1))))

(defun xs-create-mutex (owned name)
  "CreateMutex: a mutex, owned by the calling thread when OWNED -> its handle, or 0"
  (declare (type (unsigned-byte 32) owned) (type (unsigned-byte 64) name))
  (if (/= name 0)
      (progn (xt-last-error +error-invalid-parameter+) 0)
      (let ((h (handle-new +hk-mutex+ 0)))
        (if (= h 0)
            (progn (xt-last-error +error-not-enough-memory+) 0)
            (let ((i (handle-index h)))
              (if (= owned 0)
                  (setf (aref *ob-a* i) 0 (aref *ob-b* i) 0)
                  (setf (aref *ob-a* i) (+ *thr-current* 1) (aref *ob-b* i) 1))
              h)))))

(defun xs-release-mutex (h)
  "ReleaseMutex: by its owner, one recursion less (the owner's last one hands it to the first waiter) -> 1, or 0
   with ERROR_NOT_OWNER (288) when the calling thread does not own it"
  (declare (type (unsigned-byte 64) h))
  (let ((i (if (= (handle-kind h) +hk-mutex+) (handle-index h) -1)))
    (declare (type (signed-byte 32) i))
    (cond ((< i 0) (xt-last-error +error-invalid-handle+) 0)
          ((/= (aref *ob-a* i) (+ *thr-current* 1)) (xt-last-error +error-not-owner+) 0)
          (t (setf (aref *ob-b* i) (- (aref *ob-b* i) 1))
             (when (= (aref *ob-b* i) 0) (setf (aref *ob-a* i) 0))
             (xs-reevaluate)
             1))))

(defun xs-wait-one (h ms)
  "WaitForSingleObject"
  (declare (type (unsigned-byte 64) h) (type (unsigned-byte 32) ms))
  (let ((slot *thr-current*))
    (if (= (xs-set-entry slot 0 h) 0)
        (progn (xt-last-error +error-invalid-handle+) +wait-failed+)
        (xs-wait-now slot 1 0 ms))))

(defun xs-wait-many (count ptr all ms)
  "WaitForMultipleObjects: COUNT handles at PTR (1 to 64), all of them (ALL nonzero) or any"
  (declare (type (unsigned-byte 32) count all ms) (type (unsigned-byte 64) ptr))
  (let ((slot *thr-current*) (ok 1))
    (declare (type (unsigned-byte 32) ok))
    (if (or (= count 0) (> count +xs-max-wait+) (= ptr 0))
        (progn (xt-last-error +error-invalid-parameter+) +wait-failed+)
        (progn
          (dotimes (j count)
            (when (= (xs-set-entry slot j (mem-read 64 (+ ptr (* 8 j)) :le)) 0) (setq ok 0)))
          (if (= ok 0)
              (progn (xt-last-error +error-invalid-handle+) +wait-failed+)
              (xs-wait-now slot count (if (= all 0) 0 1) ms))))))

(defun xs-tls-get-value (i)
  "TlsGetValue: the value, with the last error 0; a NULL value of an unused index, with ERROR_INVALID_PARAMETER"
  (declare (type (unsigned-byte 64) i))
  (if (xs-tls-live-p i)
      (progn (xt-last-error 0) (xs-tls-get i))
      (progn (xt-last-error +error-invalid-parameter+) 0)))

;;; ---- the bodies ---------------------------------------------------------------------------

(defxhle "kernel32.dll" "CreateEventW" :ret :addr
  :args ((attributes :addr) (manual :u32) (initial :u32) (name :addr))
  (xs-create-event manual initial name))

(defxhle "kernel32.dll" "CreateEventA" :ret :addr
  :args ((attributes :addr) (manual :u32) (initial :u32) (name :addr))
  (xs-create-event manual initial name))

(defxhle "kernel32.dll" "SetEvent" :ret :i32 :args ((event :addr))
  (xs-set-event event 1))

(defxhle "kernel32.dll" "ResetEvent" :ret :i32 :args ((event :addr))
  (xs-set-event event 0))

(defxhle "kernel32.dll" "CreateSemaphoreExW" :ret :addr
  :args ((attributes :addr) (initial :u32) (maximum :u32) (name :addr) (flags :u32) (access :u32))
  (xs-create-semaphore initial maximum name))

(defxhle "kernelbase.dll" "CreateSemaphoreW" :ret :addr
  :args ((attributes :addr) (initial :u32) (maximum :u32) (name :addr))
  (xs-create-semaphore initial maximum name))

(defxhle "kernel32.dll" "ReleaseSemaphore" :ret :i32
  :args ((semaphore :addr) (count :u32) (previous :addr))
  (xs-release-semaphore semaphore count previous))

(defxhle "kernel32.dll" "CreateMutexW" :ret :addr
  :args ((attributes :addr) (owned :u32) (name :addr))
  (xs-create-mutex owned name))

(defxhle "kernel32.dll" "CreateMutexA" :ret :addr
  :args ((attributes :addr) (owned :u32) (name :addr))
  (xs-create-mutex owned name))

(defxhle "kernel32.dll" "ReleaseMutex" :ret :i32 :args ((mutex :addr))
  (xs-release-mutex mutex))

(defxhle "kernel32.dll" "WaitForSingleObject" :ret :u32 :args ((handle :addr) (milliseconds :u32))
  (xs-wait-one handle milliseconds))

(defxhle "kernel32.dll" "WaitForSingleObjectEx" :ret :u32
  :args ((handle :addr) (milliseconds :u32) (alertable :u32))
  (xs-wait-one handle milliseconds))

(defxhle "kernel32.dll" "WaitForMultipleObjects" :ret :u32
  :args ((count :u32) (handles :addr) (all :u32) (milliseconds :u32))
  (xs-wait-many count handles all milliseconds))

(defxhle "kernel32.dll" "WaitForMultipleObjectsEx" :ret :u32
  :args ((count :u32) (handles :addr) (all :u32) (milliseconds :u32) (alertable :u32))
  (xs-wait-many count handles all milliseconds))

(defxhle "kernel32.dll" "TlsAlloc" :ret :u32 :args ()
  (xs-tls-alloc))

(defxhle "kernel32.dll" "TlsFree" :ret :i32 :args ((index :u32))
  (if (xs-tls-free index) 1 (progn (xt-last-error +error-invalid-parameter+) 0)))

(defxhle "kernel32.dll" "TlsGetValue" :ret :addr :args ((index :u32))
  (xs-tls-get-value index))

(defxhle "kernel32.dll" "TlsSetValue" :ret :i32 :args ((index :u32) (value :addr))
  (if (xs-tls-set index value) 1 (progn (xt-last-error +error-invalid-parameter+) 0)))
