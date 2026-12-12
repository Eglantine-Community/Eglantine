;;;; bus.lisp - Signetics 2650 15-bit memory, I/O port and Sense/Flag callbacks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Machines redefine these notinline callbacks to wire the 32 KiB address space
;;;; (0000h..7FFFh), non-extended CTRL/DATA ports (+io-ctrl+, +io-data+), extended
;;;; ports (00h..FFh), Sense input pin, and Flag output pin.

(in-package :isa.s2650)

(declaim (notinline s2650-read8 s2650-write8 s2650-io-read8 s2650-io-write8
                    s2650-sense-read s2650-flag-write))

(defun s2650-read8 (a)
  (declare (type u32 a))
  (mem-read 8 (logand a #x7FFF)))

(defun s2650-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (mem-write 8 (logand a #x7FFF) v)
  nil)

(defun s2650-io-read8 (port)
  (declare (type u32 port) (ignore port))
  #xFF)

(defun s2650-io-write8 (port v)
  (declare (type u32 port) (type u8 v) (ignore port v))
  nil)

(defun s2650-sense-read ()
  0)

(defun s2650-flag-write (bit)
  (declare (type u8 bit) (ignore bit))
  nil)
