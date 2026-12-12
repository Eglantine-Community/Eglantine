;;;; bus.lisp - the Motorola MC6809's 16-bit memory-mapped bus interface.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A machine defines m6809-bus-read8 and m6809-bus-write8 again (notinline)
;;;; to map the 64 KiB address space to RAM, ROM, PIAs, VIAs, video and audio.
;;;; The default below uses core's flat guest memory for the ISA's own tests.

(in-package :isa.m6809)

(defbus m6809-bus m6809 :order :be :addr-width 16 :sizes (8) :addr-mask #xFFFF)
