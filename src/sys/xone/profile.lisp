;;;; profile.lisp - the Xbox One's build-time machine profile (device type, memory limits, names).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded by src/os/xbox/files.cmake as XSPE_XBOX_PROFILE
;;;; (src/sys/xone/machine.cmake): the values for
;;;; Gen8 (Xbox One): device type 2 (XboxOne in GDK XSystemDeviceType,
;;;; [BLACKWALL] types.h), 5 GiB title working set out of 8 GiB DDR3 (3 GiB
;;;; GPU-optimal + 2 GiB standard) and 32 MiB ESRAM.

(in-package :os.xbox)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *xbox-form-name* "Xbox One")
  (defparameter *xbox-tag* "xone"))

(defconstant +xbox-device-type+ 2)                 ; XboxOne
(defconstant +xbox-gpu-optimal+ #xC0000000)        ; 3 GiB
(defconstant +xbox-standard+ #x80000000)           ; 2 GiB (5 GiB title DRAM of 8 GiB DDR3)
(defconstant +xbox-esram-size+ #x02000000)         ; 32 MiB ESRAM
