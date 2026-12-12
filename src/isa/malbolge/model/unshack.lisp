;;;; unshack.lisp - the Malbolge model unshack: Malbolge Unshackled, the universal dialect, to a bound of the build.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [ESO-MU], [UNSHK]: values of unbounded trits whose first trit repeats to
;;;; the left, a memory with no end, the rotation width that grows with the
;;;; values that a j puts in D, I/O in Unicode. The language is universal
;;;; ([ESO-MU], "Computational class"). xspe describes it exactly for each
;;;; run whose values fit in 40 trits and whose addresses fit in the cells of
;;;; the wide space (trit.lisp); a run that needs more stops with +exc-limit+
;;;; and the address. That is the refusal of CLAUDE.md: the static subset has
;;;; no integer of unbounded width (docs/ctil.md, "Integers").

(in-package :isa.malbolge)

(define-malbolge-model unshack :trits 40 :rot-init 10 :max-code #x10FFFF
  :whitespace (9 10 11 12 13 32 #xA0 #x1680 #x2000 #x2001 #x2002 #x2003 #x2004 #x2005 #x2006 #x2007 #x2008
               #x2009 #x200A #x202F #x205F #x3000)
  :doc "Malbolge Unshackled: 3-adic values to 40 trits, a sparse memory, a rotation width that grows")
