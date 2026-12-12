;;;; u2200.lisp - the Unisys 2200 series: a skeleton, refused until its reference is here
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The maintainer will get a reference for the 2200. Until then this model is a skeleton: it is not in
;;;; XSPE_U1100_MODELS by default, and a build that names it stops here, with the reason.
;;;;
;;;; What the description needs, when the reference comes (each from the reference, not from memory):
;;;; - Basic Mode: the instructions of the 1108 that it keeps, and the ones it changes ([WP-2200], a
;;;;   secondary source, says that Basic Mode keeps the 1108's set *(unverified)*).
;;;; - Extended Mode: its instruction format, its base registers and its address space, as a mode of
;;;;   the model (a choice of the generated code, never a test at run time).
;;;; - The models of the series that differ (the features of DEFU1100), and their times for the cost.
;;;; - The privileged state, the interrupts and the I/O, each refused with a name until described.

(in-package :isa.u1100)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (error "the Unisys 2200 (model u2200 of ISA.U1100) is a skeleton: its reference is not here yet (src/isa/u1100/README.md, \"The 2200\")"))
