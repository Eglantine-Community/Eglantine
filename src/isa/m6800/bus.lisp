;;;; bus.lisp - Motorola MC6800/MC6801/MC6803 16-bit memory-mapped bus interface.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A machine defines m6800-bus-read8 and m6800-bus-write8 again (notinline)
;;;; to map the 64 KiB address space to internal ports/RAM/timers, external RAM,
;;;; ROM, video and sound latches. The default uses core's flat guest memory.

(in-package :isa.m6800)

(defbus m6800-bus m6800 :order :be :addr-width 16 :sizes (8) :addr-mask #xFFFF)
