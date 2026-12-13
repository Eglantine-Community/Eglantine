;;;; fm.lisp - unit tests for shared Yamaha FM synthesis core (src/dev/audio/fm).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.audio.fm)

(defparameter *fm-fail* 0)
(defun chk (name got want)
  (unless (= got want)
    (setq *fm-fail* (+ *fm-fail* 1))
    (format t "FAIL ~A: got ~D want ~D~%" name got want)))

(defun run-fm-tests ()
  ;; 1. Quarter-sine & exp64 table bounds + sine/atten evaluation
  (chk "qsin-0" (aref *fm-qsin* 0) 50)
  (chk "qsin-63" (aref *fm-qsin* 63) 4096)
  (chk "exp64-0" (aref *fm-exp64* 0) 4096)
  (chk "exp64-63" (aref *fm-exp64* 63) 2070)
  (chk "sin-peak-pos" (fm-sin-eval 63 0 1000) 4096)
  (chk "sin-peak-neg" (fm-sin-eval 191 0 1000) -4096)
  (chk "sin-mute" (fm-sin-eval 63 1000 1000) 0)
  (chk "sine-halfwave" (fm-sine 191 1) 0)
  (chk "atten-half" (fm-atten 4096 64 768) 2048)
  (chk "clamp-hi" (fm-clamp16 50000) 32767)
  (chk "clamp-lo" (fm-clamp16 -50000) -32768)
  (chk "mul-0" (fm-mul-inc 100 0) 50)
  (chk "mul-3" (fm-mul-inc 100 3) 300)
  ;; 2. Key-on/off, phase advance & OPM/OPN ADSR envelope
  (let ((ph (make-array 4 :element-type 'u32 :initial-element 0))
        (inc (make-array 4 :element-type 'u32 :initial-contents '(1000 2000 3000 4000)))
        (eg (make-array 4 :element-type 'u16 :initial-element 1023))
        (st (make-array 4 :element-type 'u8 :initial-element 0)))
    (fm-key-slots ph st 0 #x50 4) ; slots 0 & 2 on
    (chk "key-s0" (aref st 0) 1)
    (chk "key-s1" (aref st 1) 0)
    (chk "key-s2" (aref st 2) 1)
    (fm-step-phases ph inc 4)
    (chk "phase-s2" (aref ph 2) 3000)
    (fm-step-op-eg eg st 0 31 16 0 4 15) ; instant attack -> decay1
    (chk "eg-atk-0" (aref eg 0) 0)
    (chk "eg-st-d1" (aref st 0) 2)
    (fm-key-slots ph st 0 #x00 4) ; release
    (chk "eg-st-rel" (aref st 0) 4))
  ;; 3. Timer A (10-bit) & Timer B (8-bit /16) overflow & IRQ
  (let ((tm (make-fm-timers)))
    (fm-timers-reset tm)
    (fm-timers-write-ta-hi tm #xFF)
    (fm-timers-write-ta-lo tm #x03) ; latch = 1023 -> overflows in 1 step
    (fm-timers-write-tb tm #xFF)    ; latch = 255 -> overflows in 16 steps
    (fm-timers-write-ctrl tm #x0F)  ; LoadA|LoadB|EnA|EnB
    (chk "tm-irq-0" (fm-timers-irq-p tm) 0)
    (chk "tm-step1" (fm-timers-step tm) 1)
    (chk "tm-irq-a" (fm-timers-irq-p tm) 1)
    (dotimes (i 15) (fm-timers-step tm))
    (chk "tm-step16" (fm-timers-status tm) 3)
    (chk "tm-rst-ab" (fm-timers-write-ctrl tm #x30) 0)
    (chk "tm-irq-clr" (fm-timers-irq-p tm) 0))
  (format t "dev_fm: ~D failures~%" *fm-fail*))

(run-fm-tests)
