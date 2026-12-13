;;;; psg.lisp - tests of the Game Boy's four sound channels: each driven by register number on the test's clock.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The registers by number (NR10 0 ... NR52 #x16) written at a time the test
;;;; moves, in the clock of 2^24 Hz the channels count (four to a Game Boy dot),
;;;; and the frame sequencer stepped by hand. The values are Pan Docs' [PANDOCS
;;;; "Audio Registers", "Audio Details"]: a square's period of 4 x (2048 - f)
;;;; dots for each of its 8 duty steps, the 50% duty's pattern (10000111) from
;;;; step 1 on, the wave channel's 2 x (2048 - f) dots a sample from sample 1 and
;;;; its volume shifts, the noise's divider and XNOR LFSR from 0, a length timer
;;;; of 64 - t1 steps, the sweep's overflow past 2047 at a step and at the
;;;; trigger, the envelope's step a period, a DAC off turning its channel off,
;;;; NR52's read of the channels on, the GBA's second wave bank (*PSG-BANKS* 1),
;;;; and the "Obscure Behavior" list's length, envelope and sweep cases.

(in-package :dev.audio.psg)

(defun check (label got want)
  (if (equal got want)
      (format t "ok ~A~%" label)
      (error "FAIL ~A: got ~S, want ~S" label got want)))

(defvar *t* 0)

(defun w (n v) (psg-write-nr n v *t*))
(defun at (n) (setq *t* (+ *t* n)) (psg-catch-up *t*) nil)
(defun sample (i) (aref *ps-sample* i))
(defun on-bits () (psg-read-nr #x16))
(defun seq (n) (dotimes (k n) (psg-seq-step *t*)))

(defun fresh (banks)
  (setq *t* 0 *psg-banks* banks)
  (psg-reset)
  (dotimes (k 32) (setf (aref *wv-ram* k) 0)))

(defun psg-main ()
  ;; ---- a square: 50% duty, volume 15, f 2047 -> a step every 16 clocks
  (fresh 0)
  (w #x07 #xF0) (w #x06 #x80) (w #x08 #xFF) (w #x09 #x87)
  (check "CH2 triggered: NR52's bit 1" (on-bits) 2)
  (let ((got '()))
    (dotimes (k 8) (at 16) (push (sample 1) got))
    (check "CH2 at 50% duty from step 1 (10000111): 4 steps low, 4 high, +-8 x 15" (reverse got)
           '(-120 -120 -120 -120 120 120 120 120)))
  (check "NR11 reads its duty" (psg-read-nr #x06) #x80)
  (check "NR12 reads as written" (psg-read-nr #x07) #xF0)
  ;; ---- the DAC off (NR22's top 5 bits 0) turns the channel off
  (w #x07 #x07)
  (check "CH2's DAC off: NR52's bit 1 clear" (on-bits) 0)
  ;; ---- the length: t1 63 -> 1 step; the counter on (NR14 bit 6)
  (fresh 0)
  (w #x02 #xF0) (w #x01 #x3F) (w #x04 #xC7)
  (check "CH1 on with its length" (on-bits) 1)
  (seq 1)
  (check "CH1 off after one length step (64 - 63)" (on-bits) 0)
  ;; ---- the length off: the counter does not run
  (fresh 0)
  (w #x02 #xF0) (w #x01 #x3F) (w #x04 #x87)
  (seq 8)
  (check "CH1 with its length off: still on after 8 steps" (on-bits) 1)
  ;; ---- the sweep: up by f >> 1; f #x700 + #x380 passes 2047 at the trigger's check
  (fresh 0)
  (w #x00 #x11) (w #x02 #xF0) (w #x03 #x00) (w #x04 #x87)
  (check "the sweep past 2047 at the trigger: CH1 off at once" (on-bits) 0)
  ;; f #x500: #x780 at the first sweep step (2), then #xB40 in the second check: off
  (fresh 0)
  (w #x00 #x11) (w #x02 #xF0) (w #x03 #x00) (w #x04 #x85)
  (seq 2)
  (check "the sweep before its step: CH1 on" (on-bits) 1)
  (seq 1)
  (check "the sweep's step writes #x780, the second check passes 2047: CH1 off" (list (on-bits) (aref *ps-freq* 0))
         '(0 #x780))
  (check "NR10 reads as written" (psg-read-nr #x00) #x11)
  ;; ---- the sweep down: f #x400 - #x200 at the first sweep step
  (fresh 0)
  (w #x00 #x19) (w #x02 #xF0) (w #x03 #x00) (w #x04 #x84)
  (seq 3)
  (check "the sweep down: f #x400 -> #x200, CH1 on" (list (on-bits) (aref *ps-freq* 0)) '(1 #x200))
  (w #x00 #x11)
  (check "the direction cleared after a subtraction: CH1 off" (on-bits) 0)
  ;; ---- the envelope: 15 down, a step every period of 1, at the sequencer's step 7
  (fresh 0)
  (w #x07 #xF1) (w #x06 #x80) (w #x08 #xFF) (w #x09 #x87)
  (seq 7)
  (check "the envelope before step 7: 15" (aref *env-vol* 1) 15)
  (seq 1)
  (check "the envelope at step 7: 14" (aref *env-vol* 1) 14)
  (seq 8)
  (check "a period later: 13" (aref *env-vol* 1) 13)
  ;; ---- the wave channel: 2 x (2048 - f) dots a sample, 8 clocks at f 2047; samples 0, 1, 2, 3 at 100%
  (fresh 0)
  (setf (aref *wv-ram* 0) #x01 (aref *wv-ram* 1) #x23)
  (w #x0A #x80) (w #x0C #x20) (w #x0D #xFF) (w #x0E #x87)
  (check "CH3 triggered: NR52's bit 2" (on-bits) 4)
  (let ((got '()))
    (dotimes (k 4) (at 8) (push (sample 2) got))
    (check "CH3 at 100% from sample 1: (s - 8) x 16" (reverse got) '(-112 -96 -80 -128)))
  (w #x0C #x40)
  (at 8)
  (check "CH3 at 50%: the next sample, 0, (0 - 8) x 8" (sample 2) -64)
  (w #x0A #x00)
  (check "CH3's DAC off (NR30 bit 7): NR52's bit 2 clear" (on-bits) 0)
  (check "NR30 on a Game Boy reads its DAC bit only" (progn (w #x0A #xE0) (psg-read-nr #x0A)) #x80)
  ;; ---- the GBA's second bank: NR30 bit 6 the bank played, 5 both banks
  (fresh 1)
  (w #x0A #xE0)
  (check "NR30 on a GBA reads its bank bits" (psg-read-nr #x0A) #xE0)
  ;; ---- the noise: r 0, s 0 -> a step every 32 clocks; the 15-bit LFSR's first bits
  (fresh 0)
  (w #x11 #xF0) (w #x12 #x00) (w #x13 #x80)
  (check "CH4 triggered: NR52's bit 3" (on-bits) 8)
  (let ((got '()))
    (dotimes (k 4) (at 32) (push (sample 3) got))
    (check "CH4's first steps, the LFSR from 0: bit 0 low" (reverse got) '(-120 -120 -120 -120)))
  (check "CH4's LFSR after 4 clocks: 1s fed in from the top" *nz-lfsr* #x7800)
  (w #x12 #xE0) (at 4096)
  (check "CH4 with a shift of 14: the LFSR has no clock" *nz-lfsr* #x7800)
  (check "NR43 reads as written" (progn (w #x12 #x5B) (psg-read-nr #x12)) #x5B)
  ;; ---- the lengths' obscure cases
  (fresh 0)
  (w #x02 #xF0) (w #x04 #x80)
  (check "a trigger with the length run out: 64" (aref *ps-len* 0) 64)
  (fresh 0)
  (seq 1)                                 ; the next step (1) makes no length step
  (w #x02 #xF0) (w #x04 #xC0)
  (check "the same with the length counting, before step 1: 63" (aref *ps-len* 0) 63)
  (fresh 0)
  (w #x02 #xF0) (w #x01 #x3E) (w #x04 #x80)      ; length 2, not counting
  (seq 1)
  (w #x04 #x40)
  (check "the enable turned on before step 1: one length step at once" (list (aref *ps-len* 0) (on-bits)) '(1 1))
  (w #x04 #x00) (w #x04 #x40)
  (check "again, the length at 0 without a trigger: CH1 off" (list (aref *ps-len* 0) (on-bits)) '(0 0))
  (fresh 0)
  (dotimes (k 7) (seq 1))                 ; the next step is 7
  (w #x07 #xF3) (w #x09 #x80)
  (check "a trigger before step 7: the envelope's timer one longer (3 + 1)" (aref *env-step* 1) 4)
  ;; ---- the sound's power: the lengths on a monochrome console
  (fresh 0)
  (w #x01 #x30) (w #x06 #x20)
  (setq *psg-dmg* 1) (psg-power-off)
  (check "power off on a monochrome console: the lengths kept" (list (aref *ps-len* 0) (aref *ps-len* 1)) '(16 32))
  (psg-write-len #x01 #x3F)
  (check "and written with the sound off" (aref *ps-len* 0) 1)
  (setq *psg-dmg* 0) (psg-power-off)
  (check "power off on the others: the lengths cleared" (list (aref *ps-len* 0) (aref *ps-len* 1)) '(0 0))
  (seq 3) (psg-power-on)
  (check "power on: the sequencer's next step 0" *fs-step* 0)
  ;; ---- NR50, NR51 and the reset
  (fresh 0)
  (w #x14 #x35) (w #x15 #x9C)
  (check "NR50, NR51 read back" (list (psg-read-nr #x14) (psg-read-nr #x15)) '(#x35 #x9C))
  (setf (aref *wv-ram* 5) #xAB)
  (psg-reset)
  (check "the reset: NR50, NR51 0, the wave RAM kept" (list (psg-read-nr #x14) (psg-read-nr #x15) (aref *wv-ram* 5))
         '(0 0 #xAB))
  nil)

(psg-main)
