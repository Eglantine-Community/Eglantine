;;;; mem.lisp - Midway 8080 memory map, 16-bit barrel shifter, inputs, sound & watchdog I/O.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Memory map:
;;;;   0000h-1FFFh   8 KiB Program ROM (read-only)
;;;;   2000h-23FFh   1 KiB Work RAM
;;;;   2400h-3FFFh   7 KiB 1-bpp Video RAM (256x224)
;;;;   4000h-5FFFh   Mirror of 2000h-3FFFh RAM/VRAM
;;;;
;;;; I/O ports:
;;;;   R 0  test/DIP port (default 0Eh)
;;;;   R 1  Player 1 controls + coin/start (bit 3 always 1)
;;;;   R 2  Player 2 controls + DIP switches
;;;;   R 3  16-bit barrel shifter result: (shift_reg >> (8 - shift_off)) & FFh
;;;;   W 2  barrel shifter offset (bits 2..0)
;;;;   W 3  discrete sound trigger bank 1
;;;;   W 4  barrel shifter data shift-in: shift_reg = (v << 8) | (shift_reg >> 8)
;;;;   W 5  discrete sound trigger bank 2
;;;;   W 6  watchdog kick

(in-package :sys.midway8080)

(declaim (type u8 *port0* *port1* *port2* *dip-switches*))

(defparameter *port0* #x0E)
(defparameter *port1* #x08)             ; bit 3 fixed 1
(defparameter *port2* #x00)
(defparameter *dip-switches* #x00)

(defun mw-io-power-on ()
  (setq *shift-reg* 0 *shift-off* 0 *watchdog-kicks* 0
        *port0* #x0E *port1* #x08 *port2* *dip-switches*)
  nil)

(defun mw-dip-set (dips)
  "set board DIP switch bits (bits 0, 1, 3, 7 of input port 2)"
  (declare (type u8 dips))
  (setq *dip-switches* (logand dips #x8B)
        *port2* (logior (logand *port2* #x74) *dip-switches*))
  nil)

(defun mw-pad-set (player mask)
  "map host pad MASK (0=Fire, 2=Select/Coin, 3=Start, 6=Left, 7=Right) to Midway 8080 ports 1/2"
  (declare (type u8 player) (type u16 mask))
  (if (= (logand player 1) 0)
      (let ((p1 #x08))
        (declare (type u8 p1))
        (when (logbitp 2 mask) (setq p1 (logior p1 #x01))) ; Coin
        (when (logbitp 3 mask) (setq p1 (logior p1 #x04))) ; 1P Start
        (when (logbitp 0 mask) (setq p1 (logior p1 #x10))) ; 1P Fire
        (when (logbitp 6 mask) (setq p1 (logior p1 #x20))) ; 1P Left
        (when (logbitp 7 mask) (setq p1 (logior p1 #x40))) ; 1P Right
        (setq *port1* p1))
      (let ((p2 *dip-switches*))
        (declare (type u8 p2))
        (when (logbitp 3 mask) (setq *port1* (logior *port1* #x02))) ; 2P Start
        (when (logbitp 0 mask) (setq p2 (logior p2 #x10))) ; 2P Fire
        (when (logbitp 6 mask) (setq p2 (logior p2 #x20))) ; 2P Left
        (when (logbitp 7 mask) (setq p2 (logior p2 #x40))) ; 2P Right
        (setq *port2* p2)))
  nil)

(defun mw-read8 (addr)
  (declare (type u16 addr))
  (cond
    ((< addr #x2000) (mem-read 8 (+ +rom+ addr)))
    ((< addr #x6000) (mem-read 8 (+ +ram+ (logand addr #x1FFF))))
    (t #xFF)))

(defun mw-write8 (addr v)
  (declare (type u16 addr) (type u8 v))
  (when (and (>= addr #x2000) (< addr #x6000))
    (mem-write 8 (+ +ram+ (logand addr #x1FFF)) v))
  nil)

(defun mw-peek8 (addr)
  (declare (type u16 addr))
  (mw-read8 addr))

;;; ---- Z80/8080 bus callbacks (redefining src/isa/z80/bus.lisp) --------------------------------

(defun isa.z80::z80-bus-read8 (a)
  (declare (type u32 a))
  (mw-read8 (logand a #xFFFF)))

(defun isa.z80::z80-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (mw-write8 (logand a #xFFFF) v)
  nil)

(defun isa.z80::z80-io-read8 (port)
  (declare (type u32 port))
  (case (logand port #xFF)
    (0 *port0*)
    (1 *port1*)
    (2 *port2*)
    (3 (logand (ash *shift-reg* (- (- 8 *shift-off*))) #xFF))
    (t #xFF)))

(defun isa.z80::z80-io-write8 (port v)
  (declare (type u32 port) (type u8 v))
  (case (logand port #xFF)
    (2 (setq *shift-off* (logand v 7)))
    (3 (setq *sound1* v))
    (4 (setq *shift-reg* (logior (ash v 8) (ash *shift-reg* -8))))
    (5 (setq *sound2* v))
    (6 (setq *watchdog-kicks* (wrap 64 (+ *watchdog-kicks* 1))))
    (t nil))
  nil)
