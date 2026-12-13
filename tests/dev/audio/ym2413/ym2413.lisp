;;;; ym2413.lisp - standalone unit tests for Yamaha YM2413 OPLL FM + rhythm synth.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.audio.ym2413)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~D want ~D~%" name got want)))

(defun wr (r v)
  (ym2413-write 0 r)
  (ym2413-write 1 v))

(defun run-tests ()
  (ym2413-reset)
  ;; 1. Silence before any key-on
  (let ((nz0 0))
    (dotimes (i 64)
      (ym2413-step)
      (when (/= (ym2413-sample) 0) (setq nz0 (+ nz0 1))))
    (chk "init-silent" nz0 0))

  ;; 2. Built-in ROM instrument (3 = Piano) on Ch 0, plus Custom Patch 0 on Ch 1
  (wr #x00 #x21) (wr #x01 #x21) (wr #x02 #x10) (wr #x03 #x04)
  (wr #x04 #xF0) (wr #x05 #xF0) (wr #x06 #x27) (wr #x07 #x27)
  (wr #x30 #x30) ; Ch0 = Piano (patch 3), max volume
  (wr #x10 #xAC) ; Ch0 F-Num low
  (wr #x20 #x18) ; Ch0 Key-On, Block 4
  (wr #x31 #x00) ; Ch1 = Custom patch 0, max volume
  (wr #x11 #x80)
  (wr #x21 #x16) ; Ch1 Key-On, Block 3
  (let ((nz-mel 0) (min-s 0) (max-s 0))
    (dotimes (i 2048)
      (ym2413-step)
      (let ((s (ym2413-sample)))
        (when (/= s 0) (setq nz-mel (+ nz-mel 1)))
        (when (< s min-s) (setq min-s s))
        (when (> s max-s) (setq max-s s))))
    (chk "mel-nz" (if (> nz-mel 300) 1 0) 1)
    (chk "mel-bipolar" (if (and (< min-s -100) (> max-s 100)) 1 0) 1))

  ;; 3. Key-Off decays to silence
  (wr #x20 #x08)
  (wr #x21 #x06)
  (dotimes (i 4000) (ym2413-step))
  (chk "decay-silent" (ym2413-sample) 0)

  ;; 4. 5-channel Rhythm mode (BD + SD + HH trigger)
  (wr #x36 #x00) ; BD vol max
  (wr #x37 #x00) ; HH + SD vol max
  (wr #x38 #x00) ; TOM + TCY vol max
  (wr #x0E #x3F) ; Rhythm mode ON, trigger all 5 drums
  (let ((nz-rhy 0))
    (dotimes (i 256)
      (ym2413-step)
      (when (/= (ym2413-sample) 0) (setq nz-rhy (+ nz-rhy 1))))
    (chk "rhy-nz" (if (> nz-rhy 100) 1 0) 1))

  (format t "dev_ym2413: ~D failures~%" *fails*)
  (when (> *fails* 0) (error "dev_ym2413 failed")))

(run-tests)
