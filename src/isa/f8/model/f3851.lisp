;;;; f3851.lisp - the F8 model f3851: the 3850 CPU with 3851 PSUs, no DC1.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [F8GP77] 2.3.1 and 2.5: each 3851 PSU has a ROM whose chip select code
;;;; is the high six bits of the address (1024 bytes), PC0, PC1 and DC0, two
;;;; I/O ports, a timer and an interrupt. It has no DC1, so XDC has no effect
;;;; ([F8GP77] 2.6.2).

(in-package :isa.f8)

(define-f8-model f3851 :features ()
  :doc "F8: 3850 CPU and 3851 PSUs (PC0, PC1, DC0; no DC1)")
