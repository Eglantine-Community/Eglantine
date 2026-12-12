;;;; mem.lisp - ZX Spectrum 48K memory map, ULA port FEh, keyboard matrix & Kempston joystick.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Memory map:
;;;;   0000h-3FFFh   16 KiB ROM (read-only; writes ignored)
;;;;   4000h-57FFh   6 KiB screen bitmap RAM
;;;;   5800h-5AFFh   768 bytes colour attribute RAM
;;;;   5B00h-FFFFh   41.25 KiB Work RAM
;;;;
;;;; I/O ports:
;;;;   even ports (A0=0, standard FEh):
;;;;     W: border (bits 2..0), MIC (bit 3), EAR beeper (bit 4)
;;;;     R: 8x5 keyboard matrix selected by active-low A15..A8 (bits 4..0)
;;;;   port 1Fh (Kempston joystick):
;;;;     R: active-high bit 0=Right, 1=Left, 2=Down, 3=Up, 4=Fire

(in-package :sys.zxspec)

(declaim (type (simple-array u8 (8)) *zx-keys*)
         (type u8 *kempston*))

;; 8 keyboard half-rows (active-low bits 4..0; 1Fh = all released)
(defparameter *zx-keys* (make-array 8 :element-type 'u8 :initial-element #x1F))
(defparameter *kempston* 0)

(defun zx-io-power-on ()
  (dotimes (i 8) (setf (aref *zx-keys* i) #x1F))
  (setq *kempston* 0)
  nil)

(defun zx-key-row-set (row mask)
  "set active-low 5-bit key state MASK for half-row ROW (0..7)"
  (declare (type u8 row mask))
  (setf (aref *zx-keys* (logand row 7)) (logand mask #x1F))
  nil)

(defun zx-kempston-set (mask)
  "map generic host pad MASK (0=Fire, 4=Up, 5=Down, 6=Left, 7=Right) to Kempston byte"
  (declare (type u16 mask))
  (let ((k 0))
    (declare (type u8 k))
    (when (logbitp 7 mask) (setq k (logior k #x01))) ; Right
    (when (logbitp 6 mask) (setq k (logior k #x02))) ; Left
    (when (logbitp 5 mask) (setq k (logior k #x04))) ; Down
    (when (logbitp 4 mask) (setq k (logior k #x08))) ; Up
    (when (logbitp 0 mask) (setq k (logior k #x10))) ; Fire
    (setq *kempston* k))
  nil)

(defun zx-read8 (addr)
  (declare (type u16 addr))
  (if (< addr #x4000)
      (mem-read 8 (+ +rom+ addr))
      (mem-read 8 (+ +ram+ addr))))

(defun zx-write8 (addr v)
  (declare (type u16 addr) (type u8 v))
  (when (>= addr #x4000)
    (mem-write 8 (+ +ram+ addr) v))
  nil)

(defun zx-peek8 (addr)
  (declare (type u16 addr))
  (zx-read8 addr))

;;; ---- Z80 bus callbacks (redefining src/isa/z80/bus.lisp) -------------------------------------

(defun isa.z80::z80-bus-read8 (a)
  (declare (type u32 a))
  (zx-read8 (logand a #xFFFF)))

(defun isa.z80::z80-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (zx-write8 (logand a #xFFFF) v)
  nil)

(defun isa.z80::z80-io-read8 (port)
  (declare (type u32 port))
  (let ((lo (logand port #xFF))
        (hi (logand (ash port -8) #xFF)))
    (declare (type u8 lo hi))
    (cond
      ((= (logand lo 1) 0)
       ;; ULA keyboard scan: any bit=0 in HI enables that half-row
       (let ((res #x1F))
         (declare (type u8 res))
         (dotimes (row 8)
           (when (not (logbitp row hi))
             (setq res (logand res (aref *zx-keys* row)))))
         (logior #xA0 (if (= *ula-ear* 1) #x40 0) res)))
      ((= (logand lo #x1F) #x1F)
       ;; Kempston joystick
       *kempston*)
      (t #xFF))))

(defun isa.z80::z80-io-write8 (port v)
  (declare (type u32 port) (type u8 v))
  (when (= (logand port 1) 0)
    (setq *ula-border* (logand v 7)
          *ula-mic* (if (logbitp 3 v) 1 0)
          *ula-ear* (if (logbitp 4 v) 1 0)))
  nil)
