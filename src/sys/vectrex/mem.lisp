;;;; mem.lisp - Vectrex memory map, MOS 6522 VIA -> DAC/integrator & AY-3-8912 PSG bus hooks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.vectrex)

(defun vec-s8 (b)
  (declare (type u8 b))
  (if (logbitp 7 b) (- b 256) b))

(defun vec-update-irq ()
  (setf (m6809-irq *cpu*) (via-irq-p *via*))
  nil)

(defun vec-via-sync ()
  "propagate MOS 6522 VIA outputs to DAC/integrators, ZERO/BLANK, and AY-3-8912 PSG"
  (let* ((pa (via-out-a *via*))
         (pb (via-out-b *via*))
         (pcr (via-pcr *via*))
         (bc1 (if (logbitp 4 pb) 1 0))
         (bdir (if (logbitp 3 pb) 1 0))
         (mux-en (= (logand pb 1) 0))
         (sel (logand (ash pb -1) 3)))
    (declare (type u8 pa pb pcr bc1 bdir sel))
    ;; AY-3-8912 PSG bus on Port A + PB4(BC1)/PB3(BDIR)
    (cond
      ((and (= bdir 1) (= bc1 1)) (ay-write-addr pa))
      ((and (= bdir 1) (= bc1 0)) (ay-write-data pa))
      ((and (= bdir 0) (= bc1 1)) (via-set-in-a *via* (ay-read-data)))
      (t nil))
    ;; DAC X is always Port A; MUX=0 routes Port A to Y(0) or Z(2)
    (setq *dac-x* (vec-s8 pa))
    (when mux-en
      (case sel
        (0 (setq *dac-y* (vec-s8 pa)))
        (2 (setq *dac-z* (logand pa #x7F)))
        (t nil)))
    ;; RAMP = Port B bit 7 (0 = integrating, 1 = hold)
    (setq *beam-ramp* (if (logbitp 7 pb) 1 0))
    ;; ZERO = CA2 (PCR bits 3:1: 110 = low/zeroed, 111 = high/active)
    (let ((ca2-mode (logand (ash pcr -1) 7)))
      (declare (type u8 ca2-mode))
      (cond
        ((= ca2-mode 6) (setq *beam-zero* 0 *beam-x* 0 *beam-y* 0))
        ((= ca2-mode 7) (setq *beam-zero* 1))
        (t nil)))
    ;; BLANK = CB2 (PCR bits 7:5: 110 = low/blanked, 111 = high/unblanked) or SR bit 7
    (let ((cb2-mode (logand (ash pcr -5) 7)))
      (declare (type u8 cb2-mode))
      (cond
        ((= cb2-mode 6) (setq *beam-blank* 0))
        ((= cb2-mode 7) (setq *beam-blank* 1))
        (t (setq *beam-blank* (if (logbitp 7 (via-sr *via*)) 1 0))))))
  nil)

(defun vec-peek8 (addr)
  (declare (type u16 addr))
  (cond
    ((< addr #x8000) (mem-read 8 (+ +cart+ addr)))
    ((and (>= addr #xC800) (< addr #xD000))
     (mem-read 8 (+ +ram+ (logand addr #x03FF))))
    ((>= addr #xE000)
     (mem-read 8 (+ +bios+ (- addr #xE000))))
    (t #xFF)))

(defun vec-bus-read8 (addr)
  (declare (type u16 addr))
  (cond
    ((< addr #x8000) (mem-read 8 (+ +cart+ addr)))
    ((and (>= addr #xC800) (< addr #xD000))
     (mem-read 8 (+ +ram+ (logand addr #x03FF))))
    ((and (>= addr #xD000) (< addr #xD800))
     (let ((v (via-read *via* (logand addr #x0F))))
       (declare (type u8 v))
       (vec-update-irq)
       v))
    ((>= addr #xE000)
     (mem-read 8 (+ +bios+ (- addr #xE000))))
    (t #xFF)))

(defun vec-bus-write8 (addr val)
  (declare (type u16 addr) (type u8 val))
  (cond
    ((and (>= addr #xC800) (< addr #xD000))
     (mem-write 8 (+ +ram+ (logand addr #x03FF)) val))
    ((and (>= addr #xD000) (< addr #xD800))
     (via-write *via* (logand addr #x0F) val)
     (vec-via-sync)
     (vec-update-irq))
    (t nil))
  nil)

(defun isa.m6809:m6809-bus-read8 (a)
  (declare (type u32 a))
  (vec-bus-read8 (logand a #xFFFF)))

(defun isa.m6809:m6809-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (vec-bus-write8 (logand a #xFFFF) v)
  nil)
