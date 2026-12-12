;;;; mem.lisp - BBC Micro SHEILA I/O, IC32 slow bus (SN76489), dual 6522 VIAs & 6502 bus hooks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Memory map:
;;;;   0000h-7FFFh  32 KiB Main RAM
;;;;   8000h-BFFFh  16 KiB Sideways ROM bank (FE30h ROMSEL; falls back to RAM when absent)
;;;;   C000h-FBFFh  MOS OS ROM (or HLE RAM when --os not loaded)
;;;;   FC00h-FEFFh  FRED / JIM / SHEILA I/O:
;;;;                  FE00h-FE07h  MC6845 CRTC
;;;;                  FE20h-FE2Fh  Video ULA
;;;;                  FE30h-FE3Fh  Sideways ROMSEL
;;;;                  FE40h-FE5Fh  System 6522 VIA (VSync CA1 IRQ, IC32 slow bus -> SN76489)
;;;;                  FE60h-FE7Fh  User 6522 VIA
;;;;   FF00h-FFFFh  MOS OS vectors (or HLE RAM vectors)

(in-package :sys.bbcmicro)

(defun bbc-update-irq ()
  "drive 6502 IRQ from System VIA and User VIA"
  (setf (m6502-irq *cpu*)
        (if (or (= (via-irq-p *sys-via*) 1) (= (via-irq-p *usr-via*) 1)) 1 0))
  nil)

(defun bbc-ic32-write (pb)
  "update IC32 addressable latch from System VIA Port B (bit 3=value, bits 2..0=bit index)"
  (declare (type u8 pb))
  (let* ((bit (logand pb 7))
         (val (if (logbitp 3 pb) 1 0))
         (mask (ash 1 bit))
         (prev *ic32*))
    (declare (type u8 bit val mask prev))
    (if (= val 1)
        (setq *ic32* (logior *ic32* mask))
        (setq *ic32* (logand *ic32* (logxor #xFF mask))))
    ;; Bit 0 active-low strobe writes System VIA Port A output to SN76489 PSG
    (when (and (= bit 0) (= val 0) (logbitp 0 prev))
      (sn-write (via-out-a *sys-via*))))
  nil)

(defun sheila-read (off)
  (declare (type u8 off))
  (cond
    ((< off #x08) (if (logbitp 0 off) (crtc-read-data) 0))
    ((and (>= off #x40) (< off #x60))
     (let ((v (via-read *sys-via* (logand off #x0F))))
       (declare (type u8 v))
       (bbc-update-irq)
       v))
    ((and (>= off #x60) (< off #x80))
     (let ((v (via-read *usr-via* (logand off #x0F))))
       (declare (type u8 v))
       (bbc-update-irq)
       v))
    (t #xFF)))

(defun sheila-write (off v)
  (declare (type u8 off v))
  (cond
    ((< off #x08)
     (if (logbitp 0 off) (crtc-write-data v) (crtc-write-addr v)))
    ((and (>= off #x20) (< off #x30))
     (vula-write (logand off 1) v))
    ((and (>= off #x30) (< off #x40))
     (setq *romsel* (logand v #x0F)))
    ((and (>= off #x40) (< off #x60))
     (let ((reg (logand off #x0F)))
       (declare (type u8 reg))
       (via-write *sys-via* reg v)
       (when (= reg 0)
         (bbc-ic32-write (via-out-b *sys-via*)))
       (bbc-update-irq)))
    ((and (>= off #x60) (< off #x80))
     (via-write *usr-via* (logand off #x0F) v)
     (bbc-update-irq))
    (t nil))
  nil)

(defun bbc-read8 (a)
  (declare (type u16 a))
  (cond
    ((< a #x8000) (mem-read 8 (+ +ram+ a)))
    ((< a #xC000)
     (if (and (= *romsel* 15) (> *srom-size* 0))
         (mem-read 8 (+ +srom+ (mod (- a #x8000) *srom-size*)))
         (mem-read 8 (+ +ram+ a))))
    ((and (>= a #xFE00) (< a #xFF00)) (sheila-read (logand a #xFF)))
    ((and (>= a #xFC00) (< a #xFE00)) #xFF)
    ((> *os-size* 0) (mem-read 8 (+ +osrom+ (mod (- a #xC000) *os-size*))))
    (t (mem-read 8 (+ +ram+ a)))))

(defun bbc-write8 (a v)
  (declare (type u16 a) (type u8 v))
  (cond
    ((< a #x8000) (mem-write 8 (+ +ram+ a) v))
    ((and (>= a #xFE00) (< a #xFF00)) (sheila-write (logand a #xFF) v))
    ((and (= *os-size* 0) (or (< a #xFC00) (>= a #xFF00))) (mem-write 8 (+ +ram+ a) v))
    (t nil))
  nil)

(defun bbc-peek8 (a)
  (declare (type u16 a))
  (cond
    ((< a #x8000) (mem-read 8 (+ +ram+ a)))
    ((< a #xC000)
     (if (and (= *romsel* 15) (> *srom-size* 0))
         (mem-read 8 (+ +srom+ (mod (- a #x8000) *srom-size*)))
         (mem-read 8 (+ +ram+ a))))
    ((and (>= a #xFC00) (< a #xFF00)) #xFF)
    ((> *os-size* 0) (mem-read 8 (+ +osrom+ (mod (- a #xC000) *os-size*))))
    (t (mem-read 8 (+ +ram+ a)))))

(declaim (notinline bbc-tick-cycle))
(defun bbc-tick-cycle () nil)

;;; ---- 6502 bus callbacks (redefining src/isa/m6502/bus.lisp) ----------------------------------

(defun isa.m6502::m6502-bus-read8 (a)
  (declare (type u32 a))
  (bbc-tick-cycle)
  (bbc-read8 (logand a #xFFFF)))

(defun isa.m6502::m6502-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (bbc-tick-cycle)
  (bbc-write8 (logand a #xFFFF) v)
  nil)

(defun isa.m6502::m6502-bus-peek8 (a)
  (declare (type u32 a))
  (bbc-peek8 (logand a #xFFFF)))
