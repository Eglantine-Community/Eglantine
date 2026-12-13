;;;; rand.lisp - the services' random numbers: a SplitMix64 sequence on the virtual clock.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; Copyright 2026 the ScarletNX contributors
;;;;
;;;; ScarletNX's services take their random bytes from the host's generator
;;;; (OpenSSL's RAND_bytes): mii's create ids, ldn's session ids and SSIDs.
;;;; There is no console's generator here: the words are a SplitMix64
;;;; sequence [SPLITMIX], as GetInfo's entropy (src/os/horizon/kernel/info.lisp),
;;;; its seed the virtual clock at the first word after a reset, so that a run
;;;; on the deterministic scheduler gets the same words each time. Said once.

(in-package :os.horizon.service)

(declaim (type (unsigned-byte 64) *rand-state*) (type (unsigned-byte 8) *rand-seeded*))
(defparameter *rand-state* 0)
(defparameter *rand-seeded* 0)

(defun rand-reset () (setq *rand-seeded* 0 *rand-state* 0) nil)

(defun rand64 ()
  "the next word of the services' sequence"
  (when (= *rand-seeded* 0)
    (setq *rand-state* (clock-now) *rand-seeded* 1)
    (ipc-say 1 "nx: the services' random bytes are a SplitMix64 sequence seeded with the virtual clock, "
         (udec *rand-state*) " us (no console's generator to read)"))
  (setq *rand-state* (wrap 64 (+ *rand-state* #x9E3779B97F4A7C15)))
  (let* ((z *rand-state*)
         (z (wrap 64 (* (logxor z (ash z -30)) #xBF58476D1CE4E5B9)))
         (z (wrap 64 (* (logxor z (ash z -27)) #x94D049BB133111EB))))
    (declare (type (unsigned-byte 64) z))
    (logxor z (ash z -31))))
