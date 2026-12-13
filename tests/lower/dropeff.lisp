;;;; dropeff.lisp - a host call's dropped value, beside NIL in a LET's last form, still runs
;; A LET lowers its last form for its value; (when TEST (host-...)) there has a
;; branch typed by the host function's result and one NIL, which join to no
;; usable value. ctil lowered the branches' statements only, and a host call is
;; an expression, not a statement: the call was dropped with the value
;; (src/dev/storage/sdcard's raw block reads read nothing). tests/CMakeLists.txt:
;; lower_dropeff (tests/golden/lower_dropeff.out).
(in-package :core)

(defvar *de-n* 3)
(declaim (type (unsigned-byte 32) *de-n*))

(defun de-swap (ea k)
  "word EA becomes K when it is 0, in a LET's last form, the CAS's old value dropped"
  (declare (type (unsigned-byte 32) ea k))
  (let ((w (* ea 1)))
    (when (< k *de-n*) (host-mem-cas32 w 0 k)))
  nil)

(defun de-swap-else (ea k)
  "the same in the else branch"
  (declare (type (unsigned-byte 32) ea k))
  (let ((w (* ea 1)))
    (if (>= k *de-n*) nil (host-mem-cas32 w 0 k)))
  nil)

(define-entry main "main" ()
  (mem-write 32 #x1000 0)
  (mem-write 32 #x1040 0)
  (de-swap #x1000 2)
  (de-swap-else #x1040 1)
  (host-write-string "then: ") (host-write-udec (mem-read 32 #x1000)) (host-newline)
  (host-write-string "else: ") (host-write-udec (mem-read 32 #x1040)) (host-newline)
  0)
