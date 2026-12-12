;;;; bf8m.lisp - the brainfuck model bf8m: 30000 cells of 8 bits, -1 (255) at the end of the input.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [ESO-BF] "EOF": "some return -1"; Müller's interpreter "used the EOF
;;;; from C which ... usually is -1 (which, in the case of byte-sized cells,
;;;; ends up as 255)". The cat ",+[-.,+]" of [ESO-BF] is for this model.

(in-package :isa.bf)

(define-bf-model bf8m :cell 8 :cells 30000 :eof :minus-one :load-end :all
  :doc "30000 cells of 8 bits, -1 at the end of the input")
