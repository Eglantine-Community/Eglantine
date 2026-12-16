;;;; callerr_order.lisp - defcall must reject a body that calls a function not defined yet: what that function
;;;; writes cannot be read (src/core/call.lisp, CHECK-CALL-WRITES), so a DEFCALL comes after its functions.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :core)

(defstruct (ecall5 (:conc-name ecall5-))
  (pc 0 :type (unsigned-byte 16))
  (cnt 0 :type (unsigned-byte 32)))

;; ECALL5-LATER is defined below the DEFCALL -> must fail naming it
(defcall bad-order (cpu ecall5) () u32
  (:memory nil
   :channels (:read (cnt) :write nil)
   :blocking nil
   :registers nil
   :flags nil
   :end-block nil)
  (ecall5-later cpu))

(defun ecall5-later (cpu)
  (declare (type ecall5 cpu))
  (ecall5-cnt cpu))
