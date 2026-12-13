;;;; pokey.lisp - unit tests for shared Atari POKEY (src/dev/audio/pokey).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.audio.pokey)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~4,'0X want ~4,'0X~%" name got want)))

(defun run-tests ()
  (pokey-reset)
  ;; SKCTL reset mode holds RANDOM at FFh
  (pokey-write #x0F #x00)
  (pokey-step-cycles 50)
  (chk "rng-rst" (pokey-read #x0A) #xFF)
  ;; Normal mode advances poly counters
  (pokey-write #x0F #x03)
  (pokey-step-cycles 120)
  (let ((r1 (pokey-read #x0A)))
    (pokey-step-cycles 37)
    (let ((r2 (pokey-read #x0A)))
      (chk "rng-varies" (if (/= r1 r2) 1 0) 1)))
  ;; Pure tone on Ch1 (AUDC1 = AFh: distortion 5, vol 15) + Timer 1 IRQ
  (pokey-write #x08 #x00) ; 64 kHz base (div 28)
  (pokey-write #x00 #x03) ; AUDF1 = 3 -> period = 4 * 28 = 112 cycles
  (pokey-write #x01 #xAF) ; AUDC1 = AFh
  (pokey-write #x09 #x00) ; STIMER
  (pokey-write #x0E #x01) ; IRQEN bit 0 = Timer 1
  (chk "irq-before" (pokey-irq-p) 0)
  (let ((pos 0) (neg 0))
    (dotimes (i 20)
      (pokey-step-cycles 40)
      (let ((s (pokey-sample)))
        (when (> s 0) (setq pos (+ pos 1)))
        (when (< s 0) (setq neg (+ neg 1)))))
    (chk "aud-osc" (if (and (> pos 0) (> neg 0)) 1 0) 1))
  (chk "t1-irq" (pokey-irq-p) 1)
  (chk "t1-irqst" (logand (pokey-read #x0E) #x01) 0)
  ;; Clear IRQ via IRQEN = 0
  (pokey-write #x0E #x00)
  (chk "t1-clr" (pokey-irq-p) 0)
  ;; Keyboard latch + Key IRQ (bit 6)
  (pokey-write #x0E #x40)
  (pokey-set-key #x2A 1)
  (chk "kbcode" (pokey-read #x09) #x2A)
  (chk "key-irq" (pokey-irq-p) 1)
  (format t "dev_pokey: ~D failures~%" *fails*))

(run-tests)
