;;;; mem.lisp - ColecoVision memory map, dual-mode controller ports, and Z80 bus hooks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Z80 memory map:
;;;;   0000h-1FFFh   8 KiB BIOS ROM (or built-in NMI/RST trampoline when no BIOS)
;;;;   6000h-7FFFh   1 KiB Work RAM mirrored 8x (addr & 03FFh)
;;;;   8000h-FFFFh   32 KiB Cartridge ROM
;;;;
;;;; Z80 I/O map (decoded by A7..A5):
;;;;   W 80h-9Fh     select keypad mode (*ctrl-mode* = 0)
;;;;   R/W A0h-BFh   TMS9918A VDP (bit 0 = 0 Data, bit 0 = 1 Status/Control; VBlank -> Z80 NMI)
;;;;   W C0h-DFh     select joystick mode (*ctrl-mode* = 1)
;;;;   W E0h-FFh     SN76489 PSG write
;;;;   R E0h-FFh     Controller read (bit 1 = 0 Player 1, bit 1 = 1 Player 2)

(in-package :sys.coleco)

(declaim (type (simple-array u8 (2)) *joy-state* *key-state*))

;; Active-low joystick (bit 0 Up, 1 Right, 2 Down, 3 Left, 6 Fire L) and keypad (bits 3..0 code, 6 Fire R)
(defparameter *joy-state* (make-array 2 :element-type 'u8 :initial-element #xFF))
(defparameter *key-state* (make-array 2 :element-type 'u8 :initial-element #xFF))

(defun coleco-io-power-on ()
  (setf (aref *joy-state* 0) #xFF (aref *joy-state* 1) #xFF
        (aref *key-state* 0) #xFF (aref *key-state* 1) #xFF)
  (setq *ctrl-mode* 1)
  nil)

(defun coleco-pad-set (player mask)
  "map generic host pad MASK (0=A/FireL, 1=B/FireR, 4=Up, 5=Down, 6=Left, 7=Right) to ColecoVision controller"
  (declare (type u8 player) (type u16 mask))
  (let ((p (logand player 1))
        (j #xFF)
        (k (logior (logand (aref *key-state* (logand player 1)) #xBF) #x40)))
    (declare (type u8 p j k))
    (when (logbitp 4 mask) (setq j (logand j #xFE))) ; Up (bit 0)
    (when (logbitp 7 mask) (setq j (logand j #xFD))) ; Right (bit 1)
    (when (logbitp 5 mask) (setq j (logand j #xFB))) ; Down (bit 2)
    (when (logbitp 6 mask) (setq j (logand j #xF7))) ; Left (bit 3)
    (when (logbitp 0 mask) (setq j (logand j #xBF))) ; Left Fire (bit 6)
    (when (logbitp 1 mask) (setq k (logand k #xBF))) ; Right Fire (bit 6 in keypad mode)
    (setf (aref *joy-state* p) j
          (aref *key-state* p) k))
  nil)

(defun coleco-keypad-set (player code)
  "set ColecoVision 4-bit keypad CODE (0..15; 15 = released) for PLAYER (0..1)"
  (declare (type u8 player code))
  (let ((p (logand player 1)))
    (declare (type u8 p))
    (setf (aref *key-state* p) (logior (logand (aref *key-state* p) #xF0) (logand code #x0F))))
  nil)

(defun coleco-read8 (addr)
  "read one byte from ColecoVision 64 KiB memory map"
  (declare (type u16 addr))
  (cond
    ((< addr #x2000) (mem-read 8 (+ +bios+ addr)))
    ((and (>= addr #x6000) (< addr #x8000))
     (mem-read 8 (+ +ram+ (logand addr #x03FF))))
    ((>= addr #x8000)
     (let ((off (- addr #x8000)))
       (declare (type u32 off))
       (if (> *cart-size* 0)
           (mem-read 8 (+ +cart+ (mod off *cart-size*)))
           #xFF)))
    (t #xFF)))

(defun coleco-write8 (addr v)
  "write one byte to ColecoVision 64 KiB memory map (1 KiB RAM mirrored 6000h-7FFFh)"
  (declare (type u16 addr) (type u8 v))
  (when (and (>= addr #x6000) (< addr #x8000))
    (mem-write 8 (+ +ram+ (logand addr #x03FF)) v))
  nil)

(defun coleco-peek8 (addr)
  (declare (type u16 addr))
  (coleco-read8 addr))

(defun coleco-update-nmi ()
  "wire TMS9918A VBlank interrupt line directly to Z80 NMI"
  (setf (z80-nmi *cpu*) (tms-irq-p))
  nil)

;;; ---- Z80 bus callbacks (redefining src/isa/z80/bus.lisp) -------------------------------------

(defun isa.z80::z80-bus-read8 (a)
  (declare (type u32 a))
  (coleco-read8 (logand a #xFFFF)))

(defun isa.z80::z80-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (coleco-write8 (logand a #xFFFF) v)
  nil)

(defun isa.z80::z80-io-read8 (port)
  (declare (type u32 port))
  (let ((p (logand port #xFF))
        (grp (logand port #xE0)))
    (declare (type u8 p grp))
    (cond
      ((= grp #xA0)
       (if (= (logand p 1) 0)
           (tms-read-data)
           (let ((s (tms-read-status)))
             (declare (type u8 s))
             (coleco-update-nmi)
             s)))
      ((= grp #xE0)
       (let ((pl (if (logbitp 1 p) 1 0)))
         (declare (type u8 pl))
         (if (= *ctrl-mode* 1)
             (aref *joy-state* pl)
             (aref *key-state* pl))))
      (t #xFF))))

(defun isa.z80::z80-io-write8 (port v)
  (declare (type u32 port) (type u8 v))
  (let ((p (logand port #xFF))
        (grp (logand port #xE0)))
    (declare (type u8 p grp))
    (cond
      ((= grp #x80) (setq *ctrl-mode* 0))
      ((= grp #xA0)
       (if (= (logand p 1) 0)
           (tms-write-data v)
           (progn (tms-write-ctrl v) (coleco-update-nmi))))
      ((= grp #xC0) (setq *ctrl-mode* 1))
      ((= grp #xE0) (sn-write v))
      (t nil)))
  nil)
