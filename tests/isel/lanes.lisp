;;;; lanes.lisp - the prices of a value in a lane of a wider x86 register (src/isel/lanes.lisp, LANE-PRICE).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; On the pinned selection (every feature, znver4's costs): the upper 128-bit lane of a ymm register (its
;;;; ymmh unit) is got by an extract and put by an insert, each the cheapest form proved for its immediate,
;;;; a VEX one for ymm0-15 and an EVEX one (VEXTRACTI32X4, VINSERTI32X4: 5-bit fields) for ymm16-31;
;;;; the lane at bit 0 is the xmm register itself; no form gets or puts a lane of a zmm register above bit
;;;; 255 (no EVEX.512 form is read), nor a 64-bit lane of an xmm into a 64-bit vector (x86 has none).
(in-package :isel)
(defun show (what x)
  (format t "~A: ~:[none~;~:*~{cost ~A, ~(~A~), imm ~A~}~]~%" what x))
(with-isel-host ((isel-host :x86))
  (dolist (c '((256 128 128 3) (256 128 128 20) (256 128 0 20) (512 128 256 3) (512 256 256 3) (128 64 64 3)))
    (destructuring-bind (uw w lsb reg) c
      (multiple-value-bind (get put) (lane-price (isel-host :x86) uw w lsb reg)
        (show (format nil "get ~D bits at ~D of ~D, register ~D" w lsb uw reg) get)
        (show (format nil "put ~D bits at ~D of ~D, register ~D" w lsb uw reg) put)))))
