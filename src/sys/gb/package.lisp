;;;; package.lisp - the SYS.GB package: the Game Boy's hardware around its GBSM83 CPU.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.gb
  (:use :cl :core :lib :isa.gbsm83 :dev.audio.psg)
  (:export
    ;; the clock, the interrupts and the run's counters (sched.lisp)
    #:*dots* #:*insns* #:*frames* #:*frame-limit* #:*insn-limit* #:*gb-stop* #:*frame-done* #:*if* #:*ie*
    #:*cgb* #:*double* #:irq-request #:gb-clock-usec #:+irq-vblank+ #:+irq-stat+ #:+irq-timer+ #:+irq-serial+
    #:+irq-joypad+
    ;; the cartridge (cart.lisp)
    #:cart-load #:cart-say #:*cart-mbc* #:*cart-rom-size* #:*cart-ram-size* #:*cart-battery* #:*cart-rtc*
    #:*saves* #:cart-save #:*cart-name* #:*cart-name-len*
    ;; the devices (timer.lisp, joypad.lisp, serial.lisp, ppu.lisp, dma.lisp, apu.lisp)
    #:*sys* #:*tima* #:*tma* #:*tac* #:timer-tick #:div-write #:tac-write #:tima-write #:tma-write
    #:*pad* #:joyp-read #:joyp-write #:pad-set
    #:*sb* #:*sc* #:serial-tick #:sc-write #:*serial-out* #:*serial-fd*
    #:*lcdc* #:*stat* #:*scy* #:*scx* #:*ly* #:*lyc* #:*bgp* #:*obp0* #:*obp1* #:*wy* #:*wx* #:*ppu-mode*
    #:*ppu-dot* #:*mode3-len* #:ppu-tick #:lcdc-write #:stat-write #:lyc-write #:*vram* #:*oam* #:*screen*
    #:*dma-active* #:dma-write #:dma-tick
    #:apu-read #:apu-write #:apu-div-event #:apu-tick #:apu-power-on #:*audio-on*
    ;; the memory map (mem.lisp) and the start (boot.lisp)
    #:gb-read8 #:gb-write8 #:gb-peek8 #:gb-mcycle #:*wram* #:*hram* #:gb-power-on #:boot-io
    ;; the CPU, its bus and the run loop (bus.lisp, loop.lisp)
    #:*cpu* #:gb-run #:gb-cpu-start #:*boot-on* #:*boot-size*
    ;; the picture (present.lisp)
    #:gb-frame-hash #:*hash-every* #:gb-show #:shade-rgb #:screen-pixel #:+screen-size+))
