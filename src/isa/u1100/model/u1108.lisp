;;;; u1108.lisp - the UNIVAC 1108: 18-bit addresses, quarter words, double precision, the left shifts.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [U1108-R1]: UP-4053 Rev. 1, the 1108 Multi-Processor System
;;;; Processor and Storage Programmers Reference.

(in-package :isa.u1100)

(defu1100 u1108 :doc "UNIVAC 1108 ([U1108-R1])" :addr-bits 18 :features (:u1108))
