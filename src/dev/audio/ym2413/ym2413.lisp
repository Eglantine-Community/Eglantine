;;;; ym2413.lisp - Yamaha YM2413 (OPLL) 9-ch 2-op FM + 5-ch rhythm synthesizer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Shared FM chip used by MSX-MUSIC (FM-PAC), Master System FM Sound Unit,
;;;; Sega/Konami/Jaleco/CAVE arcade hardware, and VRC7-class boards.
;;;;
;;;; Register map (00h..38h):
;;;;   00h..07h  Custom instrument patch 0 (mod/car AM/VIB/EG/KSR/MULT, KSL/TL, DC/FB, AR/DR, SL/RR)
;;;;   0Eh       Rhythm control (bit 5=Rhythm mode, bits 4..0=BD/SD/TOM/TCY/HH key-on)
;;;;   10h..18h  F-Number low 8 bits (ch 0..8)
;;;;   20h..28h  SUS(5), Key-On(4), Block(3..1), F-Number MSB(0)
;;;;   30h..38h  Instrument (7..4: 0=custom, 1..15=ROM patches) & Volume (3..0: 0=max..15=mute)

(in-package :dev.audio.ym2413)

(declaim (type (simple-array u8 (64)) *opll-regs*)
         (type (simple-array u8 (128)) *opll-patches*)
         (type (simple-array u8 (16)) *opll-mult*)
         (type (simple-array u16 (64)) *opll-qsin* *opll-exp64*)
         (type (simple-array u32 (18)) *opll-phase*)
         (type (simple-array u16 (18)) *opll-eg*)
         (type (simple-array u8 (18)) *opll-eg-state*)
         (type (simple-array s16 (9)) *opll-fb0* *opll-fb1*)
         (type (simple-array u16 (5)) *opll-rhy-env*)
         (type (simple-array u32 (5)) *opll-rhy-phase*)
         (type u8 *opll-addr* *opll-eg-div* *opll-rhy-prev*)
         (type u32 *opll-noise*)
         (type s32 *opll-out*)
         (type u64 *opll-writes*))

;; 64-entry quarter-sine table: round(4096 * sin(pi/2 * (i + 0.5) / 64))
(defparameter *opll-qsin*
  (make-array 64 :element-type 'u16
              :initial-contents
              '(  50  151  251  352  452  552  651  751  849  948 1045 1142 1239 1334 1429 1523
                1616 1708 1799 1889 1978 2065 2152 2237 2320 2403 2483 2563 2641 2717 2791 2864
                2935 3005 3072 3138 3202 3264 3324 3382 3437 3491 3543 3592 3640 3685 3728 3769
                3808 3844 3878 3910 3939 3966 3991 4013 4033 4050 4065 4077 4086 4092 4096 4096)))

;; 64-entry exponential attenuation table: round(4096 * 2^(-i/64))
(defparameter *opll-exp64*
  (make-array 64 :element-type 'u16
              :initial-contents
              '(4096 4052 4008 3965 3922 3880 3838 3797 3756 3716 3676 3636 3597 3558 3520 3482
                3444 3407 3371 3334 3298 3263 3228 3193 3158 3124 3091 3057 3025 2992 2960 2928
                2896 2865 2834 2804 2773 2743 2714 2685 2656 2627 2599 2571 2543 2516 2489 2462
                2435 2409 2383 2358 2332 2307 2282 2258 2233 2209 2185 2162 2139 2116 2093 2070)))

;; YM2413 frequency multiplier table (x2 fixed-point: 1=0.5, 2=1, 4=2, ..., 30=15)
(defparameter *opll-mult*
  (make-array 16 :element-type 'u8
              :initial-contents '(1 2 4 6 8 10 12 14 16 18 20 20 24 24 30 30)))

;; 16 x 8-byte patch table: 0=custom (read from *opll-regs* 0..7), 1..15=Yamaha YM2413 ROM presets
;; (Violin, Guitar, Piano, Flute, Clarinet, Oboe, Trumpet, Organ, Horn, Synth,
;;  Harpsichord, Vibraphone, Synth Bass, Acoustic Bass, Electric Guitar)
(defparameter *opll-patches*
  (make-array 128 :element-type 'u8
              :initial-contents
              '(;; 0: User/custom placeholder
                #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
                ;; 1: Violin
                #x71 #x61 #x1E #x17 #xD0 #x78 #x00 #x17
                ;; 2: Guitar
                #x13 #x41 #x1A #x0D #xD8 #xF7 #x23 #x13
                ;; 3: Piano
                #x13 #x01 #x99 #x00 #xF2 #xC4 #x21 #x23
                ;; 4: Flute
                #x11 #x61 #x0E #x07 #x8D #x64 #x70 #x27
                ;; 5: Clarinet
                #x32 #x21 #x1E #x06 #xE1 #x76 #x01 #x28
                ;; 6: Oboe
                #x31 #x22 #x16 #x05 #xE0 #x71 #x00 #x18
                ;; 7: Trumpet
                #x21 #x61 #x1D #x07 #x82 #x81 #x11 #x07
                ;; 8: Organ
                #x33 #x21 #x2D #x13 #xB0 #x70 #x00 #x07
                ;; 9: Horn
                #x61 #x61 #x1B #x06 #x64 #x65 #x10 #x17
                ;; 10: Synthesizer
                #x41 #x61 #x0B #x18 #x85 #xF0 #x81 #x07
                ;; 11: Harpsichord
                #x33 #x01 #x83 #x11 #xEA #xEF #x10 #x04
                ;; 12: Vibraphone
                #x17 #xC1 #x24 #x07 #xF8 #xF8 #x22 #x12
                ;; 13: Synth Bass
                #x61 #x50 #x0C #x05 #xC2 #xF5 #x20 #x42
                ;; 14: Acoustic Bass
                #x01 #x01 #x55 #x03 #xC9 #x95 #x03 #x02
                ;; 15: Electric Guitar
                #x61 #x41 #x89 #x03 #xF1 #xE4 #xC0 #x13)))

(defparameter *opll-regs* (make-array 64 :element-type 'u8 :initial-element 0))
(defparameter *opll-phase* (make-array 18 :element-type 'u32 :initial-element 0))
(defparameter *opll-eg* (make-array 18 :element-type 'u16 :initial-element 1023))
(defparameter *opll-eg-state* (make-array 18 :element-type 'u8 :initial-element 0))
(defparameter *opll-fb0* (make-array 9 :element-type 's16 :initial-element 0))
(defparameter *opll-fb1* (make-array 9 :element-type 's16 :initial-element 0))
(defparameter *opll-rhy-env* (make-array 5 :element-type 'u16 :initial-element 1023))
(defparameter *opll-rhy-phase* (make-array 5 :element-type 'u32 :initial-element 0))

(defparameter *opll-addr* 0)
(defparameter *opll-eg-div* 0)
(defparameter *opll-rhy-prev* 0)
(defparameter *opll-noise* 1)
(defparameter *opll-out* 0)
(defparameter *opll-writes* 0)

(defun ym2413-reset ()
  "reset Yamaha YM2413 OPLL state"
  (dotimes (i 64) (setf (aref *opll-regs* i) 0))
  (dotimes (i 18)
    (setf (aref *opll-phase* i) 0
          (aref *opll-eg* i) 1023
          (aref *opll-eg-state* i) 0))
  (dotimes (i 9)
    (setf (aref *opll-fb0* i) 0
          (aref *opll-fb1* i) 0))
  (dotimes (i 5)
    (setf (aref *opll-rhy-env* i) 1023
          (aref *opll-rhy-phase* i) 0))
  (setq *opll-addr* 0 *opll-eg-div* 0 *opll-rhy-prev* 0
        *opll-noise* #x400001 *opll-out* 0 *opll-writes* 0)
  nil)

(defun opll-patch-byte (inst idx)
  "read byte IDX (0..7) of instrument INST (0=custom regs 0..7, 1..15=ROM table)"
  (declare (type u32 inst idx))
  (if (= inst 0)
      (aref *opll-regs* (logand idx 7))
      (aref *opll-patches* (+ (ash (logand inst #x0F) 3) (logand idx 7)))))

(defun opll-sine (phase-idx half-wave)
  "quarter-sine lookup for 8-bit PHASE-IDX (0..255); HALF-WAVE!=0 rectifies negative half"
  (declare (type u32 phase-idx) (type u8 half-wave))
  (let* ((p (logand phase-idx #xFF))
         (neg (>= p 128))
         (q (logand p 127))
         (idx (if (< q 64) q (- 127 q)))
         (v (aref *opll-qsin* idx)))
    (declare (type u32 p q idx) (type s32 v))
    (if neg
        (if (/= half-wave 0) 0 (- v))
        v)))

(defun opll-atten (val atten10)
  "apply 10-bit exponential attenuation (0=0 dB, 1023=mute) to signed VAL"
  (declare (type s32 val) (type u32 atten10))
  (if (>= atten10 768)
      0
      (let* ((sh (ash atten10 -6))
             (frac (logand atten10 63))
             (gain (aref *opll-exp64* frac))
             (neg (< val 0))
             (av (if neg (- val) val))
             (scaled (ash (* av gain) (- (+ 12 sh)))))
        (declare (type u32 sh frac gain av scaled))
        (if neg (- (the s32 scaled)) (the s32 scaled)))))

(defun ym2413-write-addr (reg)
  (declare (type u8 reg))
  (setq *opll-addr* (logand reg #x3F)
        *opll-writes* (+ *opll-writes* 1))
  nil)

(defun ym2413-write-data (val)
  (declare (type u8 val))
  (let ((r *opll-addr*))
    (declare (type u8 r))
    (setq *opll-writes* (+ *opll-writes* 1))
    (cond
      ((<= r #x07)
       (setf (aref *opll-regs* r) val))
      ((= r #x0E)
       (let ((prev *opll-rhy-prev*))
         (declare (type u8 prev))
         (setf (aref *opll-regs* r) val
               *opll-rhy-prev* val)
         ;; Rising edge on rhythm bits 4..0 triggers BD(0), SD(1), TOM(2), TCY(3), HH(4)
         (when (/= (logand val #x20) 0)
           (dotimes (k 5)
             (let ((bit (ash 1 (- 4 k))))
               (declare (type u8 bit))
               (when (and (/= (logand val bit) 0) (= (logand prev bit) 0))
                 (setf (aref *opll-rhy-env* k) 0
                       (aref *opll-rhy-phase* k) 0)))))))
      ((and (>= r #x10) (<= r #x18))
       (setf (aref *opll-regs* r) val))
      ((and (>= r #x20) (<= r #x28))
       (let* ((ch (- r #x20))
              (old-on (logand (aref *opll-regs* r) #x10))
              (new-on (logand val #x10))
              (s0 (ash ch 1))
              (s1 (+ s0 1)))
         (declare (type u32 ch old-on new-on s0 s1))
         (setf (aref *opll-regs* r) val)
         (cond
           ((and (= old-on 0) (/= new-on 0))
            ;; Key-On: start attack on modulator and carrier
            (setf (aref *opll-phase* s0) 0
                  (aref *opll-phase* s1) 0
                  (aref *opll-eg-state* s0) 1
                  (aref *opll-eg-state* s1) 1)
            (when (>= (aref *opll-eg* s0) 512) (setf (aref *opll-eg* s0) 512))
            (when (>= (aref *opll-eg* s1) 512) (setf (aref *opll-eg* s1) 512)))
           ((and (/= old-on 0) (= new-on 0))
            ;; Key-Off: move active slots to release
            (when (/= (aref *opll-eg-state* s0) 0) (setf (aref *opll-eg-state* s0) 4))
            (when (/= (aref *opll-eg-state* s1) 0) (setf (aref *opll-eg-state* s1) 4))))))
      ((and (>= r #x30) (<= r #x38))
       (setf (aref *opll-regs* r) val))))
  nil)

(defun ym2413-write (port val)
  "2-port write interface: even port = register address, odd port = register data"
  (declare (type u32 port) (type u8 val))
  (if (= (logand port 1) 0)
      (ym2413-write-addr val)
      (ym2413-write-data val))
  nil)

(defun opll-step-slot-eg (slot ar dr sl rr eg-type sus)
  (declare (type u32 slot ar dr sl rr eg-type sus))
  (let ((st (aref *opll-eg-state* slot))
        (lvl (aref *opll-eg* slot)))
    (declare (type u8 st) (type u32 lvl))
    (cond
      ((= st 1) ; Attack
       (let ((step (if (= ar 0) 0 (if (>= ar 15) 1024 (ash 1 (min 9 (ash ar -1)))))))
         (declare (type u32 step))
         (if (<= lvl step)
             (setf (aref *opll-eg* slot) 0 (aref *opll-eg-state* slot) 2)
             (setf (aref *opll-eg* slot) (- lvl step)))))
      ((= st 2) ; Decay
       (let ((target (ash sl 5))
             (step (if (= dr 0) 0 (max 1 (ash 1 (max 0 (- (ash dr -1) 2)))))))
         (declare (type u32 target step))
         (let ((nl (min 1023 (+ lvl step))))
           (declare (type u32 nl))
           (setf (aref *opll-eg* slot) nl)
           (when (>= nl target)
             (setf (aref *opll-eg-state* slot) (if (/= eg-type 0) 3 4))))))
      ((= st 3) ; Sustain (percussive=0 decays in state 4, sustained=1 holds)
       nil)
      ((= st 4) ; Release
       (let* ((eff-rr (if (/= sus 0) 5 rr))
              (step (if (= eff-rr 0) 1 (max 1 (ash 1 (max 0 (- (ash eff-rr -1) 1)))))))
         (declare (type u32 eff-rr step))
         (let ((nl (min 1023 (+ lvl step))))
           (declare (type u32 nl))
           (setf (aref *opll-eg* slot) nl)
           (when (>= nl 1023)
             (setf (aref *opll-eg-state* slot) 0)))))))
  nil)

(defun opll-step-noise ()
  (let* ((n *opll-noise*)
         (b (logand (logxor n (ash n -14) (ash n -15) (ash n -22)) 1)))
    (declare (type u32 n b))
    (setq *opll-noise* (logior (ash n -1) (ash b 22)))
    (logand n 1)))

(defun opll-step-channel (ch tick-eg)
  "step melodic 2-operator FM channel CH (0..8) and return signed sample"
  (declare (type u32 ch) (type u8 tick-eg))
  (let* ((r10 (aref *opll-regs* (+ #x10 ch)))
         (r20 (aref *opll-regs* (+ #x20 ch)))
         (r30 (aref *opll-regs* (+ #x30 ch)))
         (inst (logand (ash r30 -4) #x0F))
         (vol (logand r30 #x0F))
         (fnum (logior r10 (ash (logand r20 1) 8)))
         (blk (logand (ash r20 -1) 7))
         (sus (logand (ash r20 -5) 1))
         (p0 (opll-patch-byte inst 0))
         (p1 (opll-patch-byte inst 1))
         (p2 (opll-patch-byte inst 2))
         (p3 (opll-patch-byte inst 3))
         (p4 (opll-patch-byte inst 4))
         (p5 (opll-patch-byte inst 5))
         (p6 (opll-patch-byte inst 6))
         (p7 (opll-patch-byte inst 7))
         (s0 (ash ch 1))
         (s1 (+ s0 1))
         (base-inc (ash fnum blk))
         (inc0 (ash (* base-inc (aref *opll-mult* (logand p0 #x0F))) -2))
         (inc1 (ash (* base-inc (aref *opll-mult* (logand p1 #x0F))) -2)))
    (declare (type u32 r10 r20 r30 inst vol fnum blk sus p0 p1 p2 p3 p4 p5 p6 p7 s0 s1 base-inc inc0 inc1))
    ;; Advance phases
    (setf (aref *opll-phase* s0) (logand (+ (aref *opll-phase* s0) inc0) #xFFFFF)
          (aref *opll-phase* s1) (logand (+ (aref *opll-phase* s1) inc1) #xFFFFF))
    ;; Advance envelope generators
    (when (/= tick-eg 0)
      (opll-step-slot-eg s0 (ash p4 -4) (logand p4 #x0F) (ash p6 -4) (logand p6 #x0F)
                         (logand (ash p0 -5) 1) sus)
      (opll-step-slot-eg s1 (ash p5 -4) (logand p5 #x0F) (ash p7 -4) (logand p7 #x0F)
                         (logand (ash p1 -5) 1) sus))
    (if (= (aref *opll-eg-state* s1) 0)
        0
        (let* ((fb (logand p3 7))
               (fb-sum (+ (the s32 (aref *opll-fb0* ch)) (the s32 (aref *opll-fb1* ch))))
               (fb-mod (if (= fb 0) 0 (ash fb-sum (- (- 9 fb)))))
               (mod-p (logand (+ (ash (aref *opll-phase* s0) -12) fb-mod) #xFF))
               (mod-raw (opll-sine mod-p (logand (ash p3 -3) 1)))
               (mod-att (+ (aref *opll-eg* s0) (ash (logand p2 #x3F) 3)))
               (mod-out (opll-atten mod-raw mod-att))
               (car-p (logand (+ (ash (aref *opll-phase* s1) -12) (ash mod-out -4)) #xFF))
               (car-raw (opll-sine car-p (logand (ash p3 -4) 1)))
               (car-att (+ (aref *opll-eg* s1) (ash vol 5))))
          (declare (type u32 fb mod-p mod-att car-p car-att) (type s32 fb-sum fb-mod mod-raw mod-out car-raw))
          (setf (aref *opll-fb1* ch) (aref *opll-fb0* ch)
                (aref *opll-fb0* ch) (max -32768 (min 32767 mod-out)))
          (opll-atten car-raw car-att)))))

(defun opll-step-rhythm (tick-eg)
  "step 5-channel rhythm section (BD, SD, TOM, TCY, HH) and return signed mix"
  (declare (type u8 tick-eg))
  (let ((acc 0)
        (nbit (opll-step-noise))
        (v-bd  (logand (aref *opll-regs* #x36) #x0F))
        (v-hh  (logand (ash (aref *opll-regs* #x37) -4) #x0F))
        (v-sd  (logand (aref *opll-regs* #x37) #x0F))
        (v-tom (logand (ash (aref *opll-regs* #x38) -4) #x0F))
        (v-tcy (logand (aref *opll-regs* #x38) #x0F)))
    (declare (type s32 acc) (type u32 nbit v-bd v-hh v-sd v-tom v-tcy))
    ;; Decay envelopes for 5 rhythm voices (BD, SD, TOM, TCY, HH)
    (when (/= tick-eg 0)
      (dotimes (k 5)
        (let ((e (aref *opll-rhy-env* k)))
          (declare (type u32 e))
          (when (< e 1023)
            (let ((rate (cond ((= k 0) 10) ((= k 1) 18) ((= k 2) 14) ((= k 3) 8) (t 24))))
              (declare (type u32 rate))
              (setf (aref *opll-rhy-env* k) (min 1023 (+ e rate))))))))
    ;; BD (k=0): low-frequency sine thump
    (when (< (aref *opll-rhy-env* 0) 768)
      (setf (aref *opll-rhy-phase* 0) (logand (+ (aref *opll-rhy-phase* 0) 1400) #xFFFFF))
      (setq acc (+ acc (opll-atten (opll-sine (ash (aref *opll-rhy-phase* 0) -12) 0)
                                   (+ (aref *opll-rhy-env* 0) (ash v-bd 5))))))
    ;; SD (k=1): white noise burst
    (when (< (aref *opll-rhy-env* 1) 768)
      (setq acc (+ acc (opll-atten (if (/= nbit 0) 3072 -3072)
                                   (+ (aref *opll-rhy-env* 1) (ash v-sd 5))))))
    ;; TOM (k=2): medium pitched sine
    (when (< (aref *opll-rhy-env* 2) 768)
      (setf (aref *opll-rhy-phase* 2) (logand (+ (aref *opll-rhy-phase* 2) 3200) #xFFFFF))
      (setq acc (+ acc (opll-atten (opll-sine (ash (aref *opll-rhy-phase* 2) -12) 0)
                                   (+ (aref *opll-rhy-env* 2) (ash v-tom 5))))))
    ;; TCY (k=3) & HH (k=4): metallic noise
    (when (< (aref *opll-rhy-env* 3) 768)
      (setq acc (+ acc (opll-atten (if (/= nbit 0) 2400 -2400)
                                   (+ (aref *opll-rhy-env* 3) (ash v-tcy 5))))))
    (when (< (aref *opll-rhy-env* 4) 768)
      (setq acc (+ acc (opll-atten (if (/= nbit 0) 2000 -2000)
                                   (+ (aref *opll-rhy-env* 4) (ash v-hh 5))))))
    acc))

(defun ym2413-step ()
  "advance YM2413 by one FM sample (~49716 Hz at 3.579545 MHz / 72)"
  (setq *opll-eg-div* (logand (+ *opll-eg-div* 1) 3))
  (let* ((tick-eg (if (= *opll-eg-div* 0) 1 0))
         (rhy-on (/= (logand (aref *opll-regs* #x0E) #x20) 0))
         (n-mel (if rhy-on 6 9))
         (mix 0))
    (declare (type u8 tick-eg) (type u32 n-mel) (type s32 mix))
    (dotimes (ch n-mel)
      (setq mix (+ mix (opll-step-channel ch tick-eg))))
    (when rhy-on
      (setq mix (+ mix (opll-step-rhythm tick-eg))))
    (setq *opll-out* (max -32768 (min 32767 (ash mix -1)))))
  nil)

(defun ym2413-sample ()
  "current signed 16-bit mono sample (-32768..+32767)"
  *opll-out*)
