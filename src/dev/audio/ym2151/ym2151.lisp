;;;; ym2151.lisp - Yamaha YM2151 (OPM) 8-channel 4-operator stereo FM synthesizer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Shared FM sound chip used by CPS-1, System 16/18/24/32, Konami/Namco/Atari
;;;; arcade boards and Sharp X68000.
;;;;
;;;; Registers (00h..FFh):
;;;;   01h      LFO reset (bit 1)
;;;;   08h      Key On/Off (bits 2..0 = channel, bits 6..3 = M1/C1/M2/C2 slots)
;;;;   0Fh      Noise control (bit 7 = enable on Ch7 C2, bits 4..0 = freq)
;;;;   10h/11h  Timer A 10-bit load value (10h = bits 9..2, 11h = bits 1..0)
;;;;   12h      Timer B 8-bit load value (ticks every 16 FM samples)
;;;;   14h      Timer control (0=LoadA, 1=LoadB, 2=IrqEnA, 3=IrqEnB, 4=RstA, 5=RstB, 7=CSM)
;;;;   18h/19h  LFO frequency / PMD (bit 7=1) & AMD (bit 7=0)
;;;;   1Bh      CT1/CT2 output pins (bits 7..6) and LFO waveform (bits 1..0)
;;;;   20h..27h RL pan (7=R, 6=L), Feedback (5..3), Connection/Algorithm (2..0)
;;;;   28h..2Fh Key Code (6..4 = octave, 3..0 = note)
;;;;   30h..37h Key Fraction (7..2 = 6-bit fraction)
;;;;   38h..3Fh PMS (6..4), AMS (1..0)
;;;;   40h..FFh 32 operators (4 slots x 8 ch): DT1/MUL, TL, KS/AR, AMS-EN/D1R, DT2/D2R, D1L/RR

(in-package :dev.audio.ym2151)

(declaim (type (simple-array u8 (256)) *opm-regs*)
         (type (simple-array u32 (32)) *opm-phase* *opm-pinc*)
         (type (simple-array u16 (32)) *opm-eg*)
         (type (simple-array u8 (32)) *opm-eg-state*)
         (type (simple-array s16 (8)) *opm-fb0* *opm-fb1*)
         (type (simple-array u16 (64)) *opm-qsin* *opm-exp64*)
         (type (simple-array u32 (16)) *opm-note-inc*)
         (type (simple-array u8 (4)) *opm-slot-from-reg*)
         (type u8 *opm-addr* *opm-status* *opm-tctrl* *opm-ct*
               *opm-ta-run* *opm-tb-run* *opm-tb-sub* *opm-eg-div*
               *opm-noise-cnt* *opm-noise-out* *opm-pmd* *opm-amd*)
         (type u16 *opm-ta-latch* *opm-ta-cnt* *opm-tb-latch* *opm-tb-cnt*)
         (type u32 *opm-noise-lfsr*)
         (type s32 *opm-out-l* *opm-out-r*)
         (type u64 *opm-writes*))

;; 64-entry quarter-sine table: round(4096 * sin(pi/2 * (i + 0.5) / 64)), 256-step full wave
(defparameter *opm-qsin*
  (make-array 64 :element-type 'u16
              :initial-contents
              '(  50  151  251  352  452  552  651  751  849  948 1045 1142 1239 1334 1429 1523
                1616 1708 1799 1889 1978 2065 2152 2237 2320 2403 2483 2563 2641 2717 2791 2864
                2935 3005 3072 3138 3202 3264 3324 3382 3437 3491 3543 3592 3640 3685 3728 3769
                3808 3844 3878 3910 3939 3966 3991 4013 4033 4050 4065 4077 4086 4092 4096 4096)))

;; 64-entry exponential attenuation table: round(4096 * 2^(-i/64)); full 10-bit atten via shift
(defparameter *opm-exp64*
  (make-array 64 :element-type 'u16
              :initial-contents
              '(4096 4052 4008 3965 3922 3880 3838 3797 3756 3716 3676 3636 3597 3558 3520 3482
                3444 3407 3371 3334 3298 3263 3228 3193 3158 3124 3091 3057 3025 2992 2960 2928
                2896 2865 2834 2804 2773 2743 2714 2685 2656 2627 2599 2571 2543 2516 2489 2462
                2435 2409 2383 2358 2332 2307 2282 2258 2233 2209 2185 2162 2139 2116 2093 2070)))

;; Base phase increments (20-bit accumulator, ~55930 Hz FM sample rate at 3.579545 MHz)
;; Indexed by OPM 4-bit note code (0=C#, 1=D, 2=D#, 4=E, 5=F, 6=F#, 8=G, 9=G#, 10=A, 12=A#, 13=B, 14=C)
;; at Octave 4 (A4 = 440 Hz -> inc ~ 8248; shifted by octave - 4)
(defparameter *opm-note-inc*
  (make-array 16 :element-type 'u32
              :initial-contents
              '(5196 5505 5832 5832 6179 6547 6936 6936
                7348 7785 8248 8248 8739 9258 9809 9809)))

;; Map register slot group (bits 4..3 of 40h..FFh) to internal slot order (0=M1, 1=C1, 2=M2, 3=C2)
(defparameter *opm-slot-from-reg*
  (make-array 4 :element-type 'u8 :initial-contents '(0 2 1 3)))

(defparameter *opm-regs* (make-array 256 :element-type 'u8 :initial-element 0))
(defparameter *opm-phase* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *opm-pinc* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *opm-eg* (make-array 32 :element-type 'u16 :initial-element 1023))
(defparameter *opm-eg-state* (make-array 32 :element-type 'u8 :initial-element 0)) ; 0=off,1=atk,2=d1,3=d2,4=rel
(defparameter *opm-fb0* (make-array 8 :element-type 's16 :initial-element 0))
(defparameter *opm-fb1* (make-array 8 :element-type 's16 :initial-element 0))

(defparameter *opm-addr* 0)
(defparameter *opm-status* 0)
(defparameter *opm-tctrl* 0)
(defparameter *opm-ct* 0)
(defparameter *opm-ta-latch* 0)
(defparameter *opm-ta-cnt* 0)
(defparameter *opm-tb-latch* 0)
(defparameter *opm-tb-cnt* 0)
(defparameter *opm-ta-run* 0)
(defparameter *opm-tb-run* 0)
(defparameter *opm-tb-sub* 0)
(defparameter *opm-eg-div* 0)
(defparameter *opm-noise-cnt* 0)
(defparameter *opm-noise-out* 1)
(defparameter *opm-noise-lfsr* 1)
(defparameter *opm-pmd* 0)
(defparameter *opm-amd* 0)
(defparameter *opm-out-l* 0)
(defparameter *opm-out-r* 0)
(defparameter *opm-writes* 0)

(defun ym2151-reset ()
  "reset all YM2151 registers, timers, operators and stereo output"
  (dotimes (i 256) (setf (aref *opm-regs* i) 0))
  (dotimes (i 32)
    (setf (aref *opm-phase* i) 0
          (aref *opm-pinc* i) 0
          (aref *opm-eg* i) 1023
          (aref *opm-eg-state* i) 0))
  (dotimes (ch 8)
    (setf (aref *opm-fb0* ch) 0 (aref *opm-fb1* ch) 0))
  (setq *opm-addr* 0 *opm-status* 0 *opm-tctrl* 0 *opm-ct* 0
        *opm-ta-latch* 0 *opm-ta-cnt* 0 *opm-tb-latch* 0 *opm-tb-cnt* 0
        *opm-ta-run* 0 *opm-tb-run* 0 *opm-tb-sub* 0 *opm-eg-div* 0
        *opm-noise-cnt* 0 *opm-noise-out* 1 *opm-noise-lfsr* 1
        *opm-pmd* 0 *opm-amd* 0 *opm-out-l* 0 *opm-out-r* 0 *opm-writes* 0)
  nil)

(defun opm-reg-slot (slot)
  "convert internal slot (0=M1, 1=C1, 2=M2, 3=C2) back to register offset group (0, 2, 1, 3)"
  (declare (type u8 slot))
  (aref *opm-slot-from-reg* (logand slot 3)))

(defun opm-update-ch-freq (ch)
  "recompute phase increments for all 4 operators of channel CH from KC, KF, MUL and DT2"
  (declare (type u8 ch))
  (let* ((kc (aref *opm-regs* (+ #x28 ch)))
         (kf (ash (aref *opm-regs* (+ #x30 ch)) -2))
         (oct (logand (ash kc -4) 7))
         (note (logand kc #x0F))
         (base (aref *opm-note-inc* note))
         (f0 (+ base (ash (* base kf) -10)))
         (scaled (if (>= oct 4)
                     (ash f0 (- oct 4))
                     (let ((rsh (- 4 oct)))
                       (declare (type u8 rsh))
                       (ash f0 (- rsh))))))
    (declare (type u8 kc kf oct note) (type u32 base f0 scaled))
    (dotimes (slot 4)
      (let* ((op (+ (* ch 4) slot))
             (rgrp (opm-reg-slot slot))
             (r40 (aref *opm-regs* (+ #x40 (* rgrp 8) ch)))
             (rC0 (aref *opm-regs* (+ #xC0 (* rgrp 8) ch)))
             (mul (logand r40 #x0F))
             (dt2 (logand (ash rC0 -6) 3))
             (dt2-mul (case dt2 (0 256) (1 319) (2 342) (t 364)))
             (fdt (ash (* scaled dt2-mul) -8))
             (inc (if (= mul 0) (ash fdt -1) (* fdt mul))))
        (declare (type u8 op rgrp r40 rC0 mul dt2) (type u32 dt2-mul fdt inc))
        (setf (aref *opm-pinc* op) inc))))
  nil)

(defun ym2151-write-addr (v)
  "latch YM2151 register index (00h..FFh)"
  (declare (type u8 v))
  (setq *opm-addr* v)
  nil)

(defun ym2151-write-data (v)
  "write V into currently latched YM2151 register"
  (declare (type u8 v))
  (let ((r *opm-addr*))
    (declare (type u8 r))
    (setf (aref *opm-regs* r) v)
    (setq *opm-writes* (+ *opm-writes* 1))
    (cond
      ((= r #x08)
       ;; Key On/Off: bits 2..0 = channel, bits 6..3 = M1/C1/M2/C2
       (let ((ch (logand v 7)))
         (declare (type u8 ch))
         (dotimes (slot 4)
           (let ((op (+ (* ch 4) slot)))
             (declare (type u8 op))
             (if (logbitp (+ slot 3) v)
                 (when (or (= (aref *opm-eg-state* op) 0) (= (aref *opm-eg-state* op) 4))
                   (setf (aref *opm-phase* op) 0
                         (aref *opm-eg-state* op) 1))
                 (when (and (/= (aref *opm-eg-state* op) 0) (/= (aref *opm-eg-state* op) 4))
                   (setf (aref *opm-eg-state* op) 4)))))))
      ((= r #x10)
       (setq *opm-ta-latch* (logior (ash v 2) (logand *opm-ta-latch* 3))))
      ((= r #x11)
       (setq *opm-ta-latch* (logior (logand *opm-ta-latch* #x3FC) (logand v 3))))
      ((= r #x12)
       (setq *opm-tb-latch* v))
      ((= r #x14)
       (when (logbitp 4 v) (setq *opm-status* (logand *opm-status* #xFE)))
       (when (logbitp 5 v) (setq *opm-status* (logand *opm-status* #xFD)))
       (let ((new-a (if (logbitp 0 v) 1 0))
             (new-b (if (logbitp 1 v) 1 0)))
         (declare (type u8 new-a new-b))
         (when (and (= new-a 1) (= *opm-ta-run* 0))
           (setq *opm-ta-cnt* *opm-ta-latch*))
         (when (and (= new-b 1) (= *opm-tb-run* 0))
           (setq *opm-tb-cnt* *opm-tb-latch* *opm-tb-sub* 0))
         (setq *opm-ta-run* new-a *opm-tb-run* new-b *opm-tctrl* v)))
      ((= r #x19)
       (if (logbitp 7 v)
           (setq *opm-pmd* (logand v #x7F))
           (setq *opm-amd* (logand v #x7F))))
      ((= r #x1B)
       (setq *opm-ct* (logand (ash v -6) 3)))
      ((and (>= r #x28) (<= r #x37))
       (opm-update-ch-freq (logand r 7)))
      ((and (>= r #x40) (<= r #x5F))
       (opm-update-ch-freq (logand r 7)))
      ((and (>= r #xC0) (<= r #xDF))
       (opm-update-ch-freq (logand r 7)))))
  nil)

(defun ym2151-read-status ()
  "read YM2151 status register (bit 0 = Timer A flag, bit 1 = Timer B flag)"
  (logand *opm-status* #x03))

(defun ym2151-irq-p ()
  "1 when an enabled YM2151 Timer A or Timer B overflow flag is pending"
  (if (or (and (logbitp 0 *opm-status*) (logbitp 2 *opm-tctrl*))
          (and (logbitp 1 *opm-status*) (logbitp 3 *opm-tctrl*)))
      1
      0))

(defun ym2151-ct-pins ()
  "2-bit CT2:CT1 output pins from register 1Bh bits 7..6"
  *opm-ct*)

(defun opm-step-timers ()
  "advance Timer A (1x) and Timer B (1/16x) by one FM sample"
  (when (= *opm-ta-run* 1)
    (let ((c (+ *opm-ta-cnt* 1)))
      (declare (type u16 c))
      (if (>= c 1024)
          (progn
            (setq *opm-ta-cnt* *opm-ta-latch*)
            (when (logbitp 2 *opm-tctrl*)
              (setq *opm-status* (logior *opm-status* #x01))))
          (setq *opm-ta-cnt* c))))
  (when (= *opm-tb-run* 1)
    (setq *opm-tb-sub* (+ *opm-tb-sub* 1))
    (when (>= *opm-tb-sub* 16)
      (setq *opm-tb-sub* 0)
      (let ((c (+ *opm-tb-cnt* 1)))
        (declare (type u16 c))
        (if (>= c 256)
            (progn
              (setq *opm-tb-cnt* *opm-tb-latch*)
              (when (logbitp 3 *opm-tctrl*)
                (setq *opm-status* (logior *opm-status* #x02))))
            (setq *opm-tb-cnt* c)))))
  nil)

(defun opm-sin-eval (phase-8 atten)
  "evaluate sine at 8-bit phase PHASE-8 (0..255) scaled by 10-bit attenuation ATTEN (0..1023)"
  (declare (type u8 phase-8) (type u16 atten))
  (if (>= atten 1000)
      0
      (let* ((quad (ash phase-8 -6))
             (idx (logand phase-8 #x3F))
             (qidx (if (logbitp 0 quad) (- 63 idx) idx))
             (s (aref *opm-qsin* qidx))
             (e (aref *opm-exp64* (logand atten #x3F)))
             (sh (ash atten -6))
             (mag (ash (ash (* s e) -12) (- sh))))
        (declare (type u8 quad idx qidx sh) (type u16 s e) (type s32 mag))
        (if (logbitp 1 quad) (- mag) mag))))

(defun opm-step-eg ()
  "advance all 32 operator ADSR envelope generators (clocked every 3 FM samples)"
  (dotimes (ch 8)
    (dotimes (slot 4)
      (let* ((op (+ (* ch 4) slot))
             (st (aref *opm-eg-state* op)))
        (declare (type u8 op st))
        (when (/= st 0)
          (let* ((rgrp (opm-reg-slot slot))
                 (ar (logand (aref *opm-regs* (+ #x80 (* rgrp 8) ch)) #x1F))
                 (d1r (logand (aref *opm-regs* (+ #xA0 (* rgrp 8) ch)) #x1F))
                 (d2r (logand (aref *opm-regs* (+ #xC0 (* rgrp 8) ch)) #x1F))
                 (rE0 (aref *opm-regs* (+ #xE0 (* rgrp 8) ch)))
                 (d1l-raw (logand (ash rE0 -4) #x0F))
                 (d1l (if (= d1l-raw 15) 992 (* d1l-raw 32)))
                 (rr (logand rE0 #x0F))
                 (eg (aref *opm-eg* op)))
            (declare (type u8 rgrp ar d1r d2r rE0 d1l-raw rr) (type u16 d1l eg))
            (case st
              (1 ;; Attack (exponential toward 0)
               (if (>= ar 31)
                   (setf (aref *opm-eg* op) 0 (aref *opm-eg-state* op) 2)
                   (when (> ar 0)
                     (let* ((rsh (- 5 (min 5 (ash ar -2))))
                            (step (max 1 (ash (+ eg 16) (- rsh))))
                            (neg (if (> eg step) (- eg step) 0)))
                       (declare (type u8 rsh) (type u16 step neg))
                       (setf (aref *opm-eg* op) neg)
                       (when (= neg 0) (setf (aref *opm-eg-state* op) 2))))))
              (2 ;; Decay 1 (linear toward D1L)
               (let ((inc (if (= d1r 0) 0 (max 1 (ash 1 (min 5 (ash d1r -2)))))))
                 (declare (type u16 inc))
                 (let ((neg (min 1023 (+ eg inc))))
                   (declare (type u16 neg))
                   (setf (aref *opm-eg* op) neg)
                   (when (>= neg d1l) (setf (aref *opm-eg-state* op) 3)))))
              (3 ;; Decay 2 / Sustain (linear toward 1023)
               (when (> d2r 0)
                 (let* ((inc (max 1 (ash 1 (min 5 (ash d2r -2)))))
                        (neg (min 1023 (+ eg inc))))
                   (declare (type u16 inc neg))
                   (setf (aref *opm-eg* op) neg)
                   (when (>= neg 1023) (setf (aref *opm-eg-state* op) 0)))))
              (t ;; Release (linear toward 1023)
               (let* ((inc (max 1 (ash 1 (min 5 (ash (+ (* rr 2) 1) -2)))))
                      (neg (min 1023 (+ eg inc))))
                 (declare (type u16 inc neg))
                 (setf (aref *opm-eg* op) neg)
                 (when (>= neg 1023) (setf (aref *opm-eg-state* op) 0))))))))))
  nil)

(defun opm-eval-op (ch slot mod-in)
  "evaluate operator (CH, SLOT) with phase modulation input MOD-IN"
  (declare (type u8 ch slot) (type s32 mod-in))
  (let* ((op (+ (* ch 4) slot))
         (rgrp (opm-reg-slot slot))
         (tl (logand (aref *opm-regs* (+ #x60 (* rgrp 8) ch)) #x7F))
         (att (min 1023 (+ (aref *opm-eg* op) (ash tl 3))))
         (ph (logand (+ (ash (aref *opm-phase* op) -12) (ash mod-in -6)) #xFF)))
    (declare (type u8 op rgrp tl ph) (type u16 att))
    (opm-sin-eval ph att)))

(defun ym2151-step ()
  "advance YM2151 by one FM sample (clock / 64) and update stereo L/R outputs"
  (opm-step-timers)
  ;; Advance noise LFSR
  (let* ((nreg (aref *opm-regs* #x0F))
         (nlim (max 1 (- 32 (logand nreg #x1F)))))
    (declare (type u8 nreg nlim))
    (setq *opm-noise-cnt* (+ *opm-noise-cnt* 1))
    (when (>= *opm-noise-cnt* nlim)
      (let* ((lfsr *opm-noise-lfsr*)
             (fb (logand (logxor lfsr (ash lfsr -3)) 1))
             (next (logior (ash lfsr -1) (ash fb 16))))
        (declare (type u32 lfsr fb next))
        (setq *opm-noise-cnt* 0
              *opm-noise-lfsr* (if (= next 0) 1 next)
              *opm-noise-out* (logand *opm-noise-lfsr* 1)))))
  ;; Advance EG every 3 samples
  (setq *opm-eg-div* (+ *opm-eg-div* 1))
  (when (>= *opm-eg-div* 3)
    (setq *opm-eg-div* 0)
    (opm-step-eg))
  ;; Advance phases and evaluate all 8 FM channels
  (let ((sum-l 0) (sum-r 0))
    (declare (type s32 sum-l sum-r))
    (dotimes (ch 8)
      (dotimes (slot 4)
        (let ((op (+ (* ch 4) slot)))
          (declare (type u8 op))
          (setf (aref *opm-phase* op) (logand (+ (aref *opm-phase* op) (aref *opm-pinc* op)) #xFFFFF))))
      (let* ((r20 (aref *opm-regs* (+ #x20 ch)))
             (con (logand r20 7))
             (fb (logand (ash r20 -3) 7))
             (fb-rsh (- 8 fb))
             (fb-mod (if (= fb 0) 0 (ash (+ (aref *opm-fb0* ch) (aref *opm-fb1* ch)) (- fb-rsh))))
             (o0 (opm-eval-op ch 0 fb-mod))
             (o1 0) (o2 0) (o3 0) (out 0))
        (declare (type u8 r20 con fb fb-rsh) (type s32 fb-mod o0 o1 o2 o3 out))
        (setf (aref *opm-fb1* ch) (aref *opm-fb0* ch)
              (aref *opm-fb0* ch) o0)
        (case con
          (0 (setq o1 (opm-eval-op ch 1 o0) o2 (opm-eval-op ch 2 o1) o3 (opm-eval-op ch 3 o2) out o3))
          (1 (setq o1 (opm-eval-op ch 1 0)  o2 (opm-eval-op ch 2 (+ o0 o1)) o3 (opm-eval-op ch 3 o2) out o3))
          (2 (setq o1 (opm-eval-op ch 1 0)  o2 (opm-eval-op ch 2 o1) o3 (opm-eval-op ch 3 (+ o0 o2)) out o3))
          (3 (setq o1 (opm-eval-op ch 1 o0) o2 (opm-eval-op ch 2 0)  o3 (opm-eval-op ch 3 (+ o1 o2)) out o3))
          (4 (setq o1 (opm-eval-op ch 1 o0) o2 (opm-eval-op ch 2 0)  o3 (opm-eval-op ch 3 o2) out (+ o1 o3)))
          (5 (setq o1 (opm-eval-op ch 1 o0) o2 (opm-eval-op ch 2 o0) o3 (opm-eval-op ch 3 o0) out (+ o1 o2 o3)))
          (6 (setq o1 (opm-eval-op ch 1 o0) o2 (opm-eval-op ch 2 0)  o3 (opm-eval-op ch 3 0)  out (+ o1 o2 o3)))
          (t (setq o1 (opm-eval-op ch 1 0)  o2 (opm-eval-op ch 2 0)  o3 (opm-eval-op ch 3 0)  out (+ o0 o1 o2 o3))))
        ;; Optional noise replacement on Ch7 C2 (slot 3)
        (when (and (= ch 7) (logbitp 7 (aref *opm-regs* #x0F)))
          (let* ((op31 31)
                 (tl (logand (aref *opm-regs* (+ #x60 24 7)) #x7F))
                 (att (min 1023 (+ (aref *opm-eg* op31) (ash tl 3))))
                 (namp (if (>= att 1000) 0 (ash (aref *opm-exp64* (logand att #x3F)) (- (ash att -6))))))
            (declare (type u8 op31 tl) (type u16 att) (type s32 namp))
            (setq out (if (= *opm-noise-out* 1) namp (- namp)))))
        (when (logbitp 6 r20) (setq sum-l (+ sum-l out)))
        (when (logbitp 7 r20) (setq sum-r (+ sum-r out)))))
    (when (> sum-l 32767) (setq sum-l 32767))
    (when (< sum-l -32768) (setq sum-l -32768))
    (when (> sum-r 32767) (setq sum-r 32767))
    (when (< sum-r -32768) (setq sum-r -32768))
    (setq *opm-out-l* sum-l *opm-out-r* sum-r))
  nil)

(defun ym2151-sample-l () *opm-out-l*)
(defun ym2151-sample-r () *opm-out-r*)
