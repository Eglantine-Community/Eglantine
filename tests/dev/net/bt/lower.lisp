;;;; lower.lisp - the H4 controller behind Tegra's UART lowered to C (lower_dev_bt): Horizon's first commands.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The UART's, the line's and the controller's code as the kit has it,
;;;; lowered by ctil and run: HCI_Reset and Read_Local_Version_Information
;;;; through THR and RBR, the RX trigger and RTS between them, the
;;;; interrupt line. Expected values as in bt.lisp: the Command Complete
;;;; events of [BTCORE54] Vol 4 Part E 7.7.14, the BCM4356A3's LMP values
;;;; from [SWITCHBREW], the IIR codes of [T210TRM] Table 232.

(in-package :dev.soc.tegra)

(declaim (type tegra-uart *u*) (type dev.net.bt:bt-hci *b*) (type u32 *fails*) (type u64 *sum*))
(defparameter *u* (make-tegra-uart))
(defparameter *b* (dev.net.bt:make-bt-hci))
(defparameter *fails* 0)
(defparameter *sum* 0)

(defun chk (what got want)
  (declare (type u64 got want))
  (host-write-string (if (= got want) "ok " "FAIL ")) (host-write-string what) (host-write-string ": ")
  (host-write-hex got 2)
  (unless (= got want)
    (host-write-string " want ") (host-write-hex want 2)
    (setq *fails* (+ *fails* 1)))
  (host-newline))

(defun wr (off v)
  (declare (type u32 off v))
  (tuart-write *u* off v #xFFFFFFFF))

(defun mv ()
  (dev.net.bt:bt-service *b* (tuart-link *u*))
  (tuart-pump *u*))

(defun answer ()
  "the bytes that come back: their count; *SUM* their first 8, the first in bits 7:0"
  (let ((n 0))
    (declare (type u32 n))
    (setq *sum* 0)
    (mv)
    (loop while (logbitp 0 (tuart-read *u* #x14)) do
      (let ((b (tuart-read *u* 0)))
        (when (< n 8) (setq *sum* (logior *sum* (ash b (* 8 n)))))
        (setq n (+ n 1))
        (mv)))
    n))

(define-entry main "main" ()
  (tuart-reset *u*)
  (dev.net.bt:bt-attach *b* dev.net.bt:+bcm4356a3+)
  (dev.net.bt:bt-hold *b* (tuart-link *u*) 0)
  (wr #x0C #x80) (wr #x00 1) (wr #x04 0) (wr #x0C 3) (wr #x10 #x60) (wr #x08 #x4F) (wr #x04 #x31)
  (mv)
  (chk "IIR with nothing pending" (tuart-read *u* #x08) #x41)
  (wr 0 1) (wr 0 3) (wr 0 #x0C) (wr 0 0)
  (mv)
  (chk "the answer's first 4 bytes at the RX trigger: IIR 44h, the line up" (tuart-read *u* #x08) #x44)
  (chk "the line" (dev-irq *u*) 1)
  (chk "HCI_Reset: 7 bytes" (answer) 7)
  (chk "04 0E 04 01 03 0C 00" *sum* #x000C0301040E04)
  (wr 0 1) (wr 0 1) (wr 0 #x10) (wr 0 0)
  (chk "Read_Local_Version_Information: 15 bytes" (answer) 15)
  (chk "04 0E 0C 01 01 10 00 08" *sum* #x08001001010C0E04)
  (host-write-string "failures: ") (host-write-udec *fails*)
  (host-newline))
