;;;; proofworkers.lisp - a pair's checks on samples and its proofs in 4 workers (ctil --workers 4) and in ctil alone.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; PRINT-GUEST-TILINGS (with samples) and PROVE-GUEST-TILINGS give each instruction to a worker (WORKER-MAP,
;;;; src/core/worker.lisp). Their lines must be the same byte for byte as in one process (*WORKERS* 1), each
;;;; check's samples drawn from the same seed: the seed each check starts from is said with its line, and an
;;;; instruction's comes from its name (GUEST-SAMPLE-SEED), not from the instructions checked before it.

(in-package :isel)

(defparameter *names* (list 'isa.spu::a 'isa.spu::shufb 'isa.spu::rotqmbyi 'isa.spu::fsmbi 'isa.spu::clgt
                            'isa.spu::mpy 'isa.spu::lqx 'isa.spu::stqd))
(defparameter *tilings* (auto-pair-tilings-of 'isa.spu::spu :x86 *names*))

(let ((check (fdefinition 'verify-guest-variant)))
  (setf (fdefinition 'verify-guest-variant)
        (lambda (isa host name variant samples &rest keys)
          (format t " (seed ~D)" *seed*)
          (apply check isa host name variant samples keys))))

(defun shown (workers)
  (with-output-to-string (*standard-output*)
    (let ((*workers* workers))
      (print-guest-tilings 'isa.spu::spu (isel-host :x86) *tilings* :samples 8)
      (print-guest-proofs "spu -> x86-64" 'isa.spu::spu (isel-host :x86) *tilings*))))

(let ((one (shown 1)) (many (shown nil)))
  (format t "workers: ~D~%" (worker-count))
  (format t "the checks and the proofs in ctil alone and in the workers: ~:[differ~;the same~], ~D lines~%"
          (string= one many) (count #\Newline one))
  (write-string one))
