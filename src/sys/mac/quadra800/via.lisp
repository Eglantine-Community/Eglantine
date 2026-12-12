;;;; via.lisp - Dual 6522 Versatile Interface Adapters (VIA1 at $50F00000 IPL 1, VIA2 at $50F02000 IPL 2).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Classic Macintosh 512-byte register stride (reg = (addr >> 9) & 15):
;;;;   0 ORB/IRB   1 ORA/IRA (VIA1 bit 4 = ROM overlay)   2 DDRB   3 DDRA
;;;;   4 T1C-L     5 T1C-H     6 T1L-L     7 T1L-H
;;;;   8 T2C-L     9 T2C-H    10 SR       11 ACR (bit 6 = T1 free-run)
;;;;  12 PCR      13 IFR      14 IER      15 ORA-NH
;;;;
;;;; IFR/IER bits:
;;;;   bit 6 = Timer 1    bit 5 = Timer 2    bit 1 = CA1 (VIA1: 60 Hz VBlank, VIA2: DAFB/NuBus slot IRQ)

(in-package :sys.mac)

(defconstant +via-orb+   0)
(defconstant +via-ora+   1)
(defconstant +via-ddrb+  2)
(defconstant +via-ddra+  3)
(defconstant +via-t1cl+  4)
(defconstant +via-t1ch+  5)
(defconstant +via-t1ll+  6)
(defconstant +via-t1lh+  7)
(defconstant +via-t2cl+  8)
(defconstant +via-t2ch+  9)
(defconstant +via-sr+    10)
(defconstant +via-acr+   11)
(defconstant +via-pcr+   12)
(defconstant +via-ifr+   13)
(defconstant +via-ier+   14)
(defconstant +via-oranh+ 15)

(defconstant +via-irq-ca1+ #x02)
(defconstant +via-irq-t2+  #x20)
(defconstant +via-irq-t1+  #x40)

;; Two VIAs stored flat: idx 0 = VIA1, idx 1 = VIA2 (16 registers each)
(declaim (type (simple-array u8 (32)) *via-regs*)
         (type (simple-array u16 (2)) *via-t1c* *via-t1l* *via-t2c* *via-t2l*)
         (type (simple-array u8 (2)) *via-t1-on* *via-t2-on*))

(defparameter *via-regs*  (make-array 32 :element-type 'u8 :initial-element 0))
(defparameter *via-t1c*   (make-array 2 :element-type 'u16 :initial-element #xFFFF))
(defparameter *via-t1l*   (make-array 2 :element-type 'u16 :initial-element #xFFFF))
(defparameter *via-t2c*   (make-array 2 :element-type 'u16 :initial-element #xFFFF))
(defparameter *via-t2l*   (make-array 2 :element-type 'u16 :initial-element #xFFFF))
(defparameter *via-t1-on* (make-array 2 :element-type 'u8 :initial-element 0))
(defparameter *via-t2-on* (make-array 2 :element-type 'u8 :initial-element 0))

(defun via-reg (v r)
  (declare (type u8 v r))
  (aref *via-regs* (+ (* v 16) r)))

(defun set-via-reg (v r val)
  (declare (type u8 v r val))
  (setf (aref *via-regs* (+ (* v 16) r)) val)
  nil)

(defun via-irq-active-p (v)
  (declare (type u8 v))
  (/= (logand (via-reg v +via-ifr+) (via-reg v +via-ier+) #x7F) 0))

(defun q8-update-irq ()
  "recompute MC68040 IPL from VIA2 (IPL 2) and VIA1 (IPL 1)"
  (let ((lvl 0))
    (declare (type u8 lvl))
    (cond
      ((via-irq-active-p 1) (setq lvl 2))
      ((via-irq-active-p 0) (setq lvl 1)))
    (setf (m68k-irq *cpu*) lvl))
  nil)

(defun via-power-on ()
  (dotimes (i 32) (setf (aref *via-regs* i) 0))
  (dotimes (v 2)
    (setf (aref *via-t1c* v) #xFFFF
          (aref *via-t1l* v) #xFFFF
          (aref *via-t2c* v) #xFFFF
          (aref *via-t2l* v) #xFFFF
          (aref *via-t1-on* v) 0
          (aref *via-t2-on* v) 0))
  ;; VIA1 ORA bit 4 reflects ROM overlay state on power-on
  (set-via-reg 0 +via-ora+ (if (= *rom-overlay* 1) #x10 0))
  (setq *via-accum* 0)
  (q8-update-irq)
  nil)

(defun via-raise-ifr (v mask)
  (declare (type u8 v mask))
  (set-via-reg v +via-ifr+ (logior (via-reg v +via-ifr+) (logand mask #x7F)))
  (q8-update-irq)
  nil)

(defun via-tick (cpu-cycles)
  "advance VIA1/VIA2 timers (783.36 kHz -> 1 tick per 42 cycles of 33 MHz clock)"
  (declare (type u32 cpu-cycles))
  (let ((acc (+ *via-accum* cpu-cycles)))
    (declare (type u32 acc))
    (let ((ticks (floor acc 42)))
      (declare (type u32 ticks))
      (setq *via-accum* (- acc (* ticks 42)))
      (when (> ticks 0)
        (dotimes (v 2)
          ;; Timer 1
          (when (= (aref *via-t1-on* v) 1)
            (let ((c (aref *via-t1c* v)))
              (declare (type u16 c))
              (if (<= c ticks)
                  (progn
                    (via-raise-ifr v +via-irq-t1+)
                    (if (/= (logand (via-reg v +via-acr+) #x40) 0)
                        (setf (aref *via-t1c* v) (aref *via-t1l* v))
                        (setf (aref *via-t1c* v) #xFFFF
                              (aref *via-t1-on* v) 0)))
                  (setf (aref *via-t1c* v) (wrap 16 (- c ticks))))))
          ;; Timer 2 (one-shot)
          (when (= (aref *via-t2-on* v) 1)
            (let ((c (aref *via-t2c* v)))
              (declare (type u16 c))
              (if (<= c ticks)
                  (progn
                    (via-raise-ifr v +via-irq-t2+)
                    (setf (aref *via-t2c* v) #xFFFF
                          (aref *via-t2-on* v) 0))
                  (setf (aref *via-t2c* v) (wrap 16 (- c ticks))))))))))
  nil)

(defun via-read8 (v reg)
  (declare (type u8 v reg))
  (cond
    ((= reg +via-t1cl+)
     (set-via-reg v +via-ifr+ (logand (via-reg v +via-ifr+) (logxor +via-irq-t1+ #x7F)))
     (q8-update-irq)
     (logand (aref *via-t1c* v) #xFF))
    ((= reg +via-t1ch+)
     (logand (ash (aref *via-t1c* v) -8) #xFF))
    ((= reg +via-t1ll+)
     (logand (aref *via-t1l* v) #xFF))
    ((= reg +via-t1lh+)
     (logand (ash (aref *via-t1l* v) -8) #xFF))
    ((= reg +via-t2cl+)
     (set-via-reg v +via-ifr+ (logand (via-reg v +via-ifr+) (logxor +via-irq-t2+ #x7F)))
     (q8-update-irq)
     (logand (aref *via-t2c* v) #xFF))
    ((= reg +via-t2ch+)
     (logand (ash (aref *via-t2c* v) -8) #xFF))
    ((= reg +via-ifr+)
     (let ((f (logand (via-reg v +via-ifr+) #x7F)))
       (declare (type u8 f))
       (if (via-irq-active-p v) (logior f #x80) f)))
    ((= reg +via-ier+)
     (logior (logand (via-reg v +via-ier+) #x7F) #x80))
    ((= reg +via-oranh+)
     (via-reg v +via-ora+))
    ((< reg 16)
     (via-reg v reg))
    (t 0)))

(defun via-write8 (v reg val)
  (declare (type u8 v reg val))
  (cond
    ((or (= reg +via-ora+) (= reg +via-oranh+))
     (set-via-reg v +via-ora+ val)
     ;; VIA1 PA4 controls ROM overlay at $00000000 when a ROM is present
     (when (= v 0)
       (setq *rom-overlay* (if (and (> *rom-size* 0) (/= (logand val #x10) 0)) 1 0))))
    ((or (= reg +via-t1cl+) (= reg +via-t1ll+))
     (setf (aref *via-t1l* v) (logior (logand (aref *via-t1l* v) #xFF00) val)))
    ((= reg +via-t1ch+)
     (let ((latch (logior (logand (aref *via-t1l* v) #x00FF) (ash val 8))))
       (declare (type u16 latch))
       (setf (aref *via-t1l* v) latch
             (aref *via-t1c* v) latch
             (aref *via-t1-on* v) 1)
       (set-via-reg v +via-ifr+ (logand (via-reg v +via-ifr+) (logxor +via-irq-t1+ #x7F)))
       (q8-update-irq)))
    ((= reg +via-t1lh+)
     (setf (aref *via-t1l* v) (logior (logand (aref *via-t1l* v) #x00FF) (ash val 8)))
     (set-via-reg v +via-ifr+ (logand (via-reg v +via-ifr+) (logxor +via-irq-t1+ #x7F)))
     (q8-update-irq))
    ((= reg +via-t2cl+)
     (setf (aref *via-t2l* v) (logior (logand (aref *via-t2l* v) #xFF00) val)))
    ((= reg +via-t2ch+)
     (let ((latch (logior (logand (aref *via-t2l* v) #x00FF) (ash val 8))))
       (declare (type u16 latch))
       (setf (aref *via-t2l* v) latch
             (aref *via-t2c* v) latch
             (aref *via-t2-on* v) 1)
       (set-via-reg v +via-ifr+ (logand (via-reg v +via-ifr+) (logxor +via-irq-t2+ #x7F)))
       (q8-update-irq)))
    ((= reg +via-ifr+)
     (set-via-reg v +via-ifr+ (logand (via-reg v +via-ifr+) (logxor (logand val #x7F) #x7F)))
     (q8-update-irq))
    ((= reg +via-ier+)
     (let ((cur (logand (via-reg v +via-ier+) #x7F))
           (bits (logand val #x7F)))
       (declare (type u8 cur bits))
       (set-via-reg v +via-ier+
                    (if (/= (logand val #x80) 0)
                        (logior cur bits)
                        (logand cur (logxor bits #x7F)))))
     (q8-update-irq))
    ((< reg 16)
     (set-via-reg v reg val)))
  nil)
