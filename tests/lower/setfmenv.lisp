;;;; setfmenv.lisp - SETF, INCF and DECF of a place that a local macro names, lowered
;; SM-AT is a MACROLET's: SETF, INCF and DECF expand it in the call site's local macros (their &environment).
;; ctil's prelude once expanded a place in the global macros alone, and
;; (setf (sm-at 0) ...) was a call of the function (SETF SM-AT), which nothing defines. xcc's init_list
;; (tools/xcc/src/lobj.lisp) names its frame's entries so. tests/CMakeLists.txt: lower_setfmenv
;; (tests/golden/lower_setfmenv.out).
(in-package :core)

(defconstant +sm-n+ 4)
(defstore sm *sm*
  (v +sm-n+))

;; the base of SM-AT's entries, a global so that no call specialises on a constant
(defvar *sm-base* 1)
(declaim (type (unsigned-byte 32) *sm-base*))

(defun sm-fill (x)
  (declare (type (unsigned-byte 32) x))
  (let ((b *sm-base*))
    (declare (type (unsigned-byte 32) b))
    (macrolet ((sm-at (i) `(aref (sm-v *sm*) (+ b ,i))))
      (setf (sm-at 0) x (sm-at 1) (+ x 1))
      (incf (sm-at 1) 10)
      (decf (sm-at 0) 2)
      (setf (sm-at 2) (ash 9 4))
      (wrap 32 (+ (sm-at 0) (sm-at 1) (sm-at 2))))))

(defun sm-show (what v)
  (declare (type (unsigned-byte 64) v))
  (host-write-string what)
  (host-write-string " ")
  (host-write-hex v 16)
  (host-newline))

(define-entry main "main" ()
  (sm-show "sum" (sm-fill 100))
  (sm-show "v0" (aref (sm-v *sm*) 0))
  (sm-show "v1" (aref (sm-v *sm*) 1))
  (sm-show "v2" (aref (sm-v *sm*) 2))
  (sm-show "v3" (aref (sm-v *sm*) 3)))
