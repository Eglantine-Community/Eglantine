;;;; f3853.lisp - the F8 model f3853: the 3850 CPU with a 3852 DMI or a 3853 SMI, with DC1.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [F8GP77] 2.6.2: the 3852 DMI "has two Data Counters (DC0 and DC1)", and
;;;; XDC "is only significant when a 3852 or 3853 Memory Interface device is
;;;; part of the system configuration" ([F8GP77] 6.41).

(in-package :isa.f8)

(define-f8-model f3853 :features (:dc1)
  :doc "F8: 3850 CPU and a 3852 DMI or 3853 SMI (PC0, PC1, DC0, DC1)")
