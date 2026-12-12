;;;; mem.lisp - SG-1000 memory map, i8255 joystick ports, and Z80 bus hooks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Z80 memory map:
;;;;   0000h-BFFFh  Cartridge ROM (up to 48 KiB; smaller ROMs mirror)
;;;;   C000h-FFFFh  1 KiB Work RAM (C000h-C3FFh mirrored across 16 KiB)
;;;;
;;;; Z80 I/O map:
;;;;   40h-7Fh      SN76489 PSG (write)
;;;;   80h-BFh      TMS9918A VDP (even = VRAM data BEh, odd = status/ctrl BFh)
;;;;   C0h-FFh      Intel 8255A PPI (DCh = Port A, DDh = Port B, DEh = Port C, DFh = Ctrl)

(in-package :sys.sg1000)

(declaim (type u8 *sg-port-a* *sg-port-b*))
(defparameter *sg-port-a* #xFF)
(defparameter *sg-port-b* #xFF)

(defun sg1000-io-power-on ()
  (setq *sg-port-a* #xFF *sg-port-b* #xFF)
  (ppi-set-in 0 #xFF)
  (ppi-set-in 1 #xFF)
  (ppi-set-in 2 #xFF)
  nil)

(defun sg1000-pad-set (player mask)
  "map generic host pad MASK (0=A, 1=B, 4=Up, 5=Down, 6=Left, 7=Right) to active-low SG-1000 PPI ports"
  (declare (type u8 player) (type u16 mask))
  (if (= (logand player 1) 0)
      (let ((a (logior (logand *sg-port-a* #xC0) #x3F)))
        (declare (type u8 a))
        (when (logbitp 4 mask) (setq a (logand a #xFE))) ; P1 Up
        (when (logbitp 5 mask) (setq a (logand a #xFD))) ; P1 Down
        (when (logbitp 6 mask) (setq a (logand a #xFB))) ; P1 Left
        (when (logbitp 7 mask) (setq a (logand a #xF7))) ; P1 Right
        (when (logbitp 0 mask) (setq a (logand a #xEF))) ; P1 B1
        (when (logbitp 1 mask) (setq a (logand a #xDF))) ; P1 B2
        (setq *sg-port-a* a))
      (let ((a (logior (logand *sg-port-a* #x3F) #xC0))
            (b #xFF))
        (declare (type u8 a b))
        (when (logbitp 4 mask) (setq a (logand a #xBF))) ; P2 Up
        (when (logbitp 5 mask) (setq a (logand a #x7F))) ; P2 Down
        (when (logbitp 6 mask) (setq b (logand b #xFE))) ; P2 Left
        (when (logbitp 7 mask) (setq b (logand b #xFD))) ; P2 Right
        (when (logbitp 0 mask) (setq b (logand b #xFB))) ; P2 B1
        (when (logbitp 1 mask) (setq b (logand b #xF7))) ; P2 B2
        (setq *sg-port-a* a *sg-port-b* b)))
  (ppi-set-in 0 *sg-port-a*)
  (ppi-set-in 1 *sg-port-b*)
  nil)

(defun sg1000-read8 (addr)
  (declare (type u16 addr))
  (cond
    ((< addr #xC000)
     (if (> *cart-size* 0)
         (mem-read 8 (+ +cart+ (mod addr *cart-size*)))
         #xFF))
    (t (mem-read 8 (+ +ram+ (logand addr #x03FF))))))

(defun sg1000-write8 (addr v)
  (declare (type u16 addr) (type u8 v))
  (when (>= addr #xC000)
    (mem-write 8 (+ +ram+ (logand addr #x03FF)) v))
  nil)

(defun sg1000-update-irq ()
  (setf (z80-irq *cpu*) (tms-irq-p))
  nil)

;;; ---- Z80 bus callbacks (redefining src/isa/z80/bus.lisp) -------------------------------------

(defun isa.z80::z80-bus-read8 (a)
  (declare (type u32 a))
  (sg1000-read8 (logand a #xFFFF)))

(defun isa.z80::z80-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (sg1000-write8 (logand a #xFFFF) v)
  nil)

(defun isa.z80::z80-io-read8 (port)
  (declare (type u32 port))
  (let ((p (logand port #xFF)))
    (declare (type u8 p))
    (cond
      ((and (>= p #x80) (< p #xC0))
       (if (logbitp 0 p)
           (let ((s (tms-read-status)))
             (declare (type u8 s))
             (sg1000-update-irq)
             s)
           (tms-read-data)))
      ((>= p #xC0)
       (ppi-read (logand p 3)))
      (t #xFF))))

(defun isa.z80::z80-io-write8 (port v)
  (declare (type u32 port) (type u8 v))
  (let ((p (logand port #xFF)))
    (declare (type u8 p))
    (cond
      ((and (>= p #x40) (< p #x80))
       (sn-write v))
      ((and (>= p #x80) (< p #xC0))
       (if (logbitp 0 p)
           (progn (tms-write-ctrl v) (sg1000-update-irq))
           (tms-write-data v)))
      ((>= p #xC0)
       (ppi-write (logand p 3) v))
      (t nil)))
  nil)
