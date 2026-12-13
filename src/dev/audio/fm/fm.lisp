;;;; fm.lisp - shared Yamaha FM synthesis tables, operator maths, ADSR, algorithms and Timer A/B.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Factored core used by src/dev/audio/{ym2151,ym2203,ym2413,ym2610}.

(in-package :dev.audio.fm)

(declaim (type (simple-array u16 (64)) *fm-qsin* *fm-exp64*)
         (type (simple-array u8 (4)) *fm-slot-from-reg*))

;; 64-entry quarter-sine table: round(4096 * sin(pi/2 * (i + 0.5) / 64)), 256-step full wave
(defparameter *fm-qsin*
  (make-array 64 :element-type 'u16
              :initial-contents
              '(  50  151  251  352  452  552  651  751  849  948 1045 1142 1239 1334 1429 1523
                1616 1708 1799 1889 1978 2065 2152 2237 2320 2403 2483 2563 2641 2717 2791 2864
                2935 3005 3072 3138 3202 3264 3324 3382 3437 3491 3543 3592 3640 3685 3728 3769
                3808 3844 3878 3910 3939 3966 3991 4013 4033 4050 4065 4077 4086 4092 4096 4096)))

;; 64-entry exponential attenuation table: round(4096 * 2^(-i/64)); full 10-bit atten via shift
(defparameter *fm-exp64*
  (make-array 64 :element-type 'u16
              :initial-contents
              '(4096 4052 4008 3965 3922 3880 3838 3797 3756 3716 3676 3636 3597 3558 3520 3482
                3444 3407 3371 3334 3298 3263 3228 3193 3158 3124 3091 3057 3025 2992 2960 2928
                2896 2865 2834 2804 2773 2743 2714 2685 2656 2627 2599 2571 2543 2516 2489 2462
                2435 2409 2383 2358 2332 2307 2282 2258 2233 2209 2185 2162 2139 2116 2093 2070)))

;; OPM/OPN internal slot order (0=S1, 1=S2, 2=S3, 3=S4) <-> register group offset (0, 2, 1, 3)
(defparameter *fm-slot-from-reg*
  (make-array 4 :element-type 'u8 :initial-contents '(0 2 1 3)))

(defun fm-reg-slot (slot)
  "convert internal slot (0..3) to OPM/OPN register group index (0, 2, 1, 3)"
  (declare (type u8 slot))
  (aref *fm-slot-from-reg* (logand slot 3)))

;;; ---- Operator waveform, attenuation, feedback & clamping ------------------------------------

(defun fm-sine (phase-idx half-wave)
  "quarter-sine lookup for 8-bit PHASE-IDX (0..255); HALF-WAVE!=0 rectifies negative half"
  (declare (type u32 phase-idx) (type u8 half-wave))
  (let* ((p (logand phase-idx #xFF))
         (neg (>= p 128))
         (q (logand p 127))
         (idx (if (< q 64) q (- 127 q)))
         (v (aref *fm-qsin* idx)))
    (declare (type u32 p q idx) (type s32 v))
    (if neg
        (if (/= half-wave 0) 0 (- v))
        v)))

(defun fm-atten (val atten10 cutoff)
  "apply 10-bit exponential attenuation ATTEN10 (0=0 dB, >=CUTOFF=mute) to signed VAL"
  (declare (type s32 val) (type u32 atten10 cutoff))
  (if (>= atten10 cutoff)
      0
      (let* ((sh (ash atten10 -6))
             (frac (logand atten10 63))
             (gain (aref *fm-exp64* frac))
             (neg (< val 0))
             (av (if neg (- val) val))
             (scaled (ash (* av gain) (- (+ 12 sh)))))
        (declare (type u32 sh frac gain av scaled))
        (if neg (- (the s32 scaled)) (the s32 scaled)))))

(defun fm-sin-eval (phase-8 atten cutoff)
  "evaluate sine at 8-bit PHASE-8 scaled by 10-bit ATTEN (0..1023, muted at >=CUTOFF)"
  (declare (type u8 phase-8) (type u16 atten cutoff))
  (if (>= atten cutoff)
      0
      (let* ((quad (ash phase-8 -6))
             (idx (logand phase-8 #x3F))
             (qidx (if (logbitp 0 quad) (- 63 idx) idx))
             (s (aref *fm-qsin* qidx))
             (e (aref *fm-exp64* (logand atten #x3F)))
             (sh (ash atten -6))
             (mag (ash (ash (* (the u32 s) e) -12) (- sh))))
        (declare (type u8 quad idx qidx sh) (type u16 s e) (type s32 mag))
        (if (logbitp 1 quad) (- mag) mag))))

(defun fm-feedback (fb fb0 fb1 shift-base)
  "compute self-feedback modulation from 3-bit FB and last two samples FB0/FB1"
  (declare (type u8 fb shift-base) (type s16 fb0 fb1))
  (if (= fb 0)
      0
      (ash (+ (the s32 fb0) (the s32 fb1)) (- (the s32 fb) (the s32 shift-base)))))

(defun fm-mul-inc (base mul)
  "apply 4-bit Yamaha FM frequency multiplier MUL (0 -> 0.5x, 1..15 -> MUL*x) to BASE"
  (declare (type u32 base) (type u8 mul))
  (if (= mul 0) (ash base -1) (* base mul)))

(defun fm-clamp16 (v)
  "saturate signed 32-bit sample V to signed 16-bit range [-32768, 32767]"
  (declare (type s32 v))
  (cond ((> v 32767) 32767)
        ((< v -32768) -32768)
        (t v)))

;;; ---- Shared 4-op key-on/off, OPM/OPN ADSR envelope & phase stepping -------------------------

(defmacro fm-key-slots (phase-arr eg-state-arr ch val bit-base)
  "apply 4-slot Key On/Off bits at BIT-BASE..BIT-BASE+3 of VAL to channel CH"
  (let ((c (gensym "CH")) (v (gensym "VAL")) (slot (gensym "SLOT")) (op (gensym "OP")))
    `(let ((,c ,ch) (,v ,val))
       (declare (type u8 ,c ,v))
       (dotimes (,slot 4)
         (let ((,op (+ (* ,c 4) ,slot)))
           (declare (type u8 ,op))
           (if (logbitp (+ ,slot ,bit-base) ,v)
               (when (or (= (aref ,eg-state-arr ,op) 0) (= (aref ,eg-state-arr ,op) 4))
                 (setf (aref ,phase-arr ,op) 0
                       (aref ,eg-state-arr ,op) 1))
               (when (and (/= (aref ,eg-state-arr ,op) 0) (/= (aref ,eg-state-arr ,op) 4))
                 (setf (aref ,eg-state-arr ,op) 4)))))
       nil)))

(defun fm-step-op-eg-val (eg st ar d1r d2r d1l-raw rr)
  "advance one OPM/OPN operator ADSR envelope -> packed (logior (ash next-st 16) next-eg)"
  (declare (type u16 eg) (type u8 st ar d1r d2r d1l-raw rr))
  (let ((d1l (if (= d1l-raw 15) 992 (* d1l-raw 32)))
        (neg eg)
        (nst st))
    (declare (type u16 d1l neg) (type u8 nst))
    (case st
      (0 nil)
      (1 ;; Attack (exponential toward 0)
       (if (>= ar 31)
           (setq neg 0 nst 2)
           (when (> ar 0)
             (let* ((rsh (- 5 (min 5 (ash ar -2))))
                    (step (max 1 (ash (+ eg 16) (- rsh)))))
               (declare (type u8 rsh) (type u16 step))
               (setq neg (if (> eg step) (- eg step) 0))
               (when (= neg 0) (setq nst 2))))))
      (2 ;; Decay 1 (linear toward D1L)
       (let ((inc (if (= d1r 0) 0 (max 1 (ash 1 (min 5 (ash d1r -2)))))))
         (declare (type u16 inc))
         (setq neg (min 1023 (+ eg inc)))
         (when (>= neg d1l) (setq nst 3))))
      (3 ;; Decay 2 / Sustain (linear toward 1023)
       (when (> d2r 0)
         (let ((inc (max 1 (ash 1 (min 5 (ash d2r -2))))))
           (declare (type u16 inc))
           (setq neg (min 1023 (+ eg inc)))
           (when (>= neg 1023) (setq nst 0)))))
      (t ;; Release (linear toward 1023)
       (let ((inc (max 1 (ash 1 (min 5 (ash (+ (* rr 2) 1) -2))))))
         (declare (type u16 inc))
         (setq neg (min 1023 (+ eg inc)))
         (when (>= neg 1023) (setq nst 0)))))
    (logior (ash (the u32 nst) 16) neg)))

(defmacro fm-step-op-eg (eg-arr eg-state-arr op ar d1r d2r d1l-raw rr)
  "advance operator OP in EG-ARR / EG-STATE-ARR using OPM/OPN 4-state ADSR"
  (let ((i (gensym "OP")) (st (gensym "ST")) (r (gensym "RES")))
    `(let* ((,i ,op)
            (,st (aref ,eg-state-arr ,i)))
       (declare (type u8 ,i ,st))
       (when (/= ,st 0)
         (let ((,r (fm-step-op-eg-val (aref ,eg-arr ,i) ,st ,ar ,d1r ,d2r ,d1l-raw ,rr)))
           (declare (type u32 ,r))
           (setf (aref ,eg-arr ,i) (logand ,r #xFFFF)
                 (aref ,eg-state-arr ,i) (ash ,r -16))))
       nil)))

(defmacro fm-step-phases (phase-arr pinc-arr count)
  "advance COUNT 20-bit operator phase accumulators by their increments"
  (let ((op (gensym "OP")))
    `(progn
       (dotimes (,op ,count)
         (setf (aref ,phase-arr ,op) (logand (+ (aref ,phase-arr ,op) (aref ,pinc-arr ,op)) #xFFFFF)))
       nil)))

(defmacro fm-eval-4op-alg (alg o0 eval-fn ch)
  "evaluate OPM/OPN 4-operator algorithm ALG (0..7) given slot-0 output O0 and (EVAL-FN CH SLOT MOD)"
  (let ((o1 (gensym "O1")) (o2 (gensym "O2")) (o3 (gensym "O3")))
    `(let ((,o1 0) (,o2 0) (,o3 0))
       (declare (type s32 ,o1 ,o2 ,o3))
       (case ,alg
         (0 (setq ,o1 (,eval-fn ,ch 1 ,o0) ,o2 (,eval-fn ,ch 2 ,o1) ,o3 (,eval-fn ,ch 3 ,o2)) ,o3)
         (1 (setq ,o1 (,eval-fn ,ch 1 0)   ,o2 (,eval-fn ,ch 2 (+ ,o0 ,o1)) ,o3 (,eval-fn ,ch 3 ,o2)) ,o3)
         (2 (setq ,o1 (,eval-fn ,ch 1 0)   ,o2 (,eval-fn ,ch 2 ,o1) ,o3 (,eval-fn ,ch 3 (+ ,o0 ,o2))) ,o3)
         (3 (setq ,o1 (,eval-fn ,ch 1 ,o0) ,o2 (,eval-fn ,ch 2 0)   ,o3 (,eval-fn ,ch 3 (+ ,o1 ,o2))) ,o3)
         (4 (setq ,o1 (,eval-fn ,ch 1 ,o0) ,o2 (,eval-fn ,ch 2 0)   ,o3 (,eval-fn ,ch 3 ,o2)) (+ ,o1 ,o3))
         (5 (setq ,o1 (,eval-fn ,ch 1 ,o0) ,o2 (,eval-fn ,ch 2 ,o0) ,o3 (,eval-fn ,ch 3 ,o0)) (+ ,o1 ,o2 ,o3))
         (6 (setq ,o1 (,eval-fn ,ch 1 ,o0) ,o2 (,eval-fn ,ch 2 0)   ,o3 (,eval-fn ,ch 3 0)) (+ ,o1 ,o2 ,o3))
         (t (setq ,o1 (,eval-fn ,ch 1 0)   ,o2 (,eval-fn ,ch 2 0)   ,o3 (,eval-fn ,ch 3 0)) (+ ,o0 ,o1 ,o2 ,o3))))))

;;; ---- Shared OPM/OPN Timer A (10-bit) & Timer B (8-bit, /16 prescaler) -----------------------

(defstruct (fm-timers (:conc-name fm-timers-))
  (ta-latch 0 :type u16)
  (ta-cnt 0 :type u16)
  (tb-latch 0 :type u16)
  (tb-cnt 0 :type u16)
  (ta-run 0 :type u8)
  (tb-run 0 :type u8)
  (tb-sub 0 :type u8)
  (tctrl 0 :type u8)
  (status 0 :type u8))

(defun fm-timers-reset (tm)
  "reset Timer A/B latches, counters, control and status flags"
  (declare (type fm-timers tm))
  (setf (fm-timers-ta-latch tm) 0 (fm-timers-ta-cnt tm) 0
        (fm-timers-tb-latch tm) 0 (fm-timers-tb-cnt tm) 0
        (fm-timers-ta-run tm) 0 (fm-timers-tb-run tm) 0 (fm-timers-tb-sub tm) 0
        (fm-timers-tctrl tm) 0 (fm-timers-status tm) 0)
  nil)

(defun fm-timers-write-ta-hi (tm v)
  "write Timer A high 8 bits (bits 9..2)"
  (declare (type fm-timers tm) (type u8 v))
  (setf (fm-timers-ta-latch tm) (logior (ash v 2) (logand (fm-timers-ta-latch tm) 3)))
  nil)

(defun fm-timers-write-ta-lo (tm v)
  "write Timer A low 2 bits (bits 1..0)"
  (declare (type fm-timers tm) (type u8 v))
  (setf (fm-timers-ta-latch tm) (logior (logand (fm-timers-ta-latch tm) #x3FC) (logand v 3)))
  nil)

(defun fm-timers-write-tb (tm v)
  "write Timer B 8-bit load value"
  (declare (type fm-timers tm) (type u8 v))
  (setf (fm-timers-tb-latch tm) v)
  nil)

(defun fm-timers-write-ctrl (tm v)
  "write Timer control register (0=LoadA, 1=LoadB, 2=EnA, 3=EnB, 4=RstA, 5=RstB) -> updated status"
  (declare (type fm-timers tm) (type u8 v))
  (when (logbitp 4 v) (setf (fm-timers-status tm) (logand (fm-timers-status tm) #xFE)))
  (when (logbitp 5 v) (setf (fm-timers-status tm) (logand (fm-timers-status tm) #xFD)))
  (let ((new-a (if (logbitp 0 v) 1 0))
        (new-b (if (logbitp 1 v) 1 0)))
    (declare (type u8 new-a new-b))
    (when (and (= new-a 1) (= (fm-timers-ta-run tm) 0))
      (setf (fm-timers-ta-cnt tm) (fm-timers-ta-latch tm)))
    (when (and (= new-b 1) (= (fm-timers-tb-run tm) 0))
      (setf (fm-timers-tb-cnt tm) (fm-timers-tb-latch tm)
            (fm-timers-tb-sub tm) 0))
    (setf (fm-timers-ta-run tm) new-a
          (fm-timers-tb-run tm) new-b
          (fm-timers-tctrl tm) v))
  (fm-timers-status tm))

(defun fm-timers-step (tm)
  "advance Timer A (1x) and Timer B (1/16x) by one FM sample -> updated status"
  (declare (type fm-timers tm))
  (when (= (fm-timers-ta-run tm) 1)
    (let ((c (+ (fm-timers-ta-cnt tm) 1)))
      (declare (type u16 c))
      (if (>= c 1024)
          (progn
            (setf (fm-timers-ta-cnt tm) (fm-timers-ta-latch tm))
            (when (logbitp 2 (fm-timers-tctrl tm))
              (setf (fm-timers-status tm) (logior (fm-timers-status tm) #x01))))
          (setf (fm-timers-ta-cnt tm) c))))
  (when (= (fm-timers-tb-run tm) 1)
    (setf (fm-timers-tb-sub tm) (+ (fm-timers-tb-sub tm) 1))
    (when (>= (fm-timers-tb-sub tm) 16)
      (setf (fm-timers-tb-sub tm) 0)
      (let ((c (+ (fm-timers-tb-cnt tm) 1)))
        (declare (type u16 c))
        (if (>= c 256)
            (progn
              (setf (fm-timers-tb-cnt tm) (fm-timers-tb-latch tm))
              (when (logbitp 3 (fm-timers-tctrl tm))
                (setf (fm-timers-status tm) (logior (fm-timers-status tm) #x02))))
            (setf (fm-timers-tb-cnt tm) c)))))
  (fm-timers-status tm))

(defun fm-timers-irq-p (tm)
  "1 when an enabled Timer A or Timer B overflow flag is pending"
  (declare (type fm-timers tm))
  (if (or (and (logbitp 0 (fm-timers-status tm)) (logbitp 2 (fm-timers-tctrl tm)))
          (and (logbitp 1 (fm-timers-status tm)) (logbitp 3 (fm-timers-tctrl tm))))
      1
      0))
