;;;; svc.lisp - Horizon's SVC table at run time: names and flags by number, from the generated declarations.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Made at transpile time from *SVC-DECLS* (svcdef.lisp, <build>/gen/svc.lisp):
;;;; a CASE on the number, no table at run time.

(in-package :os.horizon)

(defmacro define-svc-functions ()
  `(progn
     (defun svc-say-name (n)
       "write SVC N's name (unknown when no SVC has that number)"
       (declare (type u32 n))
       (case n
         ,@(mapcar (lambda (d) `(,(first d) (host-write-string ,(third d)))) *svc-decls*)
         (t (host-write-string "unknown"))))
     (defun svc-known-p (n)
       "1 when an SVC has number N"
       (declare (type u32 n))
       (case n (,(mapcar #'first *svc-decls*) 1) (t 0)))
     (defun svc-stub-p (n)
       "1 when SVC N is a stub in hos.svc (Eden's custom-ABI SVCs, those no handler has)"
       (declare (type u32 n))
       (case n
         (,(or (mapcar #'first (remove-if-not (lambda (d) (member :stub (getf (fourth d) :flags))) *svc-decls*))
               '(-1))
          1)
         (t 0)))
     (defconstant +svc-count+ ,(length *svc-decls*))))

(define-svc-functions)

;;; ---- the trace -------------------------------------------------------------------------------

;; 1 at --log 4 and above (the machine's apply-options): a line for each IPC request and its reply
;; (src/os/horizon/ipc/cmif.lisp), and for each svcBreak (kernel/thread.lisp). The trace only reads:
;; the run is the same with it on or off
(declaim (type (unsigned-byte 8) *horizon-trace*))
(defparameter *horizon-trace* 0)

;; the NVN lookups at --log 4 (os/horizon/nn's HOOK-LOOKUP-TRACE): those that gave a function, those that gave
;; 0. NVN-LOOKUPS-SAY writes the two counts one time, at the first frame shown (vi) or at the exit
(declaim (type (unsigned-byte 64) *nvn-found* *nvn-zero*) (type (unsigned-byte 8) *nvn-said*))
(defparameter *nvn-found* 0)
(defparameter *nvn-zero* 0)
(defparameter *nvn-said* 0)

(defun nvn-lookups-say ()
  "the line of the NVN lookups' counts, one time, when the trace is on and a lookup was made"
  (when (and (= *horizon-trace* 1) (= *nvn-said* 0) (/= (+ *nvn-found* *nvn-zero*) 0))
    (setq *nvn-said* 1)
    (say 0 "nvn: [trace] lookups: " (udec *nvn-found*) " gave a function, " (udec *nvn-zero*) " gave 0"))
  nil)
