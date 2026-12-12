;;;; mem.lisp - Namco Z80 arcade board memory map, WSG, sprite regs, inputs & Z80 bus hooks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.pacman)

(declaim (type u8 *irq-en* *irq-vec* *in0* *in1* *dip*))
(defparameter *irq-en* 0)
(defparameter *irq-vec* 0)
(defparameter *in0* #xFF)
(defparameter *in1* #xFF)
(defparameter *dip* #xC9)

(defun pac-mem-power-on ()
  (dotimes (i 16) (setf (aref *spr-pos* i) 0))
  (setq *irq-en* 0 *irq-vec* 0 *flip-screen* 0 *in0* #xFF *in1* #xFF *dip* #xC9)
  nil)

(defun pac-pad-set (player mask)
  "map generic host pad MASK (4=Up, 5=Down, 6=Left, 7=Right, 0=Start1/Coin) to active-low IN0/IN1"
  (declare (type u8 player) (type u16 mask))
  (if (= (logand player 1) 0)
      (let ((v #xFF) (v1 #xFF))
        (declare (type u8 v v1))
        (when (logbitp 4 mask) (setq v (logand v #xFE))) ; Up
        (when (logbitp 6 mask) (setq v (logand v #xFD))) ; Left
        (when (logbitp 7 mask) (setq v (logand v #xFB))) ; Right
        (when (logbitp 5 mask) (setq v (logand v #xF7))) ; Down
        (when (logbitp 0 mask) (setq v (logand v #xDF))) ; Coin 1
        (when (logbitp 1 mask) (setq v1 (logand v1 #xDF))) ; Start 1
        (setq *in0* v *in1* v1))
      nil)
  nil)

(defun pac-read8 (addr)
  (declare (type u16 addr))
  (let ((a (logand addr #x7FFF))) ; A15 not decoded on Namco Z80 board
    (declare (type u16 a))
    (cond
      ((< a #x4000)
       (if (> *prom-size* 0)
           (mem-read 8 (+ +prom+ (mod a *prom-size*)))
           #xFF))
      ((< a #x4400) (mem-read 8 (+ +vram+ (logand a #x03FF))))
      ((< a #x4800) (mem-read 8 (+ +cram+ (logand a #x03FF))))
      ((and (>= a #x4C00) (< a #x5000)) (mem-read 8 (+ +ram+ (logand a #x03FF))))
      ((and (>= a #x5000) (< a #x5040)) *in0*)
      ((and (>= a #x5040) (< a #x5080)) *in1*)
      ((and (>= a #x5080) (< a #x50C0)) *dip*)
      (t #xFF))))

(defun pac-write8 (addr v)
  (declare (type u16 addr) (type u8 v))
  (let ((a (logand addr #x7FFF)))
    (declare (type u16 a))
    (cond
      ((and (>= a #x4000) (< a #x4400)) (mem-write 8 (+ +vram+ (logand a #x03FF)) v))
      ((and (>= a #x4400) (< a #x4800)) (mem-write 8 (+ +cram+ (logand a #x03FF)) v))
      ((and (>= a #x4C00) (< a #x5000)) (mem-write 8 (+ +ram+ (logand a #x03FF)) v))
      ((= a #x5000)
       (setq *irq-en* (logand v 1))
       (when (= *irq-en* 0) (setf (z80-irq *cpu*) 0)))
      ((= a #x5001) (wsg-set-enable (logand v 1)))
      ((= a #x5003) (setq *flip-screen* (logand v 1)))
      ((and (>= a #x5040) (< a #x5060))
       (wsg-write (logand (- a #x5040) #x1F) v))
      ((and (>= a #x5060) (< a #x5070))
       (setf (aref *spr-pos* (logand (- a #x5060) #x0F)) v))
      (t nil)))
  nil)

;;; ---- Z80 bus callbacks (redefining src/isa/z80/bus.lisp) -------------------------------------

(defun isa.z80::z80-bus-read8 (a)
  (declare (type u32 a))
  (pac-read8 (logand a #xFFFF)))

(defun isa.z80::z80-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (pac-write8 (logand a #xFFFF) v)
  nil)

(defun isa.z80::z80-io-read8 (port)
  (declare (type u32 port) (ignore port))
  #xFF)

(defun isa.z80::z80-io-write8 (port v)
  "OUT (00h), A latches the Z80 IM 2 VBlank interrupt vector byte"
  (declare (type u32 port) (type u8 v))
  (when (= (logand port #xFF) 0)
    (setq *irq-vec* v)
    (setf (z80-ivec *cpu*) v))
  nil)
