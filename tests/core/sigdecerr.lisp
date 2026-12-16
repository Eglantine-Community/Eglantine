;;;; sigdecerr.lisp - DEFSIGMATCH-ISA refuses an option it does not have, naming it and the options it has.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :core)

(defstruct (sde (:conc-name sde-)) (pc 0 :type (unsigned-byte 32)))
(defisa sde :width 32 :endian :little :state sde)
(definsn sde ld "100101 rt:5 rn:5 imm:16" (setf (sde-pc cpu) (wrap 32 (+ rt rn imm))))
(define-decoder sde-decode sde)
(defmacro sde-rd (a) `(progn ,a 0))

;; :decode, not :decoder
(defsigmatch-isa sdx sde-rd sde 4 :decode sde-decode ((ld :rt %r :rn %r)))
