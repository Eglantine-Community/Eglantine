;;;; dev.lisp - Apple II hardware unit tests: soft-switches, Text/Lo-Res/Hi-Res, keyboard, speaker.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.apple2)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (say 0 "FAIL " name ": got " (hex got 8) " want " (hex want 8))))

(defun run-dev ()
  (setq *rom-size* 0 *audio-on* 0)
  (apple2-power-on 1)

  ;; 1. Soft-switches: Graphics + Lo-Res
  (apple2-read8 #xC050) ; Graphics
  (apple2-read8 #xC056) ; Lo-Res
  (apple2-write8 #x0400 #x91) ; top=1 (magenta/red DD0033h), bottom=9 (orange FF6600h)
  (a2-render-line 0)
  (a2-render-line 4)
  (chk "lores-top" (a2-pixel 0 0) #xDD0033)
  (chk "lores-bot" (a2-pixel 0 4) #xFF6600)

  ;; 2. Hi-Res + Mixed mode
  (apple2-read8 #xC057) ; Hi-Res
  (apple2-read8 #xC053) ; Mixed
  (apple2-write8 #x2000 #x7F) ; white pixels at (0..6, 0)
  (a2-render-line 0)
  (chk "hires-white" (a2-pixel 0 0) #xFFFFFF)

  ;; 3. Keyboard latch & strobe clear (C000h / C010h)
  (apple2-key-push #x41) ; 'A'
  (chk "kbd-ready" (apple2-read8 #xC000) #xC1)
  (apple2-read8 #xC010)
  (chk "kbd-clr" (apple2-read8 #xC000) #x41)

  ;; 4. Speaker toggle on C030h
  (let ((before *spk-toggles*))
    (apple2-read8 #xC030)
    (chk "spk-toggle" (if (= *spk-toggles* (+ before 1)) 1 0) 1))

  (say 0 "apple2_dev: " (udec *fails*) " failures"))

(run-dev)
