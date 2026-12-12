;;;; bf32.lisp - the brainfuck model bf32: 30000 cells of 32 bits, 0 at the end of the input.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [ESO-BF] "Memory and wrapping": "8bit or 32bit cells with 30000 cells";
;;;; "Conventions": "a very fast compiler may use 32bit or larger cells". The
;;;; result at the end of the input, 0, is *our choice* among the three of
;;;; [ESO-BF] for this model.

(in-package :isa.bf)

(define-bf-model bf32 :cell 32 :cells 30000 :eof :zero :load-end :all
  :doc "30000 cells of 32 bits, 0 at the end of the input")
