;;;; bus.lisp - Sony SPC700 16-bit little-endian memory-mapped bus interface.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Machines redefine spc700-bus-read8 and spc700-bus-write8 (notinline) to map
;;;; the 64 KiB audio RAM, S-SMP timers/DSP registers (00F0h-00FFh), and IPL ROM (FFC0h-FFFFh).

(in-package :isa.spc700)

(defbus spc700-bus spc700 :order :le :addr-width 16 :sizes (8) :addr-mask #xFFFF)
