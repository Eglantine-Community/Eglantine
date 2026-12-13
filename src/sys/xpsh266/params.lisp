;;;; params.lisp - the XPS H266's sizes and clocks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The clocks: the CPU runs one instruction a tick of +CPU-HZ+, the
;;;; Pentium II's 266 MHz (4 x the 66 MHz host bus: the CPU speed jumpers
;;;; J1A pins 1-2, J1B 2-3 and 5-6, J1C 2-3 [XPSHJMP]); the TSC counts at it.
;;;; The PIT, the RTC count at their own rates, read from the same ticks.
;;;;
;;;; The wide space (src/core: host memory a machine reserves, sparse) holds
;;;; the DRAM: each of the 82441FX's 8 rows a 128 MiB window (+ROW-SPAN+),
;;;; the largest row it decodes; then each DRAM page's code version
;;;; (mem.lisp); then the IDE disks' write overlays (ide.lisp).

(in-package :sys.xpsh266)

(defconstant +cpu-hz+ 266666666)
(defconstant +bus-hz+ 66666666)
(defconstant +row-span+ #x8000000)        ; 128 MiB: a row's window in the wide space
(defconstant +ver-base+ #x40000000)       ; at 1 GiB: each 4 KiB of DRAM's version, 4 bytes
(defconstant +flash-bytes+ #x40000)       ; the 2-Mbit flash: 256 KiB
(defconstant +slice+ 20000)               ; ticks a run of the CPU takes at most before the timers are looked at

(declaim (type u64 *ticks* *insns*) (type i386 *cpu*))
(defparameter *cpu* (make-i386))          ; the one CPU (no IA-32e mode: the system level's long.lisp is not loaded)
(defparameter *ticks* 0)
(defparameter *insns* 0)
