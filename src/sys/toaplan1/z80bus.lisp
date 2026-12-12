;;;; z80bus.lisp - Toaplan 1 Z80 sound CPU, shared 2 KiB RAM & YM2151 OPM bus.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Z80 memory map:
;;;;   0000h-7FFFh  Sound ROM (32 KiB)
;;;;   8000h-87FFh  Shared 2 KiB RAM with 68000
;;;;   C000h        YM2151 OPM Address (W)
;;;;   C001h        YM2151 OPM Data (W) / Status (R)

(in-package :sys.toaplan1)

(declaim (type u64 *z80-master*))
(defparameter *z80-master* 0)

(defun z80-power-on ()
  (z80-reset *z80*)
  (setq *z80-master* 0 *z80-insns* 0)
  (dotimes (i #x0800) (mem-write 8 (+ +shram+ i) 0))
  nil)

(defun z80-catch-up ()
  (if (= *srom-size* 0)
      (setq *z80-master* *now*)
      (let ((cpu *z80*) (target *now*))
        (declare (type z80 cpu) (type u64 target))
        (loop while (< *z80-master* target) do
          (setf (z80-irq cpu) (ym2151-irq-p))
          (let ((before (z80-cycles cpu)))
            (declare (type u64 before))
            (z80-step cpu)
            (setq *z80-insns* (wrap 64 (+ *z80-insns* 1))
                  *z80-master* (+ *z80-master* (* (max 4 (- (z80-cycles cpu) before)) +z80-clocks+)))))))
  nil)

(defun z80-srom-read (off)
  (declare (type u32 off))
  (if (> *srom-size* 0)
      (mem-read 8 (+ +srom+ (mod off *srom-size*)))
      #x76))

;;; ---- Z80 Bus Callbacks (redefining src/isa/z80/bus.lisp) ---------------------------------------

(defun isa.z80::z80-bus-read8 (a)
  (declare (type u32 a))
  (let ((z (logand a #xFFFF)))
    (declare (type u16 z))
    (cond
      ((< z #x8000) (z80-srom-read z))
      ((and (>= z #x8000) (< z #x8800)) (mem-read 8 (+ +shram+ (- z #x8000))))
      ((= z #xC001) (ym2151-read-status))
      (t #xFF))))

(defun isa.z80::z80-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (let ((z (logand a #xFFFF)))
    (declare (type u16 z))
    (cond
      ((and (>= z #x8000) (< z #x8800)) (mem-write 8 (+ +shram+ (- z #x8000)) v))
      ((= z #xC000) (ym2151-write-addr v))
      ((= z #xC001)
       (ym2151-write-data v)
       (setf (z80-irq *z80*) (ym2151-irq-p)))
      (t nil)))
  nil)

(defun isa.z80::z80-io-read8 (port)
  (declare (type u32 port) (ignore port))
  #xFF)

(defun isa.z80::z80-io-write8 (port v)
  (declare (type u32 port) (type u8 v) (ignore port v))
  nil)
