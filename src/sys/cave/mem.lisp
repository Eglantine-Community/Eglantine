;;;; mem.lisp - CAVE 68000 24-bit memory map, YM2413/MSM6295 audio & JAMMA inputs.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; 68000 memory map:
;;;;   000000h-0FFFFFh   1 MiB Program ROM
;;;;   100000h-10FFFFh  64 KiB Work RAM
;;;;   200000h-207FFFh  32 KiB RGB555 Palette RAM (16384 entries)
;;;;   300000h-30BFFFh  48 KiB 3-layer Tilemap RAM
;;;;   380000h-38001Fh  32 B   Scroll & Video Control Registers
;;;;   400000h-400FFFh   4 KiB Sprite RAM (256 sprites x 16 B)
;;;;   500001h          W      Yamaha YM2413 OPLL Address
;;;;   500003h          W      Yamaha YM2413 OPLL Data
;;;;   500005h          R/W    OKI MSM6295 ADPCM Status / Command
;;;;   600000h-60000Fh  16 B   JAMMA Inputs & DIP switches

(in-package :sys.cave)

(declaim (type u16 *jamma-p1* *jamma-p2* *jamma-sys* *jamma-dip*))
(defparameter *jamma-p1* #xFFFF)
(defparameter *jamma-p2* #xFFFF)
(defparameter *jamma-sys* #xFFFF)
(defparameter *jamma-dip* #xFFFF)

(defun cave-mem-power-on ()
  (setq *jamma-p1* #xFFFF *jamma-p2* #xFFFF *jamma-sys* #xFFFF *jamma-dip* #xFFFF)
  (dotimes (i #x10000) (mem-write 8 (+ +ram+ i) 0))
  nil)

(defun cave-prom-read8 (off)
  (declare (type u32 off))
  (if (> *prom-size* 0)
      (mem-read 8 (+ +prom+ (mod off *prom-size*)))
      0))

(defun cave-read8 (a)
  (declare (type u32 a))
  (let ((addr (logand a #xFFFFFF)))
    (declare (type u32 addr))
    (cond
      ((< addr #x100000) (cave-prom-read8 addr))
      ((and (>= addr #x100000) (< addr #x110000)) (mem-read 8 (+ +ram+ (- addr #x100000))))
      ((and (>= addr #x200000) (< addr #x208000)) (mem-read 8 (+ +palram+ (- addr #x200000))))
      ((and (>= addr #x300000) (< addr #x30C000)) (mem-read 8 (+ +tmap+ (- addr #x300000))))
      ((and (>= addr #x380000) (< addr #x380020))
       (let ((w (aref *vid-regs* (ash (logand addr #x1F) -1))))
         (if (= (logand addr 1) 0) (ash w -8) (logand w #xFF))))
      ((and (>= addr #x400000) (< addr #x401000)) (mem-read 8 (+ +sprram+ (- addr #x400000))))
      ((= addr #x500005) (msm-read-status))
      ((and (>= addr #x600000) (< addr #x600010))
       (let ((w (case (logand addr #x0E) (0 *jamma-p1*) (2 *jamma-p2*) (4 *jamma-sys*) (t *jamma-dip*))))
         (if (= (logand addr 1) 0) (ash w -8) (logand w #xFF))))
      (t #xFF))))

(defun cave-read16 (a)
  (declare (type u32 a))
  (let ((addr (logand a #xFFFFFE)))
    (declare (type u32 addr))
    (logior (ash (cave-read8 addr) 8) (cave-read8 (+ addr 1)))))

(defun cave-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (let ((addr (logand a #xFFFFFF)))
    (declare (type u32 addr))
    (cond
      ((and (>= addr #x100000) (< addr #x110000)) (mem-write 8 (+ +ram+ (- addr #x100000)) v))
      ((and (>= addr #x200000) (< addr #x208000)) (mem-write 8 (+ +palram+ (- addr #x200000)) v))
      ((and (>= addr #x300000) (< addr #x30C000)) (mem-write 8 (+ +tmap+ (- addr #x300000)) v))
      ((and (>= addr #x380000) (< addr #x380020))
       (let* ((idx (ash (logand addr #x1F) -1))
              (cur (aref *vid-regs* idx)))
         (setf (aref *vid-regs* idx)
               (if (= (logand addr 1) 0)
                   (logior (ash (the u16 v) 8) (logand cur #xFF))
                   (logior (logand cur #xFF00) v)))))
      ((and (>= addr #x400000) (< addr #x401000)) (mem-write 8 (+ +sprram+ (- addr #x400000)) v))
      ((= addr #x500001) (ym2413-write-addr v))
      ((= addr #x500003) (ym2413-write-data v))
      ((= addr #x500005) (msm-write v))
      (t nil)))
  nil)

(defun cave-write16 (a v)
  (declare (type u32 a) (type u16 v))
  (let ((addr (logand a #xFFFFFE)))
    (declare (type u32 addr))
    (cave-write8 addr (ash v -8))
    (cave-write8 (+ addr 1) (logand v #xFF)))
  nil)

(defun cave-peek16 (a)
  (declare (type u32 a))
  (cave-read16 a))

;;; ---- 68000 Bus Callbacks (redefining src/isa/m68k/bus.lisp) ------------------------------------

(defun isa.m68k::m68k-bus-read8 (a)
  (declare (type u32 a))
  (let ((v (cave-read8 a))) (cave-cycles +bus-clocks+) v))

(defun isa.m68k::m68k-bus-read16 (a)
  (declare (type u32 a))
  (let ((v (cave-read16 a))) (cave-cycles +bus-clocks+) v))

(defun isa.m68k::m68k-bus-read32 (a)
  (declare (type u32 a))
  (let ((hi (isa.m68k::m68k-bus-read16 a))
        (lo (isa.m68k::m68k-bus-read16 (wrap 32 (+ a 2)))))
    (declare (type u16 hi lo))
    (logior (ash hi 16) lo)))

(defun isa.m68k::m68k-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (cave-write8 a v) (cave-cycles +bus-clocks+) nil)

(defun isa.m68k::m68k-bus-write16 (a v)
  (declare (type u32 a) (type u16 v))
  (cave-write16 a v) (cave-cycles +bus-clocks+) nil)

(defun isa.m68k::m68k-bus-write32 (a v)
  (declare (type u32 a v))
  (isa.m68k::m68k-bus-write16 a (ash v -16))
  (isa.m68k::m68k-bus-write16 (wrap 32 (+ a 2)) (logand v #xFFFF))
  nil)

(defun isa.m68k::m68k-bus-peek16 (a)
  (declare (type u32 a))
  (cave-peek16 a))

(defun isa.m68k::m68k-bus-iack (level ivec)
  (declare (type u8 level) (type u16 ivec) (ignore ivec))
  (when (= level 1)
    (setf (m68k-irq *cpu*) 0))
  +ivec-autovector+)
