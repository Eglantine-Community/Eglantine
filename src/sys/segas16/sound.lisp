;;;; sound.lisp - Sega System 16B Z80 sound CPU subsystem (YM2151 OPM + 68k command latch).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Z80 sound CPU (4 MHz):
;;;;   0000h-7FFFh  Sound Program ROM (32 KiB)
;;;;   8000h-BFFFh  Banked Sound ROM (16 KiB)
;;;;   E800h        68000 -> Z80 sound command latch (read)
;;;;   F800h-FFFFh  2 KiB Z80 Sound RAM
;;;;   I/O ports:
;;;;     00h / 01h  YM2151 OPM address / data+status
;;;;     E8h        Sound command latch (read)

(in-package :sys.segas16)

(declaim (type u8 *sound-cmd* *sound-nmi* *sound-bank*)
         (type u64 *z80-now*))

(defparameter *sound-cmd* 0)
(defparameter *sound-nmi* 0)
(defparameter *sound-bank* 0)
(defparameter *z80-now* 0)

(defun z80-power-on ()
  (dotimes (i #x800) (mem-write 8 (+ +zram+ i) 0))
  (setq *sound-cmd* 0 *sound-nmi* 0 *sound-bank* 0 *z80-now* 0)
  (z80-reset *z80*)
  (setf (z80-sp *z80*) #xFFF0)
  nil)

(defun s16-z80-read8 (addr)
  (declare (type u16 addr))
  (cond
    ((< addr #x8000)
     (if (> *srom-size* 0)
         (mem-read 8 (+ +srom+ (mod addr *srom-size*)))
         #x76)) ; HALT if no sound ROM loaded
    ((< addr #xC000)
     (if (> *srom-size* 0)
         (let ((off (+ (* (the u32 *sound-bank*) #x4000) (logand addr #x3FFF))))
           (declare (type u32 off))
           (mem-read 8 (+ +srom+ (mod off *srom-size*))))
         #x76))
    ((= addr #xE800) *sound-cmd*)
    ((>= addr #xF800)
     (mem-read 8 (+ +zram+ (logand addr #x07FF))))
    (t #xFF)))

(defun s16-z80-write8 (addr v)
  (declare (type u16 addr) (type u8 v))
  (cond
    ((>= addr #xF800)
     (mem-write 8 (+ +zram+ (logand addr #x07FF)) v))
    (t nil))
  nil)

(defun isa.z80::z80-bus-read8 (a)
  (declare (type u32 a))
  (s16-z80-read8 (logand a #xFFFF)))

(defun isa.z80::z80-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (s16-z80-write8 (logand a #xFFFF) v)
  nil)

(defun isa.z80::z80-io-read8 (port)
  (declare (type u32 port))
  (let ((p (logand port #xFF)))
    (declare (type u8 p))
    (cond
      ((or (= p #x00) (= p #x01)) (ym2151-read-status))
      ((= p #xE8) *sound-cmd*)
      (t #xFF))))

(defun isa.z80::z80-io-write8 (port v)
  (declare (type u32 port) (type u8 v))
  (let ((p (logand port #xFF)))
    (declare (type u8 p))
    (cond
      ((= p #x00) (ym2151-write-addr v))
      ((= p #x01) (ym2151-write-data v))
      ((= p #xE0) (setq *sound-bank* (logand v #x07)))
      (t nil)))
  nil)

(defun z80-catch-up ()
  "advance the 4 MHz Z80 sound CPU and YM2151 audio up to master clock *now*"
  (when (> *now* *z80-now*)
    (let ((delta (the u32 (- *now* *z80-now*))))
      (declare (type u32 delta))
      (s16-audio-advance delta)
      (setf (z80-irq *z80*) (ym2151-irq-p))
      (when (> *srom-size* 0)
        (let ((z *z80*))
          (declare (type z80 z))
          (loop while (< *z80-now* *now*) do
            (let ((c0 (z80-cycles z)))
              (declare (type u64 c0))
              (z80-step z)
              (when (= (z80-nmi z) 1) (setf (z80-nmi z) 0))
              (let ((dt (max 4 (the u32 (- (z80-cycles z) c0)))))
                (declare (type u32 dt))
                (setq *z80-insns* (wrap 64 (+ *z80-insns* 1))
                      *z80-now* (+ *z80-now* (* dt +z80-clocks+))))))))
      (setq *z80-now* *now*)))
  nil)
