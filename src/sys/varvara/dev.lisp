;;;; dev.lisp - Varvara's device page: each DEI and DEO port to its device.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The Uxn's device calls (src/isa/uxn/state.lisp UXN-DEVICE-IN and
;;;; UXN-DEVICE-OUT), defined again for the machine. A port with no effect
;;;; reads and keeps its byte on the page, as [UXN11]'s emu_dei and emu_deo.
;;;; The Audio devices (#x30-#x6f) are not described yet: a note (a DEO of a
;;;; pitch port) is counted and said once, their output port reads 0, and
;;;; their vectors never run (README.md).

(in-package :sys.varvara)

(declaim (type u8 *said-audio*))
(defparameter *said-audio* 0)

(defun uxn-device-in (cpu port)
  (declare (type uxn cpu) (type u8 port))
  (the u8
       (cond ((= port #x04) (uxn-wsp cpu))
             ((= port #x05) (uxn-rsp cpu))
             ((and (>= port #x28) (< port #x2e)) (screen-in port))
             ((and (>= port #x30) (< port #x70) (= (logand port 15) 4)) 0)
             ((and (>= port #xc0) (< port #xcb)) (datetime-in port))
             (t (uxn-dev8 port)))))

(defun uxn-device-out (cpu port)
  (declare (type uxn cpu) (type u8 port))
  (let ((d (logand port #xf0)))
    (cond ((= port #x03) (system-expansion))
          ((= port #x04) (setf (uxn-wsp cpu) (uxn-dev8 #x04)))
          ((= port #x05) (setf (uxn-rsp cpu) (uxn-dev8 #x05)))
          ((or (= port #x09) (= port #x0b) (= port #x0d)) (screen-colorize))
          ((= port #x0e) (system-debug))
          ((= d #x10) (console-out port))
          ((= d #x20) (screen-out port))
          ((and (>= d #x30) (< d #x70) (= (logand port 15) 15))
           (setq *audio-notes* (+ *audio-notes* 1))
           (when (= *said-audio* 0)
             (setq *said-audio* 1)
             (say 0 "varvara: the Audio devices are not described yet: their notes are counted, not played")))
          ((or (= d #xa0) (= d #xb0)) (file-out port))))
  nil)
