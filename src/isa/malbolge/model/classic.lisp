;;;; classic.lisp - the Malbolge model classic: Olmstead's machine of 1998, ten trits, 59049 words.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [MBSPEC] "Environment": words of ten trits, "maximum possible value of
;;;; 59048", "Memory space is exactly 59049 words long". C and D count modulo
;;;; 3^10 ([MBREF]: "if ( c == 59048 ) c = 0; else c++"). The properties are
;;;; model.lisp's. A bounded-storage machine ([ESO-MB], "Computational
;;;; class"): not universal.

(in-package :isa.malbolge)

(define-malbolge-model classic :trits 10 :rot-init 10 :max-code 255
  :whitespace (9 10 11 12 13 32)
  :doc "Malbolge of 1998: words of 10 trits, 59049 words of memory")
