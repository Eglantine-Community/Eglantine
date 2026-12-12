;;;; mem.lisp - Sega System 16B 68000 24-bit memory map, inputs, sound latch & bus hooks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; 68000 24-bit address space (big-endian):
;;;;   000000h-3FFFFFh  Program ROM (up to 4 MiB)
;;;;   400000h-40FFFFh  64 KiB Tile RAM (4 x 64x32 tilemap pages + scroll regs at 40FF80h)
;;;;   440000h-440FFFh  4 KiB Sprite RAM (128 x 16-byte sprite descriptors)
;;;;   840000h-840FFFh  4 KiB Palette RAM (2048 x 16-bit sBGR555 colours)
;;;;   C40000h-C400FFh  Board I/O inputs (P1/P2/Service/DIPs) & Sound Latch (C40001h)
;;;;   FF0000h-FFFFFFh  64 KiB 68000 Work RAM

(in-package :sys.segas16)

(declaim (type u8 *io-p1* *io-p2* *io-sys* *io-dip1* *io-dip2*))
(defparameter *io-p1* #xFF)
(defparameter *io-p2* #xFF)
(defparameter *io-sys* #xFF)
(defparameter *io-dip1* #xFF)
(defparameter *io-dip2* #xFF)

(defun s16-mem-power-on ()
  (setq *io-p1* #xFF *io-p2* #xFF *io-sys* #xFF *io-dip1* #xFF *io-dip2* #xFF)
  (dotimes (i #x10000)
    (mem-write 8 (+ +ram+ i) 0)
    (mem-write 8 (+ +tileram+ i) 0))
  (dotimes (i #x1000)
    (mem-write 8 (+ +sprram+ i) 0)
    (mem-write 8 (+ +palram+ i) 0))
  nil)

(defun s16-pad-set (player mask)
  (declare (type u8 player) (type u16 mask))
  (let ((b #xFF))
    (declare (type u8 b))
    (when (logbitp 7 mask) (setq b (logand b #xFE))) ; Right
    (when (logbitp 6 mask) (setq b (logand b #xFD))) ; Left
    (when (logbitp 5 mask) (setq b (logand b #xFB))) ; Down
    (when (logbitp 4 mask) (setq b (logand b #xF7))) ; Up
    (when (logbitp 0 mask) (setq b (logand b #xEF))) ; B1
    (when (logbitp 1 mask) (setq b (logand b #xDF))) ; B2
    (when (logbitp 2 mask) (setq b (logand b #xBF))) ; B3
    (if (= (logand player 1) 0) (setq *io-p1* b) (setq *io-p2* b)))
  nil)

(defun prom-read8 (off)
  (declare (type u32 off))
  (if (> *prom-size* 0)
      (mem-read 8 (+ +prom+ (if (< off *prom-size*) off (mod off *prom-size*))))
      #xFF))

(defun s16-read8 (a)
  (declare (type u32 a))
  (let ((addr (logand a #xFFFFFF)))
    (declare (type u32 addr))
    (cond
      ((< addr #x400000) (prom-read8 addr))
      ((and (>= addr #x400000) (< addr #x410000))
       (mem-read 8 (+ +tileram+ (logand addr #xFFFF))))
      ((and (>= addr #x440000) (< addr #x441000))
       (mem-read 8 (+ +sprram+ (logand addr #x0FFF))))
      ((and (>= addr #x840000) (< addr #x841000))
       (mem-read 8 (+ +palram+ (logand addr #x0FFF))))
      ((and (>= addr #xC40000) (< addr #xC40100))
       (case (logand addr #x0F)
         (1 *io-sys*)
         (3 *io-p1*)
         (5 *io-p2*)
         (7 *io-dip1*)
         (9 *io-dip2*)
         (t #xFF)))
      ((>= addr #xFF0000)
       (mem-read 8 (+ +ram+ (logand addr #xFFFF))))
      (t #xFF))))

(defun s16-read16 (a)
  (declare (type u32 a))
  (let ((addr (logand a #xFFFFFE)))
    (declare (type u32 addr))
    (logior (ash (s16-read8 addr) 8)
            (s16-read8 (wrap 32 (+ addr 1))))))

(defun s16-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (let ((addr (logand a #xFFFFFF)))
    (declare (type u32 addr))
    (cond
      ((and (>= addr #x400000) (< addr #x410000))
       (mem-write 8 (+ +tileram+ (logand addr #xFFFF)) v))
      ((and (>= addr #x440000) (< addr #x441000))
       (mem-write 8 (+ +sprram+ (logand addr #x0FFF)) v))
      ((and (>= addr #x840000) (< addr #x841000))
       (mem-write 8 (+ +palram+ (logand addr #x0FFF)) v))
      ((and (>= addr #xC40000) (< addr #xC40100))
       (when (or (= (logand addr #x0F) 1) (= (logand addr #x0F) 0))
         (z80-catch-up)
         (setq *sound-cmd* v)
         ;; Latch rising edge on Z80 NMI (cleared by z80-catch-up once Z80 steps)
         (setf (z80-nmi *z80*) 1)))
      ((>= addr #xFF0000)
       (mem-write 8 (+ +ram+ (logand addr #xFFFF)) v))
      (t nil)))
  nil)

(defun s16-write16 (a v)
  (declare (type u32 a) (type u16 v))
  (let ((addr (logand a #xFFFFFE)))
    (declare (type u32 addr))
    (s16-write8 addr (ash v -8))
    (s16-write8 (wrap 32 (+ addr 1)) (logand v #xFF)))
  nil)

(defun s16-peek16 (a)
  (declare (type u32 a))
  (s16-read16 a))

;;; ---- 68000 bus callbacks (redefining src/isa/m68k/bus.lisp) ----------------------------------

(defun isa.m68k::m68k-bus-read8 (a)
  (declare (type u32 a))
  (let ((v (s16-read8 a)))
    (declare (type u8 v))
    (s16-cycles +bus-clocks+)
    v))

(defun isa.m68k::m68k-bus-read16 (a)
  (declare (type u32 a))
  (let ((v (s16-read16 a)))
    (declare (type u16 v))
    (s16-cycles +bus-clocks+)
    v))

(defun isa.m68k::m68k-bus-read32 (a)
  (declare (type u32 a))
  (let ((hi (isa.m68k::m68k-bus-read16 a))
        (lo (isa.m68k::m68k-bus-read16 (wrap 32 (+ a 2)))))
    (declare (type u16 hi lo))
    (logior (ash hi 16) lo)))

(defun isa.m68k::m68k-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (s16-write8 a v)
  (s16-cycles +bus-clocks+)
  nil)

(defun isa.m68k::m68k-bus-write16 (a v)
  (declare (type u32 a) (type u16 v))
  (s16-write16 a v)
  (s16-cycles +bus-clocks+)
  nil)

(defun isa.m68k::m68k-bus-write32 (a v)
  (declare (type u32 a v))
  (isa.m68k::m68k-bus-write16 a (ash v -16))
  (isa.m68k::m68k-bus-write16 (wrap 32 (+ a 2)) (logand v #xFFFF))
  nil)

(defun isa.m68k::m68k-bus-peek16 (a)
  (declare (type u32 a))
  (s16-peek16 a))

(defun isa.m68k::m68k-bus-iack (level ivec)
  (declare (type u8 level) (type u16 ivec) (ignore ivec))
  (when (= level 4)
    (setf (m68k-irq *cpu*) 0))
  +ivec-autovector+)
