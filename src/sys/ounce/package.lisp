;;;; package.lisp - the SYS.OUNCE package: the Nintendo Switch 2 on Horizon's shared area.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.ounce
  (:use :cl :core :lib :isa.a64 :os.horizon)
  (:export #:*ounce-cpu* #:*ounce-insns*))

(in-package :sys.ounce)

(declaim (type a64 *ounce-cpu*) (type u64 *ounce-insns*))
(defparameter *ounce-cpu* (make-a64))      ; the main thread's registers
(defparameter *ounce-insns* 0)             ; guest instructions run
