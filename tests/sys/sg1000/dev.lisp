;;;; dev.lisp - SG-1000 hardware unit tests: mirrored RAM, TMS9918A, SN76489, i8255 joysticks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.sg1000)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (say 0 "FAIL " name ": got " (hex got 8) " want " (hex want 8))))

(defun run-dev ()
  (setq *cart-size* 0 *audio-on* 0)
  (let ((buf (stage-alloc 16)))
    (dotimes (i 16) (mem-write 8 (+ buf i) #x00))
    (mem-write 8 (+ buf 0) #xA5)
    (chk "cart-rc" (cart-load-bytes buf 16) 0))
  (sg1000-power-on 1)

  ;; 1. Cartridge read & 1 KiB mirrored RAM (C000h == C400h == FC00h)
  (chk "cart-read" (isa.z80::z80-bus-read8 #x0000) #xA5)
  (isa.z80::z80-bus-write8 #xC012 #x77)
  (chk "ram-mirror1" (isa.z80::z80-bus-read8 #xC412) #x77)
  (chk "ram-mirror2" (isa.z80::z80-bus-read8 #xFC12) #x77)

  ;; 2. i8255 joystick ports DCh/DDh (active-low)
  (sg1000-pad-set 0 #x0011) ; P1 Up (bit 4) + B1 (bit 0) -> Port A bits 0 & 4 clear = EEh
  (chk "joy-p1" (isa.z80::z80-io-read8 #xDC) #xEE)

  ;; 3. TMS9918A VBlank IRQ line through ports BEh/BFh
  (isa.z80::z80-io-write8 #xBF #xE0)
  (isa.z80::z80-io-write8 #xBF #x81)
  (tms-vblank)
  (sg1000-update-irq)
  (chk "vdp-irq-on" (z80-irq *cpu*) 1)
  (chk "vdp-stat" (logand (isa.z80::z80-io-read8 #xBF) #x80) #x80)
  (chk "vdp-irq-off" (z80-irq *cpu*) 0)

  ;; 4. SN76489 tone output via port 7Fh
  (isa.z80::z80-io-write8 #x7F #x82)
  (isa.z80::z80-io-write8 #x7F #x00)
  (isa.z80::z80-io-write8 #x7F #x90)
  (sn-step) (sn-step)
  (chk "sn-nz" (if (/= (sn-sample) 0) 1 0) 1)

  (say 0 "sg1000_dev: " (udec *fails*) " failures"))

(run-dev)
