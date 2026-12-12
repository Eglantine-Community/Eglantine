;;;; bf8z.lisp - the brainfuck model bf8z: 30000 cells of 8 bits, 0 at the end of the input.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [ESO-BF] "Memory and wrapping": "A usual implementation will have either
;;;; 8bit or 32bit cells with 30000 cells"; "EOF": "Many implementations
;;;; return 0". The cat ",[.,]" of [ESO-BF] is for this model.

(in-package :isa.bf)

(define-bf-model bf8z :cell 8 :cells 30000 :eof :zero :load-end :all
  :doc "30000 cells of 8 bits, 0 at the end of the input")
