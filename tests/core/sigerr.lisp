;;;; sigerr.lisp - SIGMATCH-INSNS refuses a value its field cannot hold, naming the value and the field's range.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :core)

(defstruct (sie (:conc-name sie-)) (pc 0 :type (unsigned-byte 32)))
(defisa sie :width 32 :endian :little :state sie)
(definsn sie ld "100101 rt:5 rn:5 imm:16" (setf (sie-pc cpu) (wrap 32 (+ rt rn imm))))

;; the first word is good; rt is 5 bits, so the second's 32 is refused
(format t "~S~%" (sigmatch-insns 'sie '((ld :rt %r :rn 3) (ld :rt 32))))
