;;;; z80bus.lisp - CPS-1 Z80 sound CPU (4 MHz): banked Sound ROM, 2 KiB RAM, YM2151 & MSM6295.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Z80 memory map:
;;;;   0000h-7FFFh  Fixed 32 KiB Sound ROM
;;;;   8000h-BFFFh  Banked 16 KiB Sound ROM (bank reg at F004h)
;;;;   D000h-D7FFh  2 KiB Z80 Work RAM
;;;;   F000h        YM2151 register address (W)
;;;;   F001h        YM2151 data (W) / status (R)
;;;;   F002h        OKI MSM6295 command (W) / status (R)
;;;;   F004h        Sound ROM bank select (W)
;;;;   F008h        Sound command latch from 68000 (R)
;;;;   F00Ah        Sound fade latch from 68000 (R)

(in-package :sys.cps1)

(declaim (type u64 *z80-master*)
         (type u8 *sound-cmd* *sound-fade* *z80-bank*))

(defparameter *z80-master* 0)
(defparameter *sound-cmd* 0)
(defparameter *sound-fade* 0)
(defparameter *z80-bank* 0)

(defun z80-power-on ()
  (z80-reset *z80*)
  (setq *z80-master* 0 *z80-insns* 0 *sound-cmd* 0 *sound-fade* 0 *z80-bank* 0)
  (dotimes (i #x800) (mem-write 8 (+ +zram+ i) 0))
  nil)

(defun z80-catch-up ()
  "run the Z80 sound CPU up to *NOW* when a Sound ROM is loaded"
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
                  *z80-master* (+ *z80-master* (* (- (z80-cycles cpu) before) +z80-clocks+)))))))
  nil)

(defun z80-srom-read (off)
  (declare (type u32 off))
  (if (> *srom-size* 0)
      (mem-read 8 (+ +srom+ (mod off *srom-size*)))
      #x76))

;;; ---- Z80 bus callbacks (redefining src/isa/z80/bus.lisp) -------------------------------------

(defun isa.z80::z80-bus-read8 (a)
  (declare (type u32 a))
  (let ((z (logand a #xFFFF)))
    (declare (type u16 z))
    (cond
      ((< z #x8000) (z80-srom-read z))
      ((< z #xC000) (z80-srom-read (+ #x8000 (* *z80-bank* #x4000) (logand z #x3FFF))))
      ((and (>= z #xD000) (< z #xD800)) (mem-read 8 (+ +zram+ (logand z #x7FF))))
      ((= z #xF001) (ym2151-read-status))
      ((= z #xF002) (msm-read-status))
      ((= z #xF008) *sound-cmd*)
      ((= z #xF00A) *sound-fade*)
      (t #xFF))))

(defun isa.z80::z80-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (let ((z (logand a #xFFFF)))
    (declare (type u16 z))
    (cond
      ((and (>= z #xD000) (< z #xD800)) (mem-write 8 (+ +zram+ (logand z #x7FF)) v))
      ((= z #xF000) (ym2151-write-addr v))
      ((= z #xF001)
       (ym2151-write-data v)
       (setf (z80-irq *z80*) (ym2151-irq-p)))
      ((= z #xF002) (msm-write v))
      ((= z #xF004) (setq *z80-bank* (logand v #x0F)))
      (t nil)))
  nil)

(defun isa.z80::z80-io-read8 (port)
  (declare (type u32 port) (ignore port))
  #xFF)

(defun isa.z80::z80-io-write8 (port v)
  (declare (type u32 port) (type u8 v) (ignore port v))
  nil)
