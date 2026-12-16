;;;; callerr_write.lisp - defcall must reject a body that writes a slot its declaration does not name, naming the
;;;; slot, the function it is written through and the declaration (src/core/call.lisp, CHECK-CALL-WRITES).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :core)

(defstruct (ecall3 (:conc-name ecall3-))
  (pc 0 :type (unsigned-byte 16))
  (box (make-array 4 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (4)))
  (cnt 0 :type (unsigned-byte 32)))

;; the box is written through a variable that holds the slot's array, in a function the body calls
(defun ecall3-push (cpu v)
  (declare (type ecall3 cpu) (type (unsigned-byte 32) v))
  (let ((b (ecall3-box cpu)))
    (setf (aref b (logand (ecall3-cnt cpu) 3)) v))
  (setf (ecall3-cnt cpu) (logand (1+ (ecall3-cnt cpu)) #xFFFFFFFF))
  nil)

;; CNT is declared, BOX is not -> must fail naming BOX, ECALL3-PUSH and the declaration
(defcall bad-write (cpu ecall3) ((v u32)) nil
  (:memory nil
   :channels (:read (cnt) :write (cnt))
   :blocking nil
   :registers nil
   :flags nil
   :end-block nil)
  (ecall3-push cpu v))
