;;;; asiokit.lisp - a lowered program on the audio state, for the ASIO host in a kit (tests/audio/asiokit.py)
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; 2 s of AUDIO-PUT (48 kHz stereo f32: a ramp on the left, its negation on the right) through the mixer. Lowered
;;;; twice: with the unix resolute, the ring written to --audio-out's file; with the win32 resolute and the ASIO host
;;;; (CTIL_AUDIO_ASIO), each frame stored into the driver's buffers by HOST-AUDIO-STORE, under wine, the driver the
;;;; stub of tests/audio/asiostub.c. asiokit.py compares what the stub played with the file.
(in-package :lib)

(define-entry main "main" ()
  (dotimes (k 96000)
    (let ((x (- (* (float (logand (* k 37) #xFFFF) 1.0) (/ 1.0 32768.0)) 1.0)))
      (audio-put x (- 0.0 x))))
  (host-write-string "frames committed: ")
  (host-write-udec *aout-committed*)
  (host-write-string ", dropped: ")
  (host-write-udec (aout-dropped))
  (host-write-string ", ring rate: ")
  (host-write-udec *aout-rate*)
  (host-newline)
  0)
