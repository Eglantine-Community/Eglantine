;;;; acpipm.lisp - the ACPI fixed hardware of a PC's PM block: PM1 status, enable and control, the PM timer, GPE0, SMI_EN.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The registers are [ACPI] 6.5's fixed hardware (4.8.3: PM1 event and
;;;; control, the PM timer; 4.8.4.1: general-purpose events) at the offsets
;;;; of ICH9's PM I/O block ([ICH9] 13.8.3 *unverified*), which QEMU's q35
;;;; has too ([QEMU-Q35] runs: acpi-evt at PMBASE + 0, acpi-cnt + 4,
;;;; acpi-tmr + 8, gpe0 + 20h, acpi-smi + 30h):
;;;;
;;;;   00h PM1_STS (16): bit 0 TMR_STS (the timer's bit 23 changed), 8
;;;;       PWRBTN_STS, 15 WAK_STS; a 1 written clears
;;;;   02h PM1_EN (16): bit 0 TMR_EN, 8 PWRBTN_EN
;;;;   04h PM1_CNT (32): bit 0 SCI_EN, 12:10 SLP_TYP, 13 SLP_EN (write only:
;;;;       the sleep starts)
;;;;   08h PM1_TMR (32): the PM timer, 24 bits at 3.579545 MHz
;;;;   20h GPE0_STS (64), 28h GPE0_EN (64)
;;;;   30h SMI_EN (32), 34h SMI_STS (32): kept, no SMI is raised (SMM is
;;;;       not described)
;;;;
;;;; The SCI (ACPIPM-SCI) is asserted while an enabled status bit is set
;;;; and SCI_EN is set. The timer is the machine's time (ACPIPM-ADVANCE
;;;; takes NOW in 3.579545 MHz ticks).

(in-package :dev.timer.acpipm)

(defconstant +acpipm-hz+ 3579545)

(defstruct (acpipm (:include dev) (:conc-name acpipm-))
  (sts 0 :type u32) (en 0 :type u32) (cnt 0 :type u32)
  (gsts 0 :type u64) (gen 0 :type u64)
  (smien 0 :type u32) (smists 0 :type u32)
  (now 0 :type u64)
  (sleep 0 :type u32))        ; SLP_TYP + 8 when SLP_EN was written, 0 none

(defun acpipm-reset (p)
  (declare (type acpipm p))
  (setf (acpipm-sts p) 0 (acpipm-en p) 0 (acpipm-cnt p) 0 (acpipm-gsts p) 0 (acpipm-gen p) 0 (acpipm-smien p) 0
        (acpipm-smists p) 0 (acpipm-sleep p) 0)
  nil)

(defun acpipm-timer (p) (declare (type acpipm p)) (logand (acpipm-now p) #xFFFFFF))

(defun acpipm-advance (p now)
  "the timer at NOW: TMR_STS set when its bit 23 changed"
  (declare (type acpipm p) (type u64 now))
  (when (> now (acpipm-now p))
    (when (/= (ash now -23) (ash (acpipm-now p) -23)) (setf (acpipm-sts p) (logior (acpipm-sts p) 1)))
    (setf (acpipm-now p) now))
  nil)

(defun acpipm-sci (p)
  (declare (type acpipm p))
  (if (and (logbitp 0 (acpipm-cnt p))
           (or (/= (logand (acpipm-sts p) (acpipm-en p)) 0) (/= (logand (acpipm-gsts p) (acpipm-gen p)) 0)))
      1 0))

(defun acpipm-take-sleep (p)
  "SLP_TYP + 8 when the program wrote SLP_EN since the last call, else 0"
  (declare (type acpipm p))
  (prog1 (acpipm-sleep p) (setf (acpipm-sleep p) 0)))

(defun word-at (p r)
  "the 32-bit word at offset R (a multiple of 4)"
  (declare (type acpipm p) (type u32 r))
  (case r
    (#x00 (logior (logand (acpipm-sts p) #xFFFF) (ash (logand (acpipm-en p) #xFFFF) 16)))
    (#x04 (logand (acpipm-cnt p) (wrap 32 (lognot #x2000))))
    (#x08 (acpipm-timer p))
    (#x20 (ldb (byte 32 0) (acpipm-gsts p)))
    (#x24 (ldb (byte 32 32) (acpipm-gsts p)))
    (#x28 (ldb (byte 32 0) (acpipm-gen p)))
    (#x2C (ldb (byte 32 32) (acpipm-gen p)))
    (#x30 (acpipm-smien p))
    (#x34 (acpipm-smists p))
    (otherwise 0)))

(defun acpipm-read (p off size)
  "SIZE bytes (1, 2, 4) at offset OFF of the block"
  (declare (type acpipm p) (type u32 off size))
  (ldb (byte (* 8 size) (* 8 (logand off 3))) (word-at p (logand off #x3C))))

(defun acpipm-write (p off size v)
  "SIZE bytes at offset OFF of the block written V"
  (declare (type acpipm p) (type u32 off size v))
  (let* ((r (logand off #x3C)) (sh (* 8 (logand off 3)))
         (mask (wrap 32 (ash (if (= size 4) #xFFFFFFFF (if (= size 2) #xFFFF #xFF)) sh)))
         (val (wrap 32 (ash v sh))))
    (declare (type u32 r sh mask val))
    (case r
      (#x00
       ;; PM1_STS: a 1 written clears; PM1_EN: written
       (setf (acpipm-sts p) (logand (acpipm-sts p) (wrap 32 (lognot (logand val mask #xFFFF)))))
       (when (/= (logand mask #xFFFF0000) 0)
         (setf (acpipm-en p) (logior (logand (acpipm-en p) (wrap 32 (lognot (ash mask -16)))) (ash (logand val mask) -16)))))
      (#x04
       (let ((c (logior (logand (acpipm-cnt p) (wrap 32 (lognot mask))) (logand val mask))))
         (declare (type u32 c))
         (when (logbitp 13 c) (setf (acpipm-sleep p) (+ 8 (ldb (byte 3 10) c))))
         (setf (acpipm-cnt p) (logand c (wrap 32 (lognot #x2000))))))
      (#x20 (setf (acpipm-gsts p) (logand (acpipm-gsts p) (lognot (logand val mask)))))
      (#x24 (setf (acpipm-gsts p) (logand (acpipm-gsts p) (lognot (ash (logand val mask) 32)))))
      (#x28 (setf (acpipm-gen p) (logior (logand (acpipm-gen p) (lognot mask)) (logand val mask))))
      (#x2C (setf (acpipm-gen p) (logior (logand (acpipm-gen p) (lognot (ash mask 32))) (ash (logand val mask) 32))))
      (#x30 (setf (acpipm-smien p) (logior (logand (acpipm-smien p) (wrap 32 (lognot mask))) (logand val mask))))
      (#x34 (setf (acpipm-smists p) (logand (acpipm-smists p) (wrap 32 (lognot (logand val mask))))))
      (otherwise nil)))
  nil)
