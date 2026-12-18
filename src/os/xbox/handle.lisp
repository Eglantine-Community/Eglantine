;;;; handle.lisp - the handles of the console's kernel objects: a table of (kind, object) by handle value.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A handle is 4 * (index + 1) (Win32 handles are multiples of 4, never 0 and never -1: the pseudo handles
;;;; of the current process and thread are not in the table). An index holds a kind (+HK-THREAD+, ...) and
;;;; the object's number: a thread's slot. The table is cleared at each boot (HANDLE-RESET). A handle is
;;;; closed once: a second CloseHandle on it fails (ERROR_INVALID_HANDLE, 6).
;;;;
;;;; Facts: [MSDOCS-HANDLE] (handles, the pseudo handles, CloseHandle's result for an invalid handle).

(in-package :os.xbox)

(defconstant +handle-count+ 1024)
(defconstant +hk-free+ 0)
(defconstant +hk-thread+ 1)
(defconstant +hk-event+ 2)
(defconstant +hk-semaphore+ 3)
(defconstant +hk-mutex+ 4)

;; the object's state, by table index (sync.lisp): an event's signaled flag (*OB-A*) and its manual flag (*OB-B*); a
;; semaphore's count and maximum; a mutex's owner (its slot + 1, 0 free) and recursion count
(declaim (type (simple-array (unsigned-byte 8) (1024)) *hk-kind*)
         (type (simple-array (unsigned-byte 64) (1024)) *hk-obj* *ob-a* *ob-b*))
(defparameter *hk-kind* (make-array 1024 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *hk-obj* (make-array 1024 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *ob-a* (make-array 1024 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *ob-b* (make-array 1024 :element-type '(unsigned-byte 64) :initial-element 0))

(defun handle-reset ()
  (dotimes (i +handle-count+)
    (setf (aref *hk-kind* i) +hk-free+ (aref *hk-obj* i) 0 (aref *ob-a* i) 0 (aref *ob-b* i) 0))
  nil)

(defun handle-new (kind obj)
  "a new handle for an object of KIND (nonzero), or 0 when the table is full"
  (declare (type (unsigned-byte 8) kind) (type (unsigned-byte 64) obj))
  (dotimes (i +handle-count+ 0)
    (when (= (aref *hk-kind* i) +hk-free+)
      (setf (aref *hk-kind* i) kind (aref *hk-obj* i) obj)
      (return (* 4 (+ i 1))))))

(defun handle-index (h)
  "the table's index of handle H, or -1 when H is not a handle of the table"
  (declare (type (unsigned-byte 64) h))
  (if (and (>= h 4) (<= h (* 4 +handle-count+)) (= (logand h 3) 0)
           (/= (aref *hk-kind* (- (floor h 4) 1)) +hk-free+))
      (- (floor h 4) 1)
      -1))

(defun handle-kind (h)
  "the kind of handle H, +HK-FREE+ when it is not one"
  (declare (type (unsigned-byte 64) h))
  (let ((i (handle-index h)))
    (if (< i 0) +hk-free+ (aref *hk-kind* i))))

(defun handle-object (h)
  "the object of handle H (of its kind)"
  (declare (type (unsigned-byte 64) h))
  (aref *hk-obj* (handle-index h)))

(defun handle-close (h)
  "close handle H -> T, or NIL when it is not an open handle"
  (declare (type (unsigned-byte 64) h))
  (let ((i (handle-index h)))
    (if (< i 0)
        nil
        (progn (setf (aref *hk-kind* i) +hk-free+ (aref *hk-obj* i) 0 (aref *ob-a* i) 0 (aref *ob-b* i) 0)
               t))))
