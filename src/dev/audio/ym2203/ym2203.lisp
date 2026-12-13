;;;; ym2203.lisp - Yamaha YM2203 (OPN) 3-ch 4-op FM + integrated 3-ch SSG + Timer A/B.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Shared OPN sound chip used by PC-88/PC-98, Capcom pre-CPS, Taito, Technos,
;;;; Konami, and Sega arcade boards:
;;;;   00h..0Fh  Integrated 3-channel AY-3-8910-compatible SSG (tone/noise/env/ports A&B)
;;;;   24h/25h   Timer A 10-bit load (24h = bits 9..2, 25h = bits 1..0)
;;;;   26h       Timer B 8-bit load (ticks every 16 FM samples)
;;;;   27h       Ch3 mode (7..6) + Timer control (5=RstB, 4=RstA, 3=EnB, 2=EnA, 1=LoadB, 0=LoadA)
;;;;   28h       Key On/Off (bits 1..0 = ch 0..2, bits 7..4 = slots 1..4)
;;;;   2Dh..2Fh  Clock prescaler selection
;;;;   30h..9Eh  12 FM operators (3 channels x 4 slots): DT1/MUL, TL, KS/AR, D1R, D2R, D1L/RR, SSG-EG
;;;;   A0h..A6h  11-bit F-Number + 3-bit Block per channel (A4h..A6h latch high byte, A0h..A2h commit)
;;;;   B0h..B2h  Feedback (5..3) + Algorithm/Connection (2..0)

(in-package :dev.audio.ym2203)

(declaim (type (simple-array u8 (256)) *opn-regs*)
         (type (simple-array u8 (16)) *opn-ssg-mask*)
         (type (simple-array u16 (3)) *opn-ssg-cnt* *opn-fnum*)
         (type (simple-array u8 (3)) *opn-ssg-out* *opn-block* *opn-fhigh-latch*)
         (type (simple-array s16 (16)) *opn-ssg-vol*)
         (type (simple-array u32 (12)) *opn-phase* *opn-pinc*)
         (type (simple-array u16 (12)) *opn-eg*)
         (type (simple-array u8 (12)) *opn-eg-state*)
         (type (simple-array s16 (3)) *opn-fb0* *opn-fb1*)
         (type (simple-array u16 (64)) *opn-qsin* *opn-exp64*)
         (type (simple-array u8 (4)) *opn-slot-from-reg*)
         (type u8 *opn-addr* *opn-status* *opn-tctrl* *opn-ta-run* *opn-tb-run*
               *opn-tb-sub* *opn-eg-div* *opn-ssg-ncnt* *opn-ssg-nout*
               *opn-ssg-estep* *opn-ssg-eatk* *opn-ssg-ehold* *opn-ssg-ealt*
               *opn-ssg-econt* *opn-ssg-eholding* *opn-port-a-in* *opn-port-b-in*)
         (type u16 *opn-ta-latch* *opn-ta-cnt* *opn-tb-latch* *opn-tb-cnt* *opn-ssg-ecnt*)
         (type u32 *opn-ssg-lfsr*)
         (type s32 *opn-out*)
         (type u64 *opn-writes*))

;; 64-entry quarter-sine & exponential attenuation tables (matching dev/audio/ym2151)
(defparameter *opn-qsin*
  (make-array 64 :element-type 'u16
              :initial-contents
              '(  50  151  251  352  452  552  651  751  849  948 1045 1142 1239 1334 1429 1523
                1616 1708 1799 1889 1978 2065 2152 2237 2320 2403 2483 2563 2641 2717 2791 2864
                2935 3005 3072 3138 3202 3264 3324 3382 3437 3491 3543 3592 3640 3685 3728 3769
                3808 3844 3878 3910 3939 3966 3991 4013 4033 4050 4065 4077 4086 4092 4096 4096)))

(defparameter *opn-exp64*
  (make-array 64 :element-type 'u16
              :initial-contents
              '(4096 4052 4008 3965 3922 3880 3838 3797 3756 3716 3676 3636 3597 3558 3520 3482
                3444 3407 3371 3334 3298 3263 3228 3193 3158 3124 3091 3057 3025 2992 2960 2928
                2896 2865 2834 2804 2773 2743 2714 2685 2656 2627 2599 2571 2543 2516 2489 2462
                2435 2409 2383 2358 2332 2307 2282 2258 2233 2209 2185 2162 2139 2116 2093 2070)))

(defparameter *opn-ssg-mask*
  (make-array 16 :element-type 'u8
              :initial-contents '(#xFF #x0F #xFF #x0F #xFF #x0F #x1F #xFF
                                  #x1F #x1F #x1F #xFF #xFF #x0F #xFF #xFF)))

(defparameter *opn-ssg-vol*
  (make-array 16 :element-type 's16
              :initial-contents '(0 24 35 50 74 107 154 226
                                  318 467 661 936 1327 1878 2280 2730)))

;; OPN register slot offsets (+0=S1, +4=S3, +8=S2, +12=S4) -> internal slot (0=S1, 1=S2, 2=S3, 3=S4)
(defparameter *opn-slot-from-reg*
  (make-array 4 :element-type 'u8 :initial-contents '(0 2 1 3)))

(defparameter *opn-regs* (make-array 256 :element-type 'u8 :initial-element 0))
(defparameter *opn-ssg-cnt* (make-array 3 :element-type 'u16 :initial-element 0))
(defparameter *opn-ssg-out* (make-array 3 :element-type 'u8 :initial-element 0))
(defparameter *opn-fnum* (make-array 3 :element-type 'u16 :initial-element 0))
(defparameter *opn-block* (make-array 3 :element-type 'u8 :initial-element 0))
(defparameter *opn-fhigh-latch* (make-array 3 :element-type 'u8 :initial-element 0))
(defparameter *opn-phase* (make-array 12 :element-type 'u32 :initial-element 0))
(defparameter *opn-pinc* (make-array 12 :element-type 'u32 :initial-element 0))
(defparameter *opn-eg* (make-array 12 :element-type 'u16 :initial-element 1023))
(defparameter *opn-eg-state* (make-array 12 :element-type 'u8 :initial-element 0))
(defparameter *opn-fb0* (make-array 3 :element-type 's16 :initial-element 0))
(defparameter *opn-fb1* (make-array 3 :element-type 's16 :initial-element 0))

(defparameter *opn-addr* 0)
(defparameter *opn-status* 0)
(defparameter *opn-tctrl* 0)
(defparameter *opn-ta-latch* 0)
(defparameter *opn-ta-cnt* 0)
(defparameter *opn-tb-latch* 0)
(defparameter *opn-tb-cnt* 0)
(defparameter *opn-ta-run* 0)
(defparameter *opn-tb-run* 0)
(defparameter *opn-tb-sub* 0)
(defparameter *opn-eg-div* 0)
(defparameter *opn-ssg-ncnt* 0)
(defparameter *opn-ssg-nout* 1)
(defparameter *opn-ssg-lfsr* 1)
(defparameter *opn-ssg-ecnt* 0)
(defparameter *opn-ssg-estep* 0)
(defparameter *opn-ssg-eatk* 0)
(defparameter *opn-ssg-ehold* 0)
(defparameter *opn-ssg-ealt* 0)
(defparameter *opn-ssg-econt* 0)
(defparameter *opn-ssg-eholding* 0)
(defparameter *opn-port-a-in* #xFF)
(defparameter *opn-port-b-in* #xFF)
(defparameter *opn-out* 0)
(defparameter *opn-writes* 0)

(defun ym2203-reset ()
  "reset YM2203 FM operators, integrated SSG, timers and output"
  (dotimes (i 256) (setf (aref *opn-regs* i) 0))
  (dotimes (ch 3)
    (setf (aref *opn-ssg-cnt* ch) 0 (aref *opn-ssg-out* ch) 0
          (aref *opn-fnum* ch) 0 (aref *opn-block* ch) 0 (aref *opn-fhigh-latch* ch) 0
          (aref *opn-fb0* ch) 0 (aref *opn-fb1* ch) 0))
  (dotimes (op 12)
    (setf (aref *opn-phase* op) 0 (aref *opn-pinc* op) 0
          (aref *opn-eg* op) 1023 (aref *opn-eg-state* op) 0))
  (setq *opn-addr* 0 *opn-status* 0 *opn-tctrl* 0
        *opn-ta-latch* 0 *opn-ta-cnt* 0 *opn-tb-latch* 0 *opn-tb-cnt* 0
        *opn-ta-run* 0 *opn-tb-run* 0 *opn-tb-sub* 0 *opn-eg-div* 0
        *opn-ssg-ncnt* 0 *opn-ssg-nout* 1 *opn-ssg-lfsr* 1
        *opn-ssg-ecnt* 0 *opn-ssg-estep* 0 *opn-ssg-eatk* 0 *opn-ssg-ehold* 0
        *opn-ssg-ealt* 0 *opn-ssg-econt* 0 *opn-ssg-eholding* 0
        *opn-port-a-in* #xFF *opn-port-b-in* #xFF *opn-out* 0 *opn-writes* 0)
  nil)

(defun opn-reg-slot (slot)
  (declare (type u8 slot))
  (aref *opn-slot-from-reg* (logand slot 3)))

(defun opn-update-ch-freq (ch)
  "recompute 20-bit phase increments for all 4 operators of FM channel CH (0..2)"
  (declare (type u8 ch))
  (let* ((fnum (aref *opn-fnum* ch))
         (blk (aref *opn-block* ch))
         ;; Base 17-bit increment = (fnum << blk) >> 1; scale by MUL (0 -> 0.5x)
         (base (ash (ash (the u32 fnum) blk) -1)))
    (declare (type u16 fnum) (type u8 blk) (type u32 base))
    (dotimes (slot 4)
      (let* ((op (+ (* ch 4) slot))
             (rgrp (opn-reg-slot slot))
             (mul (logand (aref *opn-regs* (+ #x30 (* rgrp 4) ch)) #x0F))
             (inc (if (= mul 0) (ash base -1) (* base mul))))
        (declare (type u8 op rgrp mul) (type u32 inc))
        (setf (aref *opn-pinc* op) (logand inc #xFFFFF)))))
  nil)

(defun opn-ssg-start-env (shape)
  (declare (type u8 shape))
  (setq *opn-ssg-ecnt* 0
        *opn-ssg-eholding* 0
        *opn-ssg-econt* (if (logbitp 3 shape) 1 0)
        *opn-ssg-eatk*  (if (logbitp 2 shape) 1 0)
        *opn-ssg-ealt*  (if (logbitp 1 shape) 1 0)
        *opn-ssg-ehold* (if (logbitp 0 shape) 1 0)
        *opn-ssg-estep* (if (= *opn-ssg-eatk* 1) 0 15))
  nil)

(defun ym2203-write-addr (v)
  (declare (type u8 v))
  (setq *opn-addr* v)
  nil)

(defun ym2203-write-data (v)
  (declare (type u8 v))
  (let ((r *opn-addr*))
    (declare (type u8 r))
    (setq *opn-writes* (+ *opn-writes* 1))
    (if (< r #x10)
        (let ((mv (logand v (aref *opn-ssg-mask* r))))
          (declare (type u8 mv))
          (setf (aref *opn-regs* r) mv)
          (when (= r 13) (opn-ssg-start-env mv)))
        (progn
          (setf (aref *opn-regs* r) v)
          (cond
            ((= r #x24)
             (setq *opn-ta-latch* (logior (ash v 2) (logand *opn-ta-latch* 3))))
            ((= r #x25)
             (setq *opn-ta-latch* (logior (logand *opn-ta-latch* #x3FC) (logand v 3))))
            ((= r #x26)
             (setq *opn-tb-latch* v))
            ((= r #x27)
             (when (logbitp 4 v) (setq *opn-status* (logand *opn-status* #xFE)))
             (when (logbitp 5 v) (setq *opn-status* (logand *opn-status* #xFD)))
             (let ((new-a (if (logbitp 0 v) 1 0))
                   (new-b (if (logbitp 1 v) 1 0)))
               (declare (type u8 new-a new-b))
               (when (and (= new-a 1) (= *opn-ta-run* 0)) (setq *opn-ta-cnt* *opn-ta-latch*))
               (when (and (= new-b 1) (= *opn-tb-run* 0)) (setq *opn-tb-cnt* *opn-tb-latch* *opn-tb-sub* 0))
               (setq *opn-ta-run* new-a *opn-tb-run* new-b *opn-tctrl* v)))
            ((= r #x28)
             ;; Key On/Off: bits 1..0 = channel (0..2), bits 7..4 = slots 0..3
             (let ((ch (logand v 3)))
               (declare (type u8 ch))
               (when (< ch 3)
                 (dotimes (slot 4)
                   (let ((op (+ (* ch 4) slot)))
                     (declare (type u8 op))
                     (if (logbitp (+ slot 4) v)
                         (when (or (= (aref *opn-eg-state* op) 0) (= (aref *opn-eg-state* op) 4))
                           (setf (aref *opn-phase* op) 0 (aref *opn-eg-state* op) 1))
                         (when (and (/= (aref *opn-eg-state* op) 0) (/= (aref *opn-eg-state* op) 4))
                           (setf (aref *opn-eg-state* op) 4))))))))
            ((and (>= r #x30) (<= r #x3F))
             (let ((ch (logand r 3)))
               (declare (type u8 ch))
               (when (< ch 3) (opn-update-ch-freq ch))))
            ((and (>= r #xA4) (<= r #xA6))
             (setf (aref *opn-fhigh-latch* (- r #xA4)) v))
            ((and (>= r #xA0) (<= r #xA2))
             (let* ((ch (- r #xA0))
                    (hi (aref *opn-fhigh-latch* ch)))
               (declare (type u8 ch hi))
               (setf (aref *opn-fnum* ch) (logior v (ash (logand hi 7) 8))
                     (aref *opn-block* ch) (logand (ash hi -3) 7))
               (opn-update-ch-freq ch)))))))
  nil)

(defun ym2203-read-status ()
  "read YM2203 status register (bit 0 = Timer A flag, bit 1 = Timer B flag)"
  (logand *opn-status* #x03))

(defun ym2203-read-data ()
  "read YM2203 data port (returns SSG register when addr < 10h)"
  (let ((r *opn-addr*))
    (declare (type u8 r))
    (if (< r #x10)
        (let ((r7 (aref *opn-regs* 7)))
          (declare (type u8 r7))
          (cond
            ((= r 14) (if (logbitp 6 r7) (aref *opn-regs* 14) *opn-port-a-in*))
            ((= r 15) (if (logbitp 7 r7) (aref *opn-regs* 15) *opn-port-b-in*))
            (t (aref *opn-regs* r))))
        0)))

(defun ym2203-irq-p ()
  "1 when an enabled YM2203 Timer A or Timer B overflow flag is pending"
  (if (or (and (logbitp 0 *opn-status*) (logbitp 2 *opn-tctrl*))
          (and (logbitp 1 *opn-status*) (logbitp 3 *opn-tctrl*)))
      1
      0))

(defun ym2203-set-port-a (v) (declare (type u8 v)) (setq *opn-port-a-in* v) nil)
(defun ym2203-set-port-b (v) (declare (type u8 v)) (setq *opn-port-b-in* v) nil)

(defun opn-step-timers ()
  (when (= *opn-ta-run* 1)
    (let ((c (+ *opn-ta-cnt* 1)))
      (declare (type u16 c))
      (if (>= c 1024)
          (progn
            (setq *opn-ta-cnt* *opn-ta-latch*)
            (when (logbitp 2 *opn-tctrl*)
              (setq *opn-status* (logior *opn-status* #x01))))
          (setq *opn-ta-cnt* c))))
  (when (= *opn-tb-run* 1)
    (setq *opn-tb-sub* (+ *opn-tb-sub* 1))
    (when (>= *opn-tb-sub* 16)
      (setq *opn-tb-sub* 0)
      (let ((c (+ *opn-tb-cnt* 1)))
        (declare (type u16 c))
        (if (>= c 256)
            (progn
              (setq *opn-tb-cnt* *opn-tb-latch*)
              (when (logbitp 3 *opn-tctrl*)
                (setq *opn-status* (logior *opn-status* #x02))))
            (setq *opn-tb-cnt* c)))))
  nil)

(defun opn-step-ssg ()
  "advance integrated 3-channel SSG and return mixed signed mono sample"
  (dotimes (ch 3)
    (let* ((rlo (* ch 2))
           (per (logior (aref *opn-regs* rlo) (ash (logand (aref *opn-regs* (+ rlo 1)) #x0F) 8)))
           (lim (if (= per 0) 1 per))
           (c (+ (aref *opn-ssg-cnt* ch) 1)))
      (declare (type u8 rlo) (type u16 per lim c))
      (if (>= c lim)
          (setf (aref *opn-ssg-cnt* ch) 0
                (aref *opn-ssg-out* ch) (logxor (aref *opn-ssg-out* ch) 1))
          (setf (aref *opn-ssg-cnt* ch) c))))
  (let* ((nper (logand (aref *opn-regs* 6) #x1F))
         (nlim (if (= nper 0) 2 (* nper 2)))
         (nc (+ *opn-ssg-ncnt* 1)))
    (declare (type u8 nper nlim nc))
    (if (>= nc nlim)
        (let* ((lfsr *opn-ssg-lfsr*)
               (fb (logand (logxor lfsr (ash lfsr -3)) 1))
               (next (logior (ash lfsr -1) (ash fb 16))))
          (declare (type u32 lfsr fb next))
          (setq *opn-ssg-ncnt* 0
                *opn-ssg-lfsr* (if (= next 0) 1 next)
                *opn-ssg-nout* (logand *opn-ssg-lfsr* 1)))
        (setq *opn-ssg-ncnt* nc)))
  (when (= *opn-ssg-eholding* 0)
    (let* ((eper (logior (aref *opn-regs* 11) (ash (aref *opn-regs* 12) 8)))
           (elim (if (= eper 0) 1 eper))
           (ec (+ *opn-ssg-ecnt* 1)))
      (declare (type u16 eper elim ec))
      (if (>= ec elim)
          (progn
            (setq *opn-ssg-ecnt* 0)
            (if (= *opn-ssg-eatk* 1)
                (if (< *opn-ssg-estep* 15)
                    (setq *opn-ssg-estep* (+ *opn-ssg-estep* 1))
                    (if (= *opn-ssg-econt* 0)
                        (setq *opn-ssg-estep* 0 *opn-ssg-eholding* 1)
                        (if (= *opn-ssg-ehold* 1)
                            (progn (when (= *opn-ssg-ealt* 1) (setq *opn-ssg-estep* 0))
                                   (setq *opn-ssg-eholding* 1))
                            (if (= *opn-ssg-ealt* 1)
                                (setq *opn-ssg-eatk* 0 *opn-ssg-estep* 15)
                                (setq *opn-ssg-estep* 0)))))
                (if (> *opn-ssg-estep* 0)
                    (setq *opn-ssg-estep* (- *opn-ssg-estep* 1))
                    (if (= *opn-ssg-econt* 0)
                        (setq *opn-ssg-estep* 0 *opn-ssg-eholding* 1)
                        (if (= *opn-ssg-ehold* 1)
                            (progn (when (= *opn-ssg-ealt* 1) (setq *opn-ssg-estep* 15))
                                   (setq *opn-ssg-eholding* 1))
                            (if (= *opn-ssg-ealt* 1)
                                (setq *opn-ssg-eatk* 1 *opn-ssg-estep* 0)
                                (setq *opn-ssg-estep* 15)))))))
          (setq *opn-ssg-ecnt* ec))))
  (let ((r7 (aref *opn-regs* 7)) (sum 0))
    (declare (type u8 r7) (type s32 sum))
    (dotimes (ch 3)
      (let* ((tone-on (or (logbitp ch r7) (= (aref *opn-ssg-out* ch) 1)))
             (noise-on (or (logbitp (+ ch 3) r7) (= *opn-ssg-nout* 1)))
             (volreg (aref *opn-regs* (+ 8 ch)))
             (lvl (if (logbitp 4 volreg) *opn-ssg-estep* (logand volreg #x0F)))
             (amp (aref *opn-ssg-vol* lvl)))
        (declare (type u8 volreg lvl) (type s16 amp))
        (setq sum (+ sum (if (and tone-on noise-on) amp (- amp))))))
    sum))

(defun opn-sin-eval (phase-8 atten)
  (declare (type u8 phase-8) (type u16 atten))
  (if (>= atten 1000)
      0
      (let* ((quad (ash phase-8 -6))
             (idx (logand phase-8 #x3F))
             (qidx (if (logbitp 0 quad) (- 63 idx) idx))
             (s (aref *opn-qsin* qidx))
             (e (aref *opn-exp64* (logand atten #x3F)))
             (sh (ash atten -6))
             (mag (ash (ash (* s e) -12) (- sh))))
        (declare (type u8 quad idx qidx sh) (type u16 s e) (type s32 mag))
        (if (logbitp 1 quad) (- mag) mag))))

(defun opn-step-eg ()
  (dotimes (ch 3)
    (dotimes (slot 4)
      (let* ((op (+ (* ch 4) slot))
             (st (aref *opn-eg-state* op)))
        (declare (type u8 op st))
        (when (/= st 0)
          (let* ((rgrp (opn-reg-slot slot))
                 (ar (logand (aref *opn-regs* (+ #x50 (* rgrp 4) ch)) #x1F))
                 (d1r (logand (aref *opn-regs* (+ #x60 (* rgrp 4) ch)) #x1F))
                 (d2r (logand (aref *opn-regs* (+ #x70 (* rgrp 4) ch)) #x1F))
                 (r80 (aref *opn-regs* (+ #x80 (* rgrp 4) ch)))
                 (d1l-raw (logand (ash r80 -4) #x0F))
                 (d1l (if (= d1l-raw 15) 992 (* d1l-raw 32)))
                 (rr (logand r80 #x0F))
                 (eg (aref *opn-eg* op)))
            (declare (type u8 rgrp ar d1r d2r r80 d1l-raw rr) (type u16 d1l eg))
            (case st
              (1
               (if (>= ar 31)
                   (setf (aref *opn-eg* op) 0 (aref *opn-eg-state* op) 2)
                   (when (> ar 0)
                     (let* ((rsh (- 5 (min 5 (ash ar -2))))
                            (step (max 1 (ash (+ eg 16) (- rsh))))
                            (neg (if (> eg step) (- eg step) 0)))
                       (declare (type u8 rsh) (type u16 step neg))
                       (setf (aref *opn-eg* op) neg)
                       (when (= neg 0) (setf (aref *opn-eg-state* op) 2))))))
              (2
               (let* ((inc (if (= d1r 0) 0 (max 1 (ash 1 (min 5 (ash d1r -2))))))
                      (neg (min 1023 (+ eg inc))))
                 (declare (type u16 inc neg))
                 (setf (aref *opn-eg* op) neg)
                 (when (>= neg d1l) (setf (aref *opn-eg-state* op) 3))))
              (3
               (when (> d2r 0)
                 (let* ((inc (max 1 (ash 1 (min 5 (ash d2r -2)))))
                        (neg (min 1023 (+ eg inc))))
                   (declare (type u16 inc neg))
                   (setf (aref *opn-eg* op) neg)
                   (when (>= neg 1023) (setf (aref *opn-eg-state* op) 0)))))
              (t
               (let* ((inc (max 1 (ash 1 (min 5 (ash (+ (* rr 2) 1) -2)))))
                      (neg (min 1023 (+ eg inc))))
                 (declare (type u16 inc neg))
                 (setf (aref *opn-eg* op) neg)
                 (when (>= neg 1023) (setf (aref *opn-eg-state* op) 0))))))))))
  nil)

(defun opn-eval-op (ch slot mod-in)
  (declare (type u8 ch slot) (type s32 mod-in))
  (let* ((op (+ (* ch 4) slot))
         (rgrp (opn-reg-slot slot))
         (tl (logand (aref *opn-regs* (+ #x40 (* rgrp 4) ch)) #x7F))
         (att (min 1023 (+ (aref *opn-eg* op) (ash tl 3))))
         (ph (logand (+ (ash (aref *opn-phase* op) -12) (ash mod-in -6)) #xFF)))
    (declare (type u8 op rgrp tl ph) (type u16 att))
    (opn-sin-eval ph att)))

(defun ym2203-step ()
  "advance YM2203 timers, 3 FM channels and integrated 3-ch SSG by one sample"
  (opn-step-timers)
  (setq *opn-eg-div* (+ *opn-eg-div* 1))
  (when (>= *opn-eg-div* 3)
    (setq *opn-eg-div* 0)
    (opn-step-eg))
  (let ((sum (ash (opn-step-ssg) -1)))
    (declare (type s32 sum))
    (dotimes (ch 3)
      (dotimes (slot 4)
        (let ((op (+ (* ch 4) slot)))
          (declare (type u8 op))
          (setf (aref *opn-phase* op) (logand (+ (aref *opn-phase* op) (aref *opn-pinc* op)) #xFFFFF))))
      (let* ((rb0 (aref *opn-regs* (+ #xB0 ch)))
             (alg (logand rb0 7))
             (fb (logand (ash rb0 -3) 7))
             (fb-rsh (- 8 fb))
             (fb-mod (if (= fb 0) 0 (ash (+ (aref *opn-fb0* ch) (aref *opn-fb1* ch)) (- fb-rsh))))
             (o0 (opn-eval-op ch 0 fb-mod))
             (o1 0) (o2 0) (o3 0) (out 0))
        (declare (type u8 rb0 alg fb fb-rsh) (type s32 fb-mod o0 o1 o2 o3 out))
        (setf (aref *opn-fb1* ch) (aref *opn-fb0* ch)
              (aref *opn-fb0* ch) o0)
        (case alg
          (0 (setq o1 (opn-eval-op ch 1 o0) o2 (opn-eval-op ch 2 o1) o3 (opn-eval-op ch 3 o2) out o3))
          (1 (setq o1 (opn-eval-op ch 1 0)  o2 (opn-eval-op ch 2 (+ o0 o1)) o3 (opn-eval-op ch 3 o2) out o3))
          (2 (setq o1 (opn-eval-op ch 1 0)  o2 (opn-eval-op ch 2 o1) o3 (opn-eval-op ch 3 (+ o0 o2)) out o3))
          (3 (setq o1 (opn-eval-op ch 1 o0) o2 (opn-eval-op ch 2 0)  o3 (opn-eval-op ch 3 (+ o1 o2)) out o3))
          (4 (setq o1 (opn-eval-op ch 1 o0) o2 (opn-eval-op ch 2 0)  o3 (opn-eval-op ch 3 o2) out (+ o1 o3)))
          (5 (setq o1 (opn-eval-op ch 1 o0) o2 (opn-eval-op ch 2 o0) o3 (opn-eval-op ch 3 o0) out (+ o1 o2 o3)))
          (6 (setq o1 (opn-eval-op ch 1 o0) o2 (opn-eval-op ch 2 0)  o3 (opn-eval-op ch 3 0)  out (+ o1 o2 o3)))
          (t (setq o1 (opn-eval-op ch 1 0)  o2 (opn-eval-op ch 2 0)  o3 (opn-eval-op ch 3 0)  out (+ o0 o1 o2 o3))))
        (setq sum (+ sum out))))
    (when (> sum 32767) (setq sum 32767))
    (when (< sum -32768) (setq sum -32768))
    (setq *opn-out* sum))
  nil)

(defun ym2203-sample ()
  "return current mixed signed 16-bit mono YM2203 (FM + SSG) sample"
  *opn-out*)
