;;;; bus.lisp - Intel MCS-48 Harvard program/external-RAM/port bus callbacks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Machines redefine these notinline callbacks to wire MCS-48 Program ROM (000h-FFFh),
;;;; external MOVX data memory (00h-FFh), and I/O ports (0=BUS, 1=P1, 2=P2, 4..7=P4..P7).
;;;; The defaults use core's flat guest memory (ROM at 0000h, XRAM at 1000h) for ISA tests.

(in-package :isa.mcs48)

(declaim (notinline mcs48-rom-read8 mcs48-xram-read8 mcs48-xram-write8
                    mcs48-io-read8 mcs48-io-write8))

(defun mcs48-rom-read8 (a)
  (declare (type u32 a))
  (mem-read 8 (logand a #xFFF)))

(defun mcs48-xram-read8 (a)
  (declare (type u32 a))
  (mem-read 8 (+ #x1000 (logand a #xFF))))

(defun mcs48-xram-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (mem-write 8 (+ #x1000 (logand a #xFF)) v)
  nil)

(defun mcs48-io-read8 (port)
  (declare (type u8 port) (ignore port))
  #xFF)

(defun mcs48-io-write8 (port v)
  (declare (type u8 port) (type u8 v) (ignore port v))
  nil)
