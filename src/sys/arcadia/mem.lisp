;;;; mem.lisp - Arcadia 2001 15-bit memory map, UVI/RAM, keypad & Signetics 2650 hooks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.arcadia)

(defun arc-pad-set (player mask)
  (declare (type u8 player) (type u8 mask))
  (if (= (logand player 1) 0)
      (setq *pad1* mask)
      (setq *pad2* mask))
  nil)

(defun arc-read8 (addr)
  (declare (type u32 addr))
  (let ((a (logand addr #x7FFF)))
    (declare (type u32 a))
    (cond
      ((< a #x1000) (mem-read 8 (+ +cart-rom+ a)))
      ((and (>= a #x1800) (< a #x1B00))
       (let ((off (- a #x1800)))
         (declare (type u32 off))
         (cond
           ((= off #xFE) *pad1*)
           ((= off #x100) *pad2*)
           ((= off #xFF) (logior (if (/= *vblank-flag* 0) #x80 0)
                                 (logand (mem-read 8 (+ +uvi-ram+ #xFF)) #x0F)))
           (t (mem-read 8 (+ +uvi-ram+ off))))))
      ((and (>= a #x2000) (< a #x3000))
       (if (> *rom-size* #x1000)
           (mem-read 8 (+ +cart-rom+ #x1000 (- a #x2000)))
           #xFF))
      (t #xFF))))

(defun arc-write8 (addr v)
  (declare (type u32 addr) (type u8 v))
  (let ((a (logand addr #x7FFF)))
    (declare (type u32 a))
    (when (and (>= a #x1800) (< a #x1B00))
      (mem-write 8 (+ +uvi-ram+ (- a #x1800)) v)))
  nil)

(defun arc-peek8 (addr)
  (declare (type u32 addr))
  (arc-read8 addr))

;;; ---- Signetics 2650 Bus Callbacks (redefining src/isa/s2650/bus.lisp) --------------------

(defun isa.s2650::s2650-read8 (a)
  (declare (type u32 a))
  (arc-read8 a))

(defun isa.s2650::s2650-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (arc-write8 a v)
  nil)

(defun isa.s2650::s2650-io-read8 (port)
  (declare (type u32 port))
  (if (= port +io-data+) *pad1* *pad2*))

(defun isa.s2650::s2650-io-write8 (port v)
  (declare (type u32 port) (type u8 v) (ignore port v))
  nil)

(defun isa.s2650::s2650-sense-read ()
  *vblank-flag*)

(defun isa.s2650::s2650-flag-write (bit)
  (declare (type u8 bit))
  (setq *flag-out* (logand bit 1))
  nil)
