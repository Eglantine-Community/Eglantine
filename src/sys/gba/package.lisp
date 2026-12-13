;;;; package.lisp - the SYS.GBA package: the Nintendo Game Boy Advance machine.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The GBA (src/sys/gba/README.md), on the area it shares with the DS
;;;; (src/sys/gbads, whose package this one uses: the clock, the events, the
;;;; interrupts, the run loop, the BIOS calls both have): the constants of its
;;;; board (params.lisp), its event slots and interrupt bits (sched.lisp), its
;;;; memory map under the CPU with each access's cycles (bus.lisp), the
;;;; cartridge (cart.lisp), the LCD's timing (lcd.lisp), the registers at
;;;; 04000000h (io.lisp), its events and summary (cpu.lisp) and the state the
;;;; BIOS's boot leaves (boot.lisp). The HLE BIOS (bios/) is in this package
;;;; too, as the DS's is in SYS.NDS; nothing outside it depends on it: the
;;;; machine calls the hooks src/sys/gbads/board.lisp declares, which it
;;;; defines again.

(defpackage :sys.gba
  (:use :cl :core :lib :isa.a32 :sys.gbads :dev.audio.psg)
  (:export
    ;; the board (params.lisp; its clock and run are src/sys/gbads's)
    #:+cpu-hz+ #:+line-cycles+ #:+frame-lines+
    ;; the cartridge (cart.lisp), the memories the state hash reads
    #:gba-load-cart #:+ewram-base+ #:+ewram-size+ #:+iwram-base+ #:+iwram-size+
    ;; the display (gpu.lisp)
    #:*gba-frame*))
