;;;; ay8910.lisp - General Instrument AY-3-8910 / Yamaha YM2149 Programmable Sound Generator.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Registers (R0..R15):
;;;;   R0/R1, R2/R3, R4/R5: 12-bit tone periods for channels A, B, C
;;;;   R6:  5-bit noise period
;;;;   R7:  mixer control (bits 0..2 tone disable A..C, bits 3..5 noise disable A..C,
;;;;        bit 6 Port A output enable, bit 7 Port B output enable)
;;;;   R8..R10: channel A..C amplitude (bits 3..0 level, bit 4 envelope mode)
;;;;   R11/R12: 16-bit envelope period
;;;;   R13: 4-bit envelope shape (CONT, ATT, ALT, HOLD)
;;;;   R14/R15: 8-bit general-purpose I/O ports A and B (MSX joystick, CPC keyboard, etc.)

(in-package :dev.audio.ay8910)

(declaim (type (simple-array u8 (16)) *ay-regs* *ay-reg-mask*)
         (type (simple-array u16 (3)) *ay-cnt*)
         (type (simple-array u8 (3)) *ay-out*)
         (type (simple-array s16 (16)) *ay-vol-tab*)
         (type u8 *ay-addr* *ay-noise-cnt* *ay-noise-out* *ay-env-step*
               *ay-env-attack* *ay-env-hold* *ay-env-alt* *ay-env-cont*
               *ay-env-holding* *ay-port-a-in* *ay-port-b-in*)
         (type u16 *ay-env-cnt*)
         (type u32 *ay-noise-lfsr*)
         (type u64 *ay-writes*))

(defparameter *ay-regs* (make-array 16 :element-type 'u8 :initial-element 0))
(defparameter *ay-reg-mask*
  (make-array 16 :element-type 'u8
              :initial-contents '(#xFF #x0F #xFF #x0F #xFF #x0F #x1F #xFF
                                  #x1F #x1F #x1F #xFF #xFF #x0F #xFF #xFF)))
(defparameter *ay-cnt* (make-array 3 :element-type 'u16 :initial-element 0))
(defparameter *ay-out* (make-array 3 :element-type 'u8 :initial-element 0))
;; Logarithmic 4-bit AY-3-8910 DAC curve (max 2730 per channel, sum <= 8190)
(defparameter *ay-vol-tab*
  (make-array 16 :element-type 's16
              :initial-contents '(0 24 35 50 74 107 154 226
                                  318 467 661 936 1327 1878 2280 2730)))

(defparameter *ay-addr* 0)
(defparameter *ay-noise-cnt* 0)
(defparameter *ay-noise-out* 1)
(defparameter *ay-noise-lfsr* 1)
(defparameter *ay-env-cnt* 0)
(defparameter *ay-env-step* 0)
(defparameter *ay-env-attack* 0)
(defparameter *ay-env-hold* 0)
(defparameter *ay-env-alt* 0)
(defparameter *ay-env-cont* 0)
(defparameter *ay-env-holding* 0)
(defparameter *ay-port-a-in* #xFF)
(defparameter *ay-port-b-in* #xFF)
(defparameter *ay-writes* 0)

(defun ay-reset ()
  "reset all AY-3-8910 registers, generators, LFSR and envelope state"
  (dotimes (i 16) (setf (aref *ay-regs* i) 0))
  (dotimes (ch 3) (setf (aref *ay-cnt* ch) 0 (aref *ay-out* ch) 0))
  (setq *ay-addr* 0 *ay-noise-cnt* 0 *ay-noise-out* 1 *ay-noise-lfsr* 1
        *ay-env-cnt* 0 *ay-env-step* 0 *ay-env-attack* 0 *ay-env-hold* 0
        *ay-env-alt* 0 *ay-env-cont* 0 *ay-env-holding* 0
        *ay-port-a-in* #xFF *ay-port-b-in* #xFF *ay-writes* 0)
  nil)

(defun ay-write-addr (v)
  "latch AY-3-8910 register address (low 4 bits)"
  (declare (type u8 v))
  (setq *ay-addr* (logand v #x0F))
  nil)

(defun ay-start-envelope (shape)
  "restart envelope generator on write to R13"
  (declare (type u8 shape))
  (setq *ay-env-cnt* 0
        *ay-env-holding* 0
        *ay-env-cont* (if (logbitp 3 shape) 1 0)
        *ay-env-attack* (if (logbitp 2 shape) 1 0)
        *ay-env-alt* (if (logbitp 1 shape) 1 0)
        *ay-env-hold* (if (logbitp 0 shape) 1 0)
        *ay-env-step* (if (= *ay-env-attack* 1) 0 15))
  nil)

(defun ay-write-data (v)
  "write masked byte V into currently selected AY-3-8910 register"
  (declare (type u8 v))
  (let* ((r *ay-addr*)
         (mv (logand v (aref *ay-reg-mask* r))))
    (declare (type u8 r mv))
    (setf (aref *ay-regs* r) mv)
    (setq *ay-writes* (+ *ay-writes* 1))
    (when (= r 13)
      (ay-start-envelope mv)))
  nil)

(defun ay-read-data ()
  "read currently selected AY-3-8910 register (ports A/B return external pins when configured as input)"
  (let ((r *ay-addr*) (r7 (aref *ay-regs* 7)))
    (declare (type u8 r r7))
    (cond ((= r 14)
           (if (logbitp 6 r7) (aref *ay-regs* 14) *ay-port-a-in*))
          ((= r 15)
           (if (logbitp 7 r7) (aref *ay-regs* 15) *ay-port-b-in*))
          (t (aref *ay-regs* r)))))

(defun ay-set-port-a (v)
  "set external input pins on Port A"
  (declare (type u8 v))
  (setq *ay-port-a-in* v)
  nil)

(defun ay-set-port-b (v)
  "set external input pins on Port B"
  (declare (type u8 v))
  (setq *ay-port-b-in* v)
  nil)

(defun ay-port-a-out () (aref *ay-regs* 14))
(defun ay-port-b-out () (aref *ay-regs* 15))

(defun ay-step ()
  "advance AY-3-8910 tone, noise and envelope generators by one PSG clock (clock / 8)"
  ;; Three 12-bit tone counters
  (dotimes (ch 3)
    (let* ((rlo (* ch 2))
           (per (logior (aref *ay-regs* rlo) (ash (logand (aref *ay-regs* (+ rlo 1)) #x0F) 8)))
           (lim (if (= per 0) 1 per))
           (c (+ (aref *ay-cnt* ch) 1)))
      (declare (type u8 rlo) (type u16 per lim c))
      (if (>= c lim)
          (setf (aref *ay-cnt* ch) 0
                (aref *ay-out* ch) (logxor (aref *ay-out* ch) 1))
          (setf (aref *ay-cnt* ch) c))))
  ;; 5-bit noise counter + 17-bit LFSR (taps at bits 0 and 3)
  (let* ((nper (logand (aref *ay-regs* 6) #x1F))
         (nlim (if (= nper 0) 2 (* nper 2)))
         (nc (+ *ay-noise-cnt* 1)))
    (declare (type u8 nper nlim nc))
    (if (>= nc nlim)
        (let* ((lfsr *ay-noise-lfsr*)
               (fb (logand (logxor lfsr (ash lfsr -3)) 1))
               (next (logior (ash lfsr -1) (ash fb 16))))
          (declare (type u32 lfsr fb next))
          (setq *ay-noise-cnt* 0
                *ay-noise-lfsr* (if (= next 0) 1 next)
                *ay-noise-out* (logand *ay-noise-lfsr* 1)))
        (setq *ay-noise-cnt* nc)))
  ;; 16-bit envelope counter
  (when (= *ay-env-holding* 0)
    (let* ((eper (logior (aref *ay-regs* 11) (ash (aref *ay-regs* 12) 8)))
           (elim (if (= eper 0) 1 eper))
           (ec (+ *ay-env-cnt* 1)))
      (declare (type u16 eper elim ec))
      (if (>= ec elim)
          (progn
            (setq *ay-env-cnt* 0)
            (if (= *ay-env-attack* 1)
                (if (< *ay-env-step* 15)
                    (setq *ay-env-step* (+ *ay-env-step* 1))
                    (if (= *ay-env-cont* 0)
                        (setq *ay-env-step* 0 *ay-env-holding* 1)
                        (if (= *ay-env-hold* 1)
                            (progn (when (= *ay-env-alt* 1) (setq *ay-env-step* 0))
                                   (setq *ay-env-holding* 1))
                            (if (= *ay-env-alt* 1)
                                (setq *ay-env-attack* 0 *ay-env-step* 15)
                                (setq *ay-env-step* 0)))))
                (if (> *ay-env-step* 0)
                    (setq *ay-env-step* (- *ay-env-step* 1))
                    (if (= *ay-env-cont* 0)
                        (setq *ay-env-step* 0 *ay-env-holding* 1)
                        (if (= *ay-env-hold* 1)
                            (progn (when (= *ay-env-alt* 1) (setq *ay-env-step* 15))
                                   (setq *ay-env-holding* 1))
                            (if (= *ay-env-alt* 1)
                                (setq *ay-env-attack* 1 *ay-env-step* 0)
                                (setq *ay-env-step* 15)))))))
          (setq *ay-env-cnt* ec))))
  nil)

(defun ay-sample ()
  "return current mixed signed mono sample across channels A, B, C (range -8190..+8190)"
  (let ((r7 (aref *ay-regs* 7))
        (sum 0))
    (declare (type u8 r7) (type s32 sum))
    (dotimes (ch 3)
      (let* ((tone-on (or (logbitp ch r7) (= (aref *ay-out* ch) 1)))
             (noise-on (or (logbitp (+ ch 3) r7) (= *ay-noise-out* 1)))
             (volreg (aref *ay-regs* (+ 8 ch)))
             (lvl (if (logbitp 4 volreg) *ay-env-step* (logand volreg #x0F)))
             (amp (aref *ay-vol-tab* lvl)))
        (declare (type u8 volreg lvl) (type s16 amp))
        (if (and tone-on noise-on)
            (setq sum (+ sum amp))
            (setq sum (- sum amp)))))
    sum))
