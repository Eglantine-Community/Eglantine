;;;; mem.lisp - Sega Master System memory map, Sega mapper, joypads and Z80 bus hooks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.sms)

(declaim (type u8 *bank0* *bank1* *bank2* *ram-ctrl* *pad-dc* *pad-dd*))
(defparameter *bank0* 0)
(defparameter *bank1* 1)
(defparameter *bank2* 2)
(defparameter *ram-ctrl* 0)
(defparameter *pad-dc* #xFF)
(defparameter *pad-dd* #xFF)

(defun sms-mem-power-on ()
  (setq *bank0* 0 *bank1* 1 *bank2* 2 *ram-ctrl* 0 *pad-dc* #xFF *pad-dd* #xFF)
  nil)

(defun sms-pad-set (player mask)
  "map generic host pad MASK (0=A, 1=B, 4=Up, 5=Down, 6=Left, 7=Right) to active-low DCh/DDh"
  (declare (type u8 player) (type u16 mask))
  (if (= (logand player 1) 0)
      (let ((dc (logior (logand *pad-dc* #xC0) #x3F)))
        (declare (type u8 dc))
        (when (logbitp 4 mask) (setq dc (logand dc #xFE))) ; P1 Up
        (when (logbitp 5 mask) (setq dc (logand dc #xFD))) ; P1 Down
        (when (logbitp 6 mask) (setq dc (logand dc #xFB))) ; P1 Left
        (when (logbitp 7 mask) (setq dc (logand dc #xF7))) ; P1 Right
        (when (logbitp 0 mask) (setq dc (logand dc #xEF))) ; P1 B1
        (when (logbitp 1 mask) (setq dc (logand dc #xDF))) ; P1 B2
        (setq *pad-dc* dc))
      (let ((dc (logior (logand *pad-dc* #x3F) #xC0))
            (dd #xFF))
        (declare (type u8 dc dd))
        (when (logbitp 4 mask) (setq dc (logand dc #xBF))) ; P2 Up
        (when (logbitp 5 mask) (setq dc (logand dc #x7F))) ; P2 Down
        (when (logbitp 6 mask) (setq dd (logand dd #xFE))) ; P2 Left
        (when (logbitp 7 mask) (setq dd (logand dd #xFD))) ; P2 Right
        (when (logbitp 0 mask) (setq dd (logand dd #xFB))) ; P2 B1
        (when (logbitp 1 mask) (setq dd (logand dd #xF7))) ; P2 B2
        (setq *pad-dc* dc *pad-dd* dd)))
  nil)

(defun sms-rom-read (bank off)
  (declare (type u8 bank) (type u16 off))
  (if (= *cart-size* 0)
      #xFF
      (let* ((pages (max 1 (ash (+ *cart-size* #x3FFF) -14)))
             (p (mod bank pages))
             (pos (+ (ash p 14) off)))
        (declare (type u32 pages p pos))
        (if (< pos *cart-size*)
            (mem-read 8 (+ +cart+ pos))
            #xFF))))

(defun sms-read8 (addr)
  (declare (type u16 addr))
  (cond
    ((< addr #x0400) (sms-rom-read 0 addr))
    ((< addr #x4000) (sms-rom-read *bank0* addr))
    ((< addr #x8000) (sms-rom-read *bank1* (logand addr #x3FFF)))
    ((< addr #xC000)
     (if (logbitp 3 *ram-ctrl*)
         (let ((sb (if (logbitp 2 *ram-ctrl*) #x4000 0)))
           (declare (type u32 sb))
           (mem-read 8 (+ +sram+ sb (logand addr #x3FFF))))
         (sms-rom-read *bank2* (logand addr #x3FFF))))
    (t (mem-read 8 (+ +ram+ (logand addr #x1FFF))))))

(defun sms-write8 (addr v)
  (declare (type u16 addr) (type u8 v))
  (cond
    ((and (>= addr #x8000) (< addr #xC000) (logbitp 3 *ram-ctrl*))
     (let ((sb (if (logbitp 2 *ram-ctrl*) #x4000 0)))
       (declare (type u32 sb))
       (mem-write 8 (+ +sram+ sb (logand addr #x3FFF)) v)))
    ((>= addr #xC000)
     (mem-write 8 (+ +ram+ (logand addr #x1FFF)) v)
     (case addr
       (#xFFFC (setq *ram-ctrl* v))
       (#xFFFD (setq *bank0* v))
       (#xFFFE (setq *bank1* v))
       (#xFFFF (setq *bank2* v)))))
  nil)

(defun sms-update-irq ()
  (setf (z80-irq *cpu*) (vdp-irq-p))
  nil)

;;; ---- Z80 bus callbacks (redefining src/isa/z80/bus.lisp) -------------------------------------

(defun isa.z80::z80-bus-read8 (a)
  (declare (type u32 a))
  (sms-read8 (logand a #xFFFF)))

(defun isa.z80::z80-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (sms-write8 (logand a #xFFFF) v)
  nil)

(defun isa.z80::z80-io-read8 (port)
  (declare (type u32 port))
  (let ((p (logand port #xFF)))
    (declare (type u8 p))
    (cond
      ((and (>= p #x40) (< p #x80))
       (if (logbitp 0 p)
           (logand (ash *line-cycles* -1) #xFF) ; H-counter
           (logand *scanline* #xFF)))           ; V-counter
      ((and (>= p #x80) (< p #xC0))
       (if (logbitp 0 p)
           (let ((s (vdp-read-status)))
             (declare (type u8 s))
             (sms-update-irq)
             s)
           (vdp-read-data)))
      ((>= p #xC0)
       (if (logbitp 0 p) *pad-dd* *pad-dc*))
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
           (progn (vdp-write-ctrl v) (sms-update-irq))
           (vdp-write-data v)))
      (t nil)))
  nil)
