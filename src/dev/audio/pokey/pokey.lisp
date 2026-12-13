;;;; pokey.lisp - Atari POKEY (C012294): 4-channel poly-counter audio, RNG, timers & keyboard.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Write registers (0h..Fh):
;;;;   0/2/4/6  AUDF1..AUDF4  Channel 1..4 frequency divider
;;;;   1/3/5/7  AUDC1..AUDC4  Channel 1..4 distortion (bits 7:5), vol-only (4), volume (3:0)
;;;;   8        AUDCTL        Bit 7=9-bit poly, 6=Ch1 1.79MHz, 5=Ch3 1.79MHz, 4=Ch1+2 16-bit,
;;;;                          3=Ch3+4 16-bit, 2=HPF1, 1=HPF2, 0=15kHz base (else 64kHz)
;;;;   9        STIMER        Reload all channel dividers from AUDF
;;;;   A        SKRES         Reset serial status latches
;;;;   B        POTGO         Start paddle scan
;;;;   D        SEROUT        Serial output data
;;;;   E        IRQEN         Interrupt enable (bit 0=T1, 1=T2, 2=T4, 6=Key, 7=Break)
;;;;   F        SKCTL         Bits 1:0 = 00 holds poly counters in reset (RANDOM = FFh)
;;;;
;;;; Read registers (0h..Fh):
;;;;   0..7     POT0..POT7    Paddle counters
;;;;   8        ALLPOT        Pot completion flags
;;;;   9        KBCODE        Latched keyboard scan code
;;;;   A        RANDOM        8-bit slice of 17-bit (or 9-bit) LFSR
;;;;   D        SERIN         Serial input byte
;;;;   E        IRQST         Active-low interrupt status (0 = pending, 1 = idle)
;;;;   F        SKSTAT        Serial/keyboard status (bit 2 = 0 while key held)

(in-package :dev.audio.pokey)

(declaim (type (simple-array u8 (4)) *pokey-audf* *pokey-audc* *pokey-out*)
         (type (simple-array u32 (4)) *pokey-cnt*)
         (type (simple-array u8 (8)) *pokey-pot*)
         (type u8 *pokey-audctl* *pokey-irqen* *pokey-irqst* *pokey-skctl*
                  *pokey-skstat* *pokey-kbcode* *pokey-serin* *pokey-irq*
                  *pokey-poly4* *pokey-poly5*)
         (type u32 *pokey-poly17* *pokey-poly9* *pokey-base-cnt*)
         (type u64 *pokey-writes*))

(defparameter *pokey-audf*   (make-array 4 :element-type 'u8  :initial-element 0))
(defparameter *pokey-audc*   (make-array 4 :element-type 'u8  :initial-element 0))
(defparameter *pokey-out*    (make-array 4 :element-type 'u8  :initial-element 0))
(defparameter *pokey-cnt*    (make-array 4 :element-type 'u32 :initial-element 1))
(defparameter *pokey-pot*    (make-array 8 :element-type 'u8  :initial-element #xE4))
(defparameter *pokey-audctl* 0)
(defparameter *pokey-irqen*  0)
(defparameter *pokey-irqst*  #xFF)
(defparameter *pokey-skctl*  #x03)
(defparameter *pokey-skstat* #xFF)
(defparameter *pokey-kbcode* 0)
(defparameter *pokey-serin*  0)
(defparameter *pokey-irq*    0)
(defparameter *pokey-poly4*  #x0F)
(defparameter *pokey-poly5*  #x1F)
(defparameter *pokey-poly9*  #x1FF)
(defparameter *pokey-poly17* #x1FFFF)
(defparameter *pokey-base-cnt* 0)
(defparameter *pokey-writes* 0)

(defun pokey-update-irq ()
  "recompute POKEY IRQ line from (~IRQST & IRQEN)"
  (let ((act (if (/= (logand (logxor *pokey-irqst* #xFF) *pokey-irqen*) 0) 1 0)))
    (declare (type u8 act))
    (setq *pokey-irq* act)
    act))

(defun pokey-reload-ch (ch)
  (declare (type u8 ch))
  (setf (aref *pokey-cnt* ch) (+ (aref *pokey-audf* ch) 1))
  nil)

(defun pokey-reset ()
  "reset Atari POKEY to power-on state"
  (dotimes (i 4)
    (setf (aref *pokey-audf* i) 0
          (aref *pokey-audc* i) 0
          (aref *pokey-out* i) 0
          (aref *pokey-cnt* i) 1))
  (dotimes (i 8) (setf (aref *pokey-pot* i) #xE4))
  (setq *pokey-audctl* 0 *pokey-irqen* 0 *pokey-irqst* #xFF
        *pokey-skctl* #x03 *pokey-skstat* #xFF *pokey-kbcode* 0
        *pokey-serin* 0 *pokey-irq* 0
        *pokey-poly4* #x0F *pokey-poly5* #x1F
        *pokey-poly9* #x1FF *pokey-poly17* #x1FFFF
        *pokey-base-cnt* 0 *pokey-writes* 0)
  nil)

(defun pokey-irq-p () *pokey-irq*)

(defun pokey-set-key (code pressed)
  "latch keyboard scan CODE; PRESSED=1 raises key IRQ (bit 6) if enabled"
  (declare (type u8 code pressed))
  (if (/= pressed 0)
      (progn
        (setq *pokey-kbcode* code
              *pokey-skstat* (logand *pokey-skstat* #xFB)) ; bit 2 = 0 (key down)
        (when (logbitp 6 *pokey-irqen*)
          (setq *pokey-irqst* (logand *pokey-irqst* #xBF))
          (pokey-update-irq)))
      (setq *pokey-skstat* (logior *pokey-skstat* #x04)))
  nil)

(defun pokey-read (reg)
  "read POKEY register REG (0..15)"
  (declare (type u8 reg))
  (let ((r (logand reg #x0F)))
    (declare (type u8 r))
    (cond
      ((< r 8) (aref *pokey-pot* r))
      ((= r 8) 0)
      ((= r 9) *pokey-kbcode*)
      ((= r 10) ; RANDOM
       (if (= (logand *pokey-skctl* 3) 0)
           #xFF
           (if (logbitp 7 *pokey-audctl*)
               (logand *pokey-poly9* #xFF)
               (logand (ash *pokey-poly17* -9) #xFF))))
      ((= r 13) *pokey-serin*)
      ((= r 14) *pokey-irqst*)
      ((= r 15) *pokey-skstat*)
      (t #xFF))))

(defun pokey-write (reg val)
  "write VAL to POKEY register REG (0..15)"
  (declare (type u8 reg val))
  (setq *pokey-writes* (wrap 64 (+ *pokey-writes* 1)))
  (let ((r (logand reg #x0F)))
    (declare (type u8 r))
    (case r
      (0 (setf (aref *pokey-audf* 0) val))
      (1 (setf (aref *pokey-audc* 0) val))
      (2 (setf (aref *pokey-audf* 1) val))
      (3 (setf (aref *pokey-audc* 1) val))
      (4 (setf (aref *pokey-audf* 2) val))
      (5 (setf (aref *pokey-audc* 2) val))
      (6 (setf (aref *pokey-audf* 3) val))
      (7 (setf (aref *pokey-audc* 3) val))
      (8 (setq *pokey-audctl* val))
      (9 (dotimes (i 4) (pokey-reload-ch i)))
      (10 (setq *pokey-skstat* (logior *pokey-skstat* #xE0)))
      (11 nil) ; POTGO
      (13 (when (logbitp 4 *pokey-irqen*)
            (setq *pokey-irqst* (logand *pokey-irqst* #xEF))
            (pokey-update-irq)))
      (14 (setq *pokey-irqen* val
                *pokey-irqst* (logior *pokey-irqst* (logxor val #xFF)))
          (pokey-update-irq))
      (15 (setq *pokey-skctl* val)
          (when (= (logand val 3) 0)
            (setq *pokey-poly4* #x0F *pokey-poly5* #x1F
                  *pokey-poly9* #x1FF *pokey-poly17* #x1FFFF)))
      (t nil)))
  nil)

(defun pokey-step-polys ()
  "advance 4-, 5-, 9- and 17-bit LFSR poly counters by one 1.79 MHz clock"
  (when (/= (logand *pokey-skctl* 3) 0)
    ;; 4-bit LFSR: feedback = ~(b3 ^ b2) or standard non-zero maximal (b3 ^ b2)
    (let ((b4 (logand (logxor (ash *pokey-poly4* -3) (ash *pokey-poly4* -2)) 1))
          (b5 (logand (logxor (ash *pokey-poly5* -4) (ash *pokey-poly5* -2)) 1))
          (b9 (logand (logxor (ash *pokey-poly9* -8) (ash *pokey-poly9* -3)) 1))
          (b17 (logand (logxor (ash *pokey-poly17* -16) (ash *pokey-poly17* -11)) 1)))
      (declare (type u32 b4 b5 b9 b17))
      (setq *pokey-poly4*  (logand (logior (ash *pokey-poly4* 1) b4) #x0F)
            *pokey-poly5*  (logand (logior (ash *pokey-poly5* 1) b5) #x1F)
            *pokey-poly9*  (logand (logior (ash *pokey-poly9* 1) b9) #x1FF)
            *pokey-poly17* (logand (logior (ash *pokey-poly17* 1) b17) #x1FFFF))
      (when (= *pokey-poly4* 0)  (setq *pokey-poly4* #x0F))
      (when (= *pokey-poly5* 0)  (setq *pokey-poly5* #x1F))
      (when (= *pokey-poly9* 0)  (setq *pokey-poly9* #x1FF))
      (when (= *pokey-poly17* 0) (setq *pokey-poly17* #x1FFFF))))
  nil)

(defun pokey-channel-underflow (ch)
  "handle divider underflow on POKEY channel CH (0..3): output flip-flop and timer IRQ"
  (declare (type u8 ch))
  (let* ((audc (aref *pokey-audc* ch))
         (dist (ash audc -5))
         (p5 (logand *pokey-poly5* 1))
         (p4 (logand *pokey-poly4* 1))
         (p17 (if (logbitp 7 *pokey-audctl*) (logand *pokey-poly9* 1) (logand *pokey-poly17* 1))))
    (declare (type u8 audc dist) (type u32 p5 p4 p17))
    (unless (logbitp 4 audc) ; volume-only bypasses flip-flop
      (let ((gate (if (or (>= dist 4) (= p5 1)) 1 0)))
        (declare (type u8 gate))
        (when (= gate 1)
          (cond
            ((or (= dist 5) (= dist 7) (= dist 1) (= dist 3)) ; pure tone / 5-bit gated tone
             (setf (aref *pokey-out* ch) (logxor (aref *pokey-out* ch) 1)))
            ((or (= dist 2) (= dist 6)) ; 4-bit poly
             (setf (aref *pokey-out* ch) (logand p4 1)))
            (t ; 0 or 4: 17-bit/9-bit poly noise
             (setf (aref *pokey-out* ch) (logand p17 1))))))))
  ;; Timer IRQs: Ch0 -> bit 0, Ch1 -> bit 1, Ch3 -> bit 2
  (let ((irq-bit (case ch (0 #x01) (1 #x02) (3 #x04) (t 0))))
    (declare (type u8 irq-bit))
    (when (and (/= irq-bit 0) (/= (logand *pokey-irqen* irq-bit) 0))
      (setq *pokey-irqst* (logand *pokey-irqst* (logxor #xFF irq-bit)))
      (pokey-update-irq)))
  nil)

(defun pokey-tick-ch (ch)
  (declare (type u8 ch))
  (let ((c (aref *pokey-cnt* ch)))
    (declare (type u32 c))
    (if (<= c 1)
        (progn
          (pokey-reload-ch ch)
          (pokey-channel-underflow ch)
          1)
        (progn
          (setf (aref *pokey-cnt* ch) (- c 1))
          0))))

(defun pokey-step-cycles (cycles)
  "advance POKEY poly counters, dividers, audio channels and timer IRQs by CYCLES 1.79 MHz clocks"
  (declare (type u32 cycles))
  (let ((base-div (if (logbitp 0 *pokey-audctl*) 114 28))
        (ch1-fast (if (logbitp 6 *pokey-audctl*) 1 0))
        (ch3-fast (if (logbitp 5 *pokey-audctl*) 1 0))
        (join12   (if (logbitp 4 *pokey-audctl*) 1 0))
        (join34   (if (logbitp 3 *pokey-audctl*) 1 0)))
    (declare (type u32 base-div) (type u8 ch1-fast ch3-fast join12 join34))
    (dotimes (i cycles)
      (pokey-step-polys)
      (setq *pokey-base-cnt* (+ *pokey-base-cnt* 1))
      (let ((base-tick 0)
            (u0 0) (u2 0))
        (declare (type u8 base-tick u0 u2))
        (when (>= *pokey-base-cnt* base-div)
          (setq *pokey-base-cnt* 0 base-tick 1))
        ;; Channel 1 (index 0)
        (when (or (= ch1-fast 1) (= base-tick 1))
          (setq u0 (pokey-tick-ch 0)))
        ;; Channel 2 (index 1): clocked by Ch1 underflow if joined, else base-tick
        (when (if (= join12 1) (= u0 1) (= base-tick 1))
          (pokey-tick-ch 1))
        ;; Channel 3 (index 2)
        (when (or (= ch3-fast 1) (= base-tick 1))
          (setq u2 (pokey-tick-ch 2)))
        ;; Channel 4 (index 3): clocked by Ch3 underflow if joined, else base-tick
        (when (if (= join34 1) (= u2 1) (= base-tick 1))
          (pokey-tick-ch 3)))))
  nil)

(defun pokey-sample ()
  "current mixed 4-channel POKEY audio sample (signed s32, range -15360..+15360)"
  (let ((acc 0))
    (declare (type s32 acc))
    (dotimes (ch 4)
      (let* ((audc (aref *pokey-audc* ch))
             (vol (logand audc #x0F)))
        (declare (type u8 audc vol))
        (when (> vol 0)
          (let ((amp (* (the s32 vol) 256)))
            (declare (type s32 amp))
            (if (or (logbitp 4 audc) (= (aref *pokey-out* ch) 1))
                (setq acc (+ acc amp))
                (setq acc (- acc amp)))))))
    acc))
