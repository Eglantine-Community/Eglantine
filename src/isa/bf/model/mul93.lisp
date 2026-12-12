;;;; mul93.lisp - the brainfuck model mul93: Urban Müller's compiler of 1993, 30000 cells of 8 bits.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [ESO-BF] "Memory and wrapping": "Urban Müller's compiler used an array
;;;; of 30000 cells 8bit cells"; "EOF": "In the original distribution the
;;;; compiler left the cell unchanged". The commands are [BF2]'s.

(in-package :isa.bf)

(define-bf-model mul93 :cell 8 :cells 30000 :eof :keep :load-end :all
  :doc "Müller's compiler: 30000 cells of 8 bits, the cell kept at the end of the input")
