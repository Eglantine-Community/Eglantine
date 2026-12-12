;;;; mem.lisp - Odyssey 2 Intel 8048 Harvard bus: BIOS/cart banking, VDC & 128 B XRAM, keyboard.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.odyssey2)

(defun o2-peek8 (a)
  (declare (type u16 a))
  (cond
    ((< a #x400) (mem-read 8 (+ +bios-rom+ a)))
    ((< a #x1000)
     (if (> *rom-size* 0)
         (let ((off (+ (* (logand *rom-bank* 3) #x800) (- a #x400))))
           (mem-read 8 (+ +cart-rom+ (mod off *rom-size*))))
         0))
    ((and (>= a #x2000) (< a #x2080)) (mem-read 8 (+ +xram+ (logand a #x7F))))
    ((and (>= a #x2100) (< a #x2200)) (aref *vdc-regs* (logand a #xFF)))
    (t 0)))

;;; ---- MCS-48 Harvard Bus Callbacks (redefining src/isa/mcs48/bus.lisp) ---------------------------

(defun isa.mcs48::mcs48-rom-read8 (a)
  (declare (type u32 a))
  (o2-peek8 (logand a #xFFF)))

(defun isa.mcs48::mcs48-xram-read8 (a)
  (declare (type u32 a))
  (let ((off (logand a #xFF)))
    (declare (type u8 off))
    (cond
      ((= (logand *p1-latch* #x08) 0) (o2-vdc-read off))
      ((= (logand *p1-latch* #x10) 0) (mem-read 8 (+ +xram+ (logand off #x7F))))
      (t #xFF))))

(defun isa.mcs48::mcs48-xram-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (let ((off (logand a #xFF)))
    (declare (type u8 off))
    (when (= (logand *p1-latch* #x08) 0)
      (o2-vdc-write off v))
    (when (= (logand *p1-latch* #x10) 0)
      (mem-write 8 (+ +xram+ (logand off #x7F)) v)))
  nil)

(defun isa.mcs48::mcs48-io-read8 (port)
  (declare (type u8 port))
  (case port
    (1 *p1-latch*)
    (2 (logior (logand *p2-latch* #x1F) #xE0)) ; no keys pressed (active-low columns = 1)
    (t #xFF)))

(defun isa.mcs48::mcs48-io-write8 (port v)
  (declare (type u8 port) (type u8 v))
  (case port
    (1 (setq *p1-latch* v
             *rom-bank* (logand (logxor v #xFF) 3)))
    (2 (setq *p2-latch* v))
    (t nil))
  nil)
