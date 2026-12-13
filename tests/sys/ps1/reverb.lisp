;;;; reverb.lisp - the SPU's reverb as dev/audio/spu's network against the formula as this file spelled it before.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; SPU-REVERB (src/sys/ps1/spu.lisp) runs dev/audio/spu's SPU-REVERB-NET on the
;;;; audio state's stages. OLD-SPU-REVERB below is the formula as spu.lisp wrote
;;;; it out before (its macros renamed), from [PSXSPX] "SPU Reverb Formula". Both
;;;; run from the same SPU RAM and registers, random but for ESA, on random
;;;; inputs; the work area and the outputs must be the same after each step.

(in-package :sys.ps1)

(defmacro old-rv-vol (r) `(sext 16 (sreg ,r)))
(defmacro old-rv-reg (r) `(* 8 (sreg ,r)))
(defmacro old-rv-mul (a v) `(ash (* ,a ,v) -15))

(defun old-spu-reverb (lin rin)
  "a 22050 Hz step of the reverb with input LIN RIN: *RV-OUTL* *RV-OUTR*"
  (declare (type s32 lin rin))
  (let* ((vwall (old-rv-vol #x1CE)) (viir (old-rv-vol #x1C4))
         (l (old-rv-mul lin (old-rv-vol #x1FC))) (r (old-rv-mul rin (old-rv-vol #x1FE)))
         (mlsame (old-rv-reg #x1D4)) (mrsame (old-rv-reg #x1D6)) (mldiff (old-rv-reg #x1E4)) (mrdiff (old-rv-reg #x1E6))
         (mlapf1 (old-rv-reg #x1F4)) (mrapf1 (old-rv-reg #x1F6)) (mlapf2 (old-rv-reg #x1F8)) (mrapf2 (old-rv-reg #x1FA))
         (dapf1 (old-rv-reg #x1C0)) (dapf2 (old-rv-reg #x1C2)) (vapf1 (old-rv-vol #x1D0)) (vapf2 (old-rv-vol #x1D2)))
    (declare (type s32 l r))
    ;; same side and different side reflections
    (rv-write mlsame (+ (old-rv-mul (- (+ l (old-rv-mul (rv-read (old-rv-reg #x1E0)) vwall)) (rv-read (- mlsame 2))) viir)
                        (rv-read (- mlsame 2))))
    (rv-write mrsame (+ (old-rv-mul (- (+ r (old-rv-mul (rv-read (old-rv-reg #x1E2)) vwall)) (rv-read (- mrsame 2))) viir)
                        (rv-read (- mrsame 2))))
    (rv-write mldiff (+ (old-rv-mul (- (+ l (old-rv-mul (rv-read (old-rv-reg #x1F2)) vwall)) (rv-read (- mldiff 2))) viir)
                        (rv-read (- mldiff 2))))
    (rv-write mrdiff (+ (old-rv-mul (- (+ r (old-rv-mul (rv-read (old-rv-reg #x1F0)) vwall)) (rv-read (- mrdiff 2))) viir)
                        (rv-read (- mrdiff 2))))
    ;; the combs
    (let ((lo (+ (old-rv-mul (old-rv-vol #x1C6) (rv-read (old-rv-reg #x1D8))) (old-rv-mul (old-rv-vol #x1C8) (rv-read (old-rv-reg #x1DC)))
                 (old-rv-mul (old-rv-vol #x1CA) (rv-read (old-rv-reg #x1E8))) (old-rv-mul (old-rv-vol #x1CC) (rv-read (old-rv-reg #x1EC)))))
          (ro (+ (old-rv-mul (old-rv-vol #x1C6) (rv-read (old-rv-reg #x1DA))) (old-rv-mul (old-rv-vol #x1C8) (rv-read (old-rv-reg #x1DE)))
                 (old-rv-mul (old-rv-vol #x1CA) (rv-read (old-rv-reg #x1EA))) (old-rv-mul (old-rv-vol #x1CC) (rv-read (old-rv-reg #x1EE))))))
      (declare (type s32 lo ro))
      ;; the all-pass filters
      (setq lo (- lo (old-rv-mul vapf1 (rv-read (- mlapf1 dapf1)))))
      (rv-write mlapf1 lo)
      (setq lo (+ (old-rv-mul lo vapf1) (rv-read (- mlapf1 dapf1))))
      (setq ro (- ro (old-rv-mul vapf1 (rv-read (- mrapf1 dapf1)))))
      (rv-write mrapf1 ro)
      (setq ro (+ (old-rv-mul ro vapf1) (rv-read (- mrapf1 dapf1))))
      (setq lo (- lo (old-rv-mul vapf2 (rv-read (- mlapf2 dapf2)))))
      (rv-write mlapf2 lo)
      (setq lo (+ (old-rv-mul lo vapf2) (rv-read (- mlapf2 dapf2))))
      (setq ro (- ro (old-rv-mul vapf2 (rv-read (- mrapf2 dapf2)))))
      (rv-write mrapf2 ro)
      (setq ro (+ (old-rv-mul ro vapf2) (rv-read (- mrapf2 dapf2))))
      (setq *rv-outl* (old-rv-mul (clamp16 lo) (old-rv-vol #x184)) *rv-outr* (old-rv-mul (clamp16 ro) (old-rv-vol #x186)))))
  ;; "BufferAddress = MAX(ESA, (BufferAddress+2) AND 7FFFEh)"
  (setq *rv-cur* (max (logand (* 8 (sreg #x1A2)) #x7FFFE) (logand (+ *rv-cur* 2) #x7FFFE)))
  nil)

(defparameter *fails* 0)
(defparameter *nonzero* 0)
(defvar *seed* 12345)
(defun rnd (n) (setq *seed* (ldb (byte 32 0) (+ (* *seed* 1103515245) 12345))) (mod (ash *seed* -8) n))

(defun snapshot () (list *rv-outl* *rv-outr* *rv-cur* (copy-seq *spu-ram*)))

(dotimes (case 200)
  (dotimes (i #x40) (setf (sreg (+ #x1C0 (* 2 i))) (rnd 65536)))
  (setf (sreg #x184) (rnd 65536) (sreg #x186) (rnd 65536))
  (setf (sreg #x1A2) (+ #xE000 (rnd #x1000)) (sreg #x1AA) (if (= (rnd 4) 0) 0 #x80))
  (dotimes (i 2048) (setf (aref *spu-ram* (- #x7FFFF i)) (rnd 256) (aref *spu-ram* (+ #x70000 i)) (rnd 256)))
  (setq *rv-cur* (logand (* 8 (sreg #x1A2)) #x7FFFE))
  (let ((ram (copy-seq *spu-ram*)) (cur *rv-cur*) (lin (- (rnd 65536) 32768)) (rin (- (rnd 65536) 32768)))
    (dotimes (k 4) (old-spu-reverb lin rin))
    (let ((old (snapshot)))
      (replace *spu-ram* ram) (setq *rv-cur* cur)
      (dotimes (k 4) (spu-reverb lin rin))
      (unless (and (= *rv-outl* 0) (= *rv-outr* 0)) (setq *nonzero* (+ *nonzero* 1)))
      (unless (equalp old (snapshot))
        (setq *fails* (+ *fails* 1))
        (format t "case ~D: BAD~%" case)))))
(format t "the reverb network against the formula: 200 cases of 4 steps (~D with an output not 0), ~D differ~%"
        *nonzero* *fails*)
