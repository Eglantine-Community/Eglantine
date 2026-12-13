;;;; serial.lisp - a serial line between a UART (the host) and the device attached to it: bytes both ways, modem lines.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; What crosses the wire between a UART and the device on its port,
;;;; whatever the UART's register layout and whatever the device: a stream
;;;; of bytes each way and the modem lines. A UART (Tegra's, src/dev/soc/tegra)
;;;; is the host side, the data terminal; the device (a Bluetooth controller,
;;;; src/dev/net/bt; a debug console) is the other side. The two are wired in a
;;;; null-modem fashion, each one's TXD to the other's RXD and each one's
;;;; RTS to the other's CTS ([BTCORE54] Vol 4 Part A 3, "RS232 settings").
;;;;
;;;; The bytes: DOWN holds what the host transmitted and the device has not
;;;; yet taken (the device's receiver); UP holds what the device transmits
;;;; and the host has not yet taken (the device's transmitter queue). A byte
;;;; of UP crosses to the host only while the host's RTS is asserted (SL-RTS
;;;; 1): that is RTS/CTS flow control, the device's CTS being the host's
;;;; RTS. The host sends only while the device's RTS (SL-CTS, the host's
;;;; CTS) is asserted, if its own flow control says so; the UART decides.
;;;; Each ring holds +SERIAL-RING+ bytes; a byte put to a full ring is lost
;;;; and counted (SL-LOST). No time passes on the wire: the rate, the word
;;;; length and the parity are the two ends' agreement, and the model does
;;;; not check them (no framing or parity error happens).
;;;;
;;;; The modem lines, 1 asserted: RTS and DTR the host drives; CTS, DSR, DCD
;;;; and RI the device drives. A device that says nothing of them leaves
;;;; CTS, DSR and DCD asserted and RI not (a device always ready).
;;;;
;;;; The debug console (SERIAL-CONSOLE) is the simplest device: it takes
;;;; every byte the host sends as text, a line at a time, for the machine to
;;;; say. A carriage return is dropped; a line ends at a line feed or at 240
;;;; bytes.

(in-package :dev.io.serial)

(defconstant +serial-ring+ 4096)

(defstruct (serial-link (:conc-name sl-))
  (down (make-array +serial-ring+ :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (4096)))
  (down-r 0 :type (unsigned-byte 32))
  (down-n 0 :type (unsigned-byte 32))
  (up (make-array +serial-ring+ :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (4096)))
  (up-r 0 :type (unsigned-byte 32))
  (up-n 0 :type (unsigned-byte 32))
  (rts 0 :type (unsigned-byte 8))        ; the host's RTS: the device may send
  (dtr 0 :type (unsigned-byte 8))
  (cts 1 :type (unsigned-byte 8))        ; the device's RTS: the host may send
  (dsr 1 :type (unsigned-byte 8))
  (dcd 1 :type (unsigned-byte 8))
  (ri 0 :type (unsigned-byte 8))
  (lost 0 :type (unsigned-byte 32)))     ; bytes put to a full ring

(defun serial-reset (l)
  "both rings empty, the lines as a device that says nothing leaves them"
  (declare (type serial-link l))
  (setf (sl-down-r l) 0 (sl-down-n l) 0 (sl-up-r l) 0 (sl-up-n l) 0 (sl-lost l) 0
        (sl-rts l) 0 (sl-dtr l) 0 (sl-cts l) 1 (sl-dsr l) 1 (sl-dcd l) 1 (sl-ri l) 0)
  nil)

;;; ---- the host's side -----------------------------------------------------------------------

(defun serial-host-room (l)
  "the bytes the host can send before the device's receiver is full"
  (declare (type serial-link l))
  (- +serial-ring+ (sl-down-n l)))

(defun serial-host-put (l b)
  "byte B sent by the host -> 1, 0 when the device's receiver is full (the byte lost)"
  (declare (type serial-link l) (type u32 b))
  (if (< (sl-down-n l) +serial-ring+)
      (progn
        (setf (aref (sl-down l) (mod (+ (sl-down-r l) (sl-down-n l)) +serial-ring+)) (logand b #xFF)
              (sl-down-n l) (+ (sl-down-n l) 1))
        1)
      (progn (setf (sl-lost l) (+ (sl-lost l) 1)) 0)))

(defun serial-host-ready (l)
  "1 when a byte of the device crosses to the host now: one waits and the host's RTS is asserted"
  (declare (type serial-link l))
  (if (and (> (sl-up-n l) 0) (= (sl-rts l) 1)) 1 0))

(defun serial-host-take (l)
  "the next byte of the device (call it only when SERIAL-HOST-READY)"
  (declare (type serial-link l))
  (let ((b (aref (sl-up l) (sl-up-r l))))
    (setf (sl-up-r l) (mod (+ (sl-up-r l) 1) +serial-ring+) (sl-up-n l) (- (sl-up-n l) 1))
    b))

;;; ---- the device's side ---------------------------------------------------------------------

(defun serial-dev-n (l)
  "the bytes the host sent that the device has not taken"
  (declare (type serial-link l))
  (sl-down-n l))

(defun serial-dev-take (l)
  "the next byte the host sent (call it only when SERIAL-DEV-N is not 0)"
  (declare (type serial-link l))
  (let ((b (aref (sl-down l) (sl-down-r l))))
    (setf (sl-down-r l) (mod (+ (sl-down-r l) 1) +serial-ring+) (sl-down-n l) (- (sl-down-n l) 1))
    b))

(defun serial-dev-room (l)
  "the bytes the device can queue for the host"
  (declare (type serial-link l))
  (- +serial-ring+ (sl-up-n l)))

(defun serial-dev-put (l b)
  "byte B queued by the device for the host -> 1, 0 when its queue is full (the byte lost)"
  (declare (type serial-link l) (type u32 b))
  (if (< (sl-up-n l) +serial-ring+)
      (progn
        (setf (aref (sl-up l) (mod (+ (sl-up-r l) (sl-up-n l)) +serial-ring+)) (logand b #xFF)
              (sl-up-n l) (+ (sl-up-n l) 1))
        1)
      (progn (setf (sl-lost l) (+ (sl-lost l) 1)) 0)))

(defun serial-dev-flush (l)
  "the device's transmitter queue dropped (a device held in reset)"
  (declare (type serial-link l))
  (setf (sl-up-r l) 0 (sl-up-n l) 0)
  nil)

;;; ---- the debug console ----------------------------------------------------------------------

(defstruct (serial-console (:conc-name scon-))
  (line 0 :type (unsigned-byte 32))      ; the line, a staged buffer of 256 bytes (0: none yet)
  (len 0 :type (unsigned-byte 32)))

(defun serial-console-take (c l)
  "the host's bytes taken as text until a line is whole -> 1 when the line (SCON-LINE, SCON-LEN) is ready to
   be said, then SERIAL-CONSOLE-CLEAR; 0 when the bytes ran out first"
  (declare (type serial-console c) (type serial-link l))
  (when (= (scon-line c) 0) (setf (scon-line c) (stage-alloc 256)))
  (let ((done 0))
    (loop while (and (= done 0) (> (serial-dev-n l) 0)) do
      (let ((b (serial-dev-take l)))
        (cond ((= b 10) (when (> (scon-len c) 0) (setq done 1)))
              ((= b 13) nil)
              (t (mem-write 8 (+ (scon-line c) (scon-len c)) b)
                 (setf (scon-len c) (+ (scon-len c) 1))
                 (when (>= (scon-len c) 240) (setq done 1))))))
    done))

(defun serial-console-clear (c)
  (declare (type serial-console c))
  (setf (scon-len c) 0)
  nil)
