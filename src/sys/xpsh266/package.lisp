;;;; package.lisp - the SYS.XPSH266 package: the Dell Dimension XPS H266, a Pentium II on the 440FX and the PIIX3.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The board (README.md): the memory (mem.lisp: the SIMM rows the
;;;; 82441FX decodes, PAM, SMRAM, the flash), the 82441FX's configuration
;;;; (pmc.lisp), the PIIX3's functions (piix3.lisp), the legacy devices on
;;;; its ISA side (legacy.lisp), the IDE channels (ide.lisp), a VGA card
;;;; (vgacard.lisp), the decode (board.lisp), the CPU's run loop (cpu.lisp).
;;;; The devices' models are src/dev's.

(defpackage :sys.xpsh266
  (:use :cl :core :lib :isa.i386 :dev :dev.bus.pci :dev.irq.i8259 :dev.timer.i8254 :dev.timer.rtc :dev.irq.lapic :dev.bus.isa)
  (:export
    ;; params.lisp
    #:+cpu-hz+ #:*ticks* #:*insns*
    ;; mem.lisp
    #:phys-read #:phys-write #:*a20-mask* #:*flash-ea* #:*flash-size* #:*opt-mem*
    ;; board.lisp
    #:board-reset #:*cpu*
    ;; cpu.lisp
    #:+cpu-go+ #:+cpu-stop+ #:cpu-run #:say-cpu
    ;; the options main.lisp declares
    #:*opt-bios* #:*opt-hd* #:*opt-hd-rw* #:*opt-cdrom* #:*opt-vgabios*))
