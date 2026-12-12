;;;; mem.lisp - Toaplan 1 68000 24-bit memory map, video/sound/JAMMA wiring.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; 68000 memory map:
;;;;   000000h-07FFFFh  512 KiB Program ROM
;;;;   080000h-08FFFFh   64 KiB Work RAM
;;;;   0C0000h-0C07FFh    2 KiB RGB555 Palette RAM (1024 entries)
;;;;   100000h-10FFFFh   64 KiB 4-layer Tilemap RAM
;;;;   140000h-1407FFh    2 KiB Sprite RAM (128 sprites)
;;;;   180000h-18001Fh   32 B   Scroll & Video Control Registers
;;;;   1C0000h-1C07FFh    2 KiB Shared 68000/Z80 Sound RAM
;;;;   1E0000h-1E000Fh   16 B   JAMMA Inputs & DIP switches

(in-package :sys.toaplan1)

(declaim (type u16 *jamma-p1* *jamma-p2* *jamma-sys* *jamma-dip*))
(defparameter *jamma-p1* #xFFFF)
(defparameter *jamma-p2* #xFFFF)
(defparameter *jamma-sys* #xFFFF)
(defparameter *jamma-dip* #xFFFF)

(defun tp1-mem-power-on ()
  (setq *jamma-p1* #xFFFF *jamma-p2* #xFFFF *jamma-sys* #xFFFF *jamma-dip* #xFFFF)
  (dotimes (i #x10000) (mem-write 8 (+ +ram+ i) 0))
  nil)

(defun tp1-prom-read8 (off)
  (declare (type u32 off))
  (if (> *prom-size* 0)
      (mem-read 8 (+ +prom+ (mod off *prom-size*)))
      0))

(defun tp1-read8 (a)
  (declare (type u32 a))
  (let ((addr (logand a #xFFFFFF)))
    (declare (type u32 addr))
    (cond
      ((< addr #x080000) (tp1-prom-read8 addr))
      ((and (>= addr #x080000) (< addr #x090000)) (mem-read 8 (+ +ram+ (- addr #x080000))))
      ((and (>= addr #x0C0000) (< addr #x0C0800)) (mem-read 8 (+ +palram+ (- addr #x0C0000))))
      ((and (>= addr #x100000) (< addr #x110000)) (mem-read 8 (+ +tmap+ (- addr #x100000))))
      ((and (>= addr #x140000) (< addr #x140800)) (mem-read 8 (+ +sprram+ (- addr #x140000))))
      ((and (>= addr #x180000) (< addr #x180020))
       (let ((w (aref *vid-regs* (ash (logand addr #x1F) -1))))
         (if (= (logand addr 1) 0) (ash w -8) (logand w #xFF))))
      ((and (>= addr #x1C0000) (< addr #x1C0800))
       (z80-catch-up)
       (mem-read 8 (+ +shram+ (- addr #x1C0000))))
      ((and (>= addr #x1E0000) (< addr #x1E0010))
       (let ((w (case (logand addr #x0E) (0 *jamma-p1*) (2 *jamma-p2*) (4 *jamma-sys*) (t *jamma-dip*))))
         (if (= (logand addr 1) 0) (ash w -8) (logand w #xFF))))
      (t #xFF))))

(defun tp1-read16 (a)
  (declare (type u32 a))
  (let ((addr (logand a #xFFFFFE)))
    (declare (type u32 addr))
    (logior (ash (tp1-read8 addr) 8) (tp1-read8 (+ addr 1)))))

(defun tp1-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (let ((addr (logand a #xFFFFFF)))
    (declare (type u32 addr))
    (cond
      ((and (>= addr #x080000) (< addr #x090000)) (mem-write 8 (+ +ram+ (- addr #x080000)) v))
      ((and (>= addr #x0C0000) (< addr #x0C0800)) (mem-write 8 (+ +palram+ (- addr #x0C0000)) v))
      ((and (>= addr #x100000) (< addr #x110000)) (mem-write 8 (+ +tmap+ (- addr #x100000)) v))
      ((and (>= addr #x140000) (< addr #x140800)) (mem-write 8 (+ +sprram+ (- addr #x140000)) v))
      ((and (>= addr #x180000) (< addr #x180020))
       (let* ((idx (ash (logand addr #x1F) -1))
              (cur (aref *vid-regs* idx)))
         (setf (aref *vid-regs* idx)
               (if (= (logand addr 1) 0)
                   (logior (ash (the u16 v) 8) (logand cur #xFF))
                   (logior (logand cur #xFF00) v)))))
      ((and (>= addr #x1C0000) (< addr #x1C0800))
       (z80-catch-up)
       (mem-write 8 (+ +shram+ (- addr #x1C0000)) v))
      (t nil)))
  nil)

(defun tp1-write16 (a v)
  (declare (type u32 a) (type u16 v))
  (let ((addr (logand a #xFFFFFE)))
    (declare (type u32 addr))
    (tp1-write8 addr (ash v -8))
    (tp1-write8 (+ addr 1) (logand v #xFF)))
  nil)

(defun tp1-peek16 (a)
  (declare (type u32 a))
  (tp1-read16 a))

;;; ---- 68000 Bus Callbacks (redefining src/isa/m68k/bus.lisp) ------------------------------------

(defun isa.m68k::m68k-bus-read8 (a)
  (declare (type u32 a))
  (let ((v (tp1-read8 a))) (tp1-cycles +bus-clocks+) v))

(defun isa.m68k::m68k-bus-read16 (a)
  (declare (type u32 a))
  (let ((v (tp1-read16 a))) (tp1-cycles +bus-clocks+) v))

(defun isa.m68k::m68k-bus-read32 (a)
  (declare (type u32 a))
  (let ((hi (isa.m68k::m68k-bus-read16 a))
        (lo (isa.m68k::m68k-bus-read16 (wrap 32 (+ a 2)))))
    (declare (type u16 hi lo))
    (logior (ash hi 16) lo)))

(defun isa.m68k::m68k-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (tp1-write8 a v) (tp1-cycles +bus-clocks+) nil)

(defun isa.m68k::m68k-bus-write16 (a v)
  (declare (type u32 a) (type u16 v))
  (tp1-write16 a v) (tp1-cycles +bus-clocks+) nil)

(defun isa.m68k::m68k-bus-write32 (a v)
  (declare (type u32 a v))
  (isa.m68k::m68k-bus-write16 a (ash v -16))
  (isa.m68k::m68k-bus-write16 (wrap 32 (+ a 2)) (logand v #xFFFF))
  nil)

(defun isa.m68k::m68k-bus-peek16 (a)
  (declare (type u32 a))
  (tp1-peek16 a))

(defun isa.m68k::m68k-bus-iack (level ivec)
  (declare (type u8 level) (type u16 ivec) (ignore ivec))
  (when (= level 4)
    (setf (m68k-irq *cpu*) 0))
  +ivec-autovector+)
