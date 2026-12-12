;;;; mem.lisp - MSX1 primary slot banking, keyboard/joystick I/O, and Z80 bus hooks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Primary slot register (i8255 Port A, port A8h):
;;;;   bits 1..0 -> Page 0 (0000h-3FFFh)
;;;;   bits 3..2 -> Page 1 (4000h-7FFFh)
;;;;   bits 5..4 -> Page 2 (8000h-BFFFh)
;;;;   bits 7..6 -> Page 3 (C000h-FFFFh)
;;;; Slot assignment:
;;;;   Slot 0: 32 KiB BIOS ROM (0000h-7FFFh)
;;;;   Slot 1: Cartridge ROM (4000h-BFFFh for <=32 KiB, or 0000h-FFFFh for >32 KiB)
;;;;   Slot 2: Empty (reads FFh)
;;;;   Slot 3: 64 KiB Main RAM (0000h-FFFFh)
;;;;
;;;; Z80 I/O map:
;;;;   98h       TMS9918A VRAM data port (R/W)
;;;;   99h       TMS9918A status (R) / register & address latch (W)
;;;;   A0h       AY-3-8910 register address latch (W)
;;;;   A1h       AY-3-8910 data write (W)
;;;;   A2h       AY-3-8910 data read (R)
;;;;   A8h-ABh   Intel 8255A PPI Ports A, B, C, Control (R/W)

(in-package :sys.msx1)

(declaim (type (simple-array u8 (2)) *msx-joy*)
         (type (simple-array u8 (16)) *msx-keys*))

;; Active-low MSX joystick state (bit 0 Up, 1 Down, 2 Left, 3 Right, 4 Trig A, 5 Trig B)
(defparameter *msx-joy* (make-array 2 :element-type 'u8 :initial-element #xFF))
;; Active-low 11-row MSX keyboard matrix (padded to 16 rows)
(defparameter *msx-keys* (make-array 16 :element-type 'u8 :initial-element #xFF))

(defun msx1-io-power-on ()
  (setf (aref *msx-joy* 0) #xFF (aref *msx-joy* 1) #xFF)
  (dotimes (i 16) (setf (aref *msx-keys* i) #xFF))
  (ay-set-port-a #xFF)
  (ppi-set-in 1 #xFF)
  nil)

(defun msx1-pad-set (player mask)
  "map generic host pad MASK (bits: 0=A, 1=B, 4=Up, 5=Down, 6=Left, 7=Right) to active-low MSX joystick"
  (declare (type u8 player) (type u16 mask))
  (let ((p (logand player 1))
        (j #xFF))
    (declare (type u8 p j))
    (when (logbitp 4 mask) (setq j (logand j #xFE))) ; Up
    (when (logbitp 5 mask) (setq j (logand j #xFD))) ; Down
    (when (logbitp 6 mask) (setq j (logand j #xFB))) ; Left
    (when (logbitp 7 mask) (setq j (logand j #xF7))) ; Right
    (when (logbitp 0 mask) (setq j (logand j #xEF))) ; Trigger A
    (when (logbitp 1 mask) (setq j (logand j #xDF))) ; Trigger B
    (setf (aref *msx-joy* p) j)
    (let ((sel (if (logbitp 6 (ay-port-b-out)) 1 0)))
      (declare (type u8 sel))
      (ay-set-port-a (aref *msx-joy* sel))))
  nil)

(defun msx1-key-row-set (row mask)
  "set active-low keyboard matrix byte MASK for MSX keyboard row ROW (0..15)"
  (declare (type u8 row mask))
  (setf (aref *msx-keys* (logand row #x0F)) mask)
  (ppi-set-in 1 (aref *msx-keys* (logand (ppi-out-c) #x0F)))
  nil)

(defun msx1-slot-of (addr)
  "primary slot number (0..3) selected for 16-bit address ADDR via i8255 Port A"
  (declare (type u16 addr))
  (let ((page (ash addr -14)))
    (declare (type u8 page))
    (logand (ash (ppi-out-a) (- (* page 2))) 3)))

(defun msx1-cart-read (addr)
  "read byte from Cartridge ROM (Slot 1) at 16-bit address ADDR"
  (declare (type u16 addr))
  (cond
    ((= *cart-size* 0) #xFF)
    ((<= *cart-size* #x8000)
     ;; Standard 8/16/32 KiB MSX cartridge lives in pages 1..2 (4000h-BFFFh)
     (if (and (>= addr #x4000) (< addr #xC000))
         (let ((off (- addr #x4000)))
           (declare (type u32 off))
           (mem-read 8 (+ +cart+ (mod off *cart-size*))))
         #xFF))
    (t
     ;; 48/64 KiB ROM mapped linearly from 0000h
     (if (< addr *cart-size*)
         (mem-read 8 (+ +cart+ addr))
         #xFF))))

(defun msx1-read8 (addr)
  "read one byte from MSX1 64 KiB slotted address space"
  (declare (type u16 addr))
  (let ((slot (msx1-slot-of addr)))
    (declare (type u8 slot))
    (case slot
      (0 (if (and (> *bios-size* 0) (< addr *bios-size*))
             (mem-read 8 (+ +bios+ addr))
             #xFF))
      (1 (msx1-cart-read addr))
      (3 (mem-read 8 (+ +ram+ addr)))
      (t #xFF))))

(defun msx1-write8 (addr v)
  "write one byte to MSX1 64 KiB slotted address space (Slot 3 RAM is writable)"
  (declare (type u16 addr) (type u8 v))
  (when (= (msx1-slot-of addr) 3)
    (mem-write 8 (+ +ram+ addr) v))
  nil)

(defun msx1-peek8 (addr)
  "side-effect-free read of MSX1 memory (reads Slot 3 Main RAM when addr is in RAM)"
  (declare (type u16 addr))
  (msx1-read8 addr))

(defun msx1-update-irq ()
  "drive Z80 maskable IRQ line from TMS9918A VBlank interrupt"
  (setf (z80-irq *cpu*) (tms-irq-p))
  nil)

;;; ---- Z80 bus callbacks (redefining src/isa/z80/bus.lisp) -------------------------------------

(defun isa.z80::z80-bus-read8 (a)
  (declare (type u32 a))
  (msx1-read8 (logand a #xFFFF)))

(defun isa.z80::z80-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (msx1-write8 (logand a #xFFFF) v)
  nil)

(defun isa.z80::z80-io-read8 (port)
  (declare (type u32 port))
  (let ((p (logand port #xFF)))
    (declare (type u8 p))
    (cond
      ((= p #x98) (tms-read-data))
      ((= p #x99)
       (let ((s (tms-read-status)))
         (declare (type u8 s))
         (msx1-update-irq)
         s))
      ((= p #xA2)
       (let ((sel (if (logbitp 6 (ay-port-b-out)) 1 0)))
         (declare (type u8 sel))
         (ay-set-port-a (aref *msx-joy* sel))
         (ay-read-data)))
      ((and (>= p #xA8) (<= p #xAB))
       (when (= p #xA9)
         (ppi-set-in 1 (aref *msx-keys* (logand (ppi-out-c) #x0F))))
       (ppi-read (- p #xA8)))
      (t #xFF))))

(defun isa.z80::z80-io-write8 (port v)
  (declare (type u32 port) (type u8 v))
  (let ((p (logand port #xFF)))
    (declare (type u8 p))
    (cond
      ((= p #x98) (tms-write-data v))
      ((= p #x99)
       (tms-write-ctrl v)
       (msx1-update-irq))
      ((= p #xA0) (ay-write-addr v))
      ((= p #xA1)
       (ay-write-data v)
       (let ((sel (if (logbitp 6 (ay-port-b-out)) 1 0)))
         (declare (type u8 sel))
         (ay-set-port-a (aref *msx-joy* sel))))
      ((and (>= p #xA8) (<= p #xAB))
       (ppi-write (- p #xA8) v)
       (ppi-set-in 1 (aref *msx-keys* (logand (ppi-out-c) #x0F))))
      (t nil)))
  nil)
