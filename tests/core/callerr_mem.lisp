;;;; callerr_mem.lisp - defcall must reject a body that writes the main memory when its declaration names no
;;;; memory write (src/core/call.lisp, CHECK-CALL-WRITES).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :core)

(defstruct (ecall4 (:conc-name ecall4-))
  (pc 0 :type (unsigned-byte 16)))

;; :memory nil, and the body stores a byte of the main memory in a loop -> must fail naming :mem
(defcall bad-mem (cpu ecall4) ((a u32) (n u8)) nil
  (:memory nil
   :channels nil
   :blocking nil
   :registers nil
   :flags nil
   :end-block nil)
  (dotimes (i n) (mem-write 8 (+ a i) 0))
  nil)
