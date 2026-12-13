;;;; package.lisp - the SYS.Q35 package: a PC as QEMU's q35 machine type models it.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The board (README.md): the memory map with RAM, the BIOS and PAM
;;;; (mem.lisp), the attach interface its devices declare themselves with
;;;; (attach.lisp), the chipset's PCI functions (chipset.lisp), the legacy
;;;; devices on LPC (legacy.lisp), the APICs and the HPET (apic.lisp),
;;;; fw_cfg's items (fwcfg.lisp), the i8042 stub (ps2.lisp), the decode
;;;; made from the declarations (board.lisp), the CPU's run loop (cpu.lisp).
;;;; The devices' models are src/dev's.

(defpackage :sys.q35
  (:use :cl :core :lib :isa.i386 :dev :dev.bus.pci :dev.irq.i8259 :dev.timer.i8254 :dev.timer.rtc :dev.io.uart :dev.misc.fwcfg :dev.irq.ioapic
        :dev.irq.lapic :dev.timer.hpet :dev.timer.acpipm :dev.bus.isa :dev.audio.opl :dev.audio.sb16 :dev.audio.gus)
  ;; the CPU: the system level's one (long.lisp), shared by the i386 and x86 guests
  (:import-from #:isa.i386 #:*cpu*)
  (:export
    ;; params.lisp
    #:+cpu-hz+ #:+ram-max-mib+ #:+bios-max+
    ;; mem.lisp
    #:*ram-size* #:*ram-top* #:*ram-high* #:ram-split #:ram-end #:q35-ram-top #:q35-phys-read #:q35-phys-write #:*a20-mask*
    ;; attach.lisp
    #:define-q35-pci #:define-q35-ports #:define-q35-mmio #:define-q35-reset #:define-q35-timer
    ;; board.lisp
    #:q35-isa-irq #:q35-gsi #:q35-reset #:*cpu* #:*ticks* #:*insns* #:*bios-ea* #:*bios-size*
    ;; cpu.lisp
    #:+cpu-go+ #:+cpu-stop+ #:+cpu-off+ #:cpu-run #:*cpu-stopped* #:*cpu-faulted* #:say-cpu
    ;; the options the machine's devices read (main.lisp sets them)
    #:*opt-bios* #:*opt-ovmf-code* #:*opt-ovmf-vars* #:*opt-mem*
    ;; the shorthands' (sata.lisp, stdvga.lisp: main.lisp declares them)
    #:*opt-hd* #:*opt-hd-rw* #:*opt-cdrom* #:*opt-vgabios*
    ;; the ISA cards (isa.lisp: main.lisp's -device)
    #:*opt-sb16* #:*opt-sbpro2* #:*opt-sbpro* #:*opt-sb2* #:*opt-sb1* #:*opt-sb-iobase* #:*opt-sb-irq* #:*opt-sb-dma*
    #:*opt-sb-dma16* #:*opt-sb-mpu* #:*opt-adlib* #:*opt-adlib-iobase* #:*opt-gus* #:*opt-gus-iobase* #:*opt-gus-irq*
    #:*opt-gus-dma* #:*opt-gus-ram*))
