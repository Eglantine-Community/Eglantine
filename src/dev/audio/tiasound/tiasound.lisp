;;;; tiasound.lisp - Atari TIA 2-channel polynomial audio synthesizer (AUDC/AUDF/AUDV).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Reusable 2-channel polynomial counter synthesizer matching the Atari 2600/7800 TIA audio core:
;;;;   Registers (0..5):
;;;;     0  AUDC0  Channel 0 4-bit polynomial/divider mode (0..15)
;;;;     1  AUDC1  Channel 1 4-bit polynomial/divider mode (0..15)
;;;;     2  AUDF0  Channel 0 5-bit frequency divider (period = AUDF + 1 at ~31.4 kHz)
;;;;     3  AUDF1  Channel 1 5-bit frequency divider
;;;;     4  AUDV0  Channel 0 4-bit linear volume (0..15)
;;;;     5  AUDV1  Channel 1 4-bit linear volume (0..15)

(in-package :dev.audio.tiasound)

(declaim (type (simple-array u8 (2)) *tia-audc* *tia-audf* *tia-audv* *tia-cnt*
               *tia-div3* *tia-poly4* *tia-poly5* *tia-out*)
         (type (simple-array u16 (2)) *tia-poly9*)
         (type u64 *tia-writes*))

(defparameter *tia-audc*  (make-array 2 :element-type 'u8  :initial-element 0))
(defparameter *tia-audf*  (make-array 2 :element-type 'u8  :initial-element 0))
(defparameter *tia-audv*  (make-array 2 :element-type 'u8  :initial-element 0))
(defparameter *tia-cnt*   (make-array 2 :element-type 'u8  :initial-element 1))
(defparameter *tia-div3*  (make-array 2 :element-type 'u8  :initial-element 0))
(defparameter *tia-poly4* (make-array 2 :element-type 'u8  :initial-element #x0F))
(defparameter *tia-poly5* (make-array 2 :element-type 'u8  :initial-element #x1F))
(defparameter *tia-poly9* (make-array 2 :element-type 'u16 :initial-element #x1FF))
(defparameter *tia-out*   (make-array 2 :element-type 'u8  :initial-element 0))
(defparameter *tia-writes* 0)

(defun tiasound-reset ()
  "reset both TIA audio channels, polynomial LFSRs and dividers"
  (dotimes (ch 2)
    (setf (aref *tia-audc* ch) 0
          (aref *tia-audf* ch) 0
          (aref *tia-audv* ch) 0
          (aref *tia-cnt* ch) 1
          (aref *tia-div3* ch) 0
          (aref *tia-poly4* ch) #x0F
          (aref *tia-poly5* ch) #x1F
          (aref *tia-poly9* ch) #x1FF
          (aref *tia-out* ch) 0))
  (setq *tia-writes* 0)
  nil)

(defun tiasound-write (reg val)
  "write TIA audio register REG (0=AUDC0, 1=AUDC1, 2=AUDF0, 3=AUDF1, 4=AUDV0, 5=AUDV1)"
  (declare (type u8 reg val))
  (setq *tia-writes* (wrap 64 (+ *tia-writes* 1)))
  (case reg
    (0 (setf (aref *tia-audc* 0) (logand val #x0F)))
    (1 (setf (aref *tia-audc* 1) (logand val #x0F)))
    (2 (setf (aref *tia-audf* 0) (logand val #x1F)))
    (3 (setf (aref *tia-audf* 1) (logand val #x1F)))
    (4 (setf (aref *tia-audv* 0) (logand val #x0F)))
    (5 (setf (aref *tia-audv* 1) (logand val #x0F)))
    (t nil))
  nil)

(defun tia-clock-poly4 (ch)
  (declare (type u8 ch))
  (let* ((p (aref *tia-poly4* ch))
         (fb (logand (logxor p (ash p -1)) 1)))
    (declare (type u8 p fb))
    (setf (aref *tia-poly4* ch) (logior (ash p -1) (ash fb 3)))
    (logand p 1)))

(defun tia-clock-poly5 (ch)
  (declare (type u8 ch))
  (let* ((p (aref *tia-poly5* ch))
         (fb (logand (logxor p (ash p -2)) 1)))
    (declare (type u8 p fb))
    (setf (aref *tia-poly5* ch) (logior (ash p -1) (ash fb 4)))
    (logand p 1)))

(defun tia-clock-poly9 (ch)
  (declare (type u8 ch))
  (let* ((p (aref *tia-poly9* ch))
         (fb (logand (logxor p (ash p -4)) 1)))
    (declare (type u16 p fb))
    (setf (aref *tia-poly9* ch) (logior (ash p -1) (ash fb 8)))
    (logand p 1)))

(defun tia-tick-channel (ch)
  (declare (type u8 ch))
  (let ((c (aref *tia-audc* ch)))
    (declare (type u8 c))
    (cond
      ((or (= c 0) (= c 11)) ; DC high (constant volume)
       (setf (aref *tia-out* ch) 1))
      ((= c 1) ; 4-bit poly
       (setf (aref *tia-out* ch) (tia-clock-poly4 ch)))
      ((= c 2) ; div15 -> 4-bit poly
       (let ((p5 (tia-clock-poly5 ch)))
         (when (= p5 1) (setf (aref *tia-out* ch) (tia-clock-poly4 ch)))))
      ((= c 3) ; 5-bit poly clocks 4-bit poly
       (when (= (tia-clock-poly5 ch) 1)
         (setf (aref *tia-out* ch) (tia-clock-poly4 ch))))
      ((or (= c 4) (= c 5)) ; pure tone (div 2)
       (setf (aref *tia-out* ch) (logxor (aref *tia-out* ch) 1)))
      ((or (= c 6) (= c 10)) ; div 31 pure tone
       (let ((p5 (tia-clock-poly5 ch)))
         (when (= (logand (aref *tia-poly5* ch) #x1F) #x1F)
           (setf (aref *tia-out* ch) (logxor (aref *tia-out* ch) 1)))
         p5))
      ((or (= c 7) (= c 9)) ; 5-bit poly
       (setf (aref *tia-out* ch) (tia-clock-poly5 ch)))
      ((= c 8) ; 9-bit white noise poly
       (setf (aref *tia-out* ch) (tia-clock-poly9 ch)))
      ((or (= c 12) (= c 13)) ; div 6 pure tone (div 3 -> toggle)
       (let ((d (+ (aref *tia-div3* ch) 1)))
         (declare (type u8 d))
         (if (>= d 3)
             (progn (setf (aref *tia-div3* ch) 0)
                    (setf (aref *tia-out* ch) (logxor (aref *tia-out* ch) 1)))
             (setf (aref *tia-div3* ch) d))))
      ((= c 14) ; div 93 (div 31 -> div 3)
       (tia-clock-poly5 ch)
       (when (= (logand (aref *tia-poly5* ch) #x1F) #x1F)
         (let ((d (+ (aref *tia-div3* ch) 1)))
           (declare (type u8 d))
           (if (>= d 3)
               (progn (setf (aref *tia-div3* ch) 0)
                      (setf (aref *tia-out* ch) (logxor (aref *tia-out* ch) 1)))
               (setf (aref *tia-div3* ch) d)))))
      (t ; 15: 5-bit poly div 6
       (when (= (tia-clock-poly5 ch) 1)
         (let ((d (+ (aref *tia-div3* ch) 1)))
           (declare (type u8 d))
           (if (>= d 3)
               (progn (setf (aref *tia-div3* ch) 0)
                      (setf (aref *tia-out* ch) (logxor (aref *tia-out* ch) 1)))
               (setf (aref *tia-div3* ch) d)))))))
  nil)

(defun tiasound-step (&optional (ticks 1))
  "advance both TIA audio channels by TICKS ~31.4 kHz audio clocks"
  (declare (type u32 ticks))
  (dotimes (k ticks)
    (dotimes (ch 2)
      (let ((cnt (aref *tia-cnt* ch)))
        (declare (type u8 cnt))
        (if (<= cnt 1)
            (progn
              (setf (aref *tia-cnt* ch) (+ (aref *tia-audf* ch) 1))
              (tia-tick-channel ch))
            (setf (aref *tia-cnt* ch) (- cnt 1))))))
  nil)

(defun tiasound-sample-ch (ch)
  "signed audio sample for channel CH (0 or 1), range -7680..+7680"
  (declare (type u8 ch))
  (let* ((c (logand ch 1))
         (v (aref *tia-audv* c)))
    (declare (type u8 c v))
    (if (= v 0)
        0
        (let ((amp (* (the s32 v) 512)))
          (declare (type s32 amp))
          (if (= (aref *tia-out* c) 1) amp (- 0 amp))))))

(defun tiasound-sample ()
  "mixed mono TIA audio sample (channel 0 + channel 1)"
  (+ (tiasound-sample-ch 0) (tiasound-sample-ch 1)))
