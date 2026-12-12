;;;; dev.lisp - MSX1 hardware unit tests: slot banking, TMS9918A, AY-3-8910, i8255 PPI.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.msx1)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (say 0 "FAIL " name ": got " (hex got 8) " want " (hex want 8))))

(defun run-dev ()
  (setq *bios-size* 0 *cart-size* 0 *audio-on* 0)
  ;; Stage tiny AB-header cart (16 bytes)
  (let ((buf (stage-alloc 16)))
    (dotimes (i 16) (mem-write 8 (+ buf i) 0))
    (mem-write 8 (+ buf 0) #x41)
    (mem-write 8 (+ buf 1) #x42)
    (mem-write 8 (+ buf 2) #x10)
    (mem-write 8 (+ buf 3) #x40)
    (mem-write 8 (+ buf 4) #x5A)
    (chk "cart-rc" (cart-load-bytes buf 16) 0))
  (msx1-power-on 1)
  (chk "cart-entry" *cart-entry* #x4010)

  ;; 1. Primary slot banking via i8255 Port A (port A8h): Page 1 = Slot 1 (cart) vs Slot 3 (RAM)
  (chk "slot1-cart" (isa.z80::z80-bus-read8 #x4004) #x5A)
  (isa.z80::z80-io-write8 #xA8 #xFF) ; all 4 pages = Slot 3 (RAM)
  (isa.z80::z80-bus-write8 #x4004 #xA5)
  (chk "slot3-ram" (isa.z80::z80-bus-read8 #x4004) #xA5)
  (isa.z80::z80-io-write8 #xA8 #xF7) ; Page 1 back to Slot 1 (cart)
  (chk "slot1-back" (isa.z80::z80-bus-read8 #x4004) #x5A)

  ;; 2. Keyboard matrix via PPI Port C row select + Port B read
  (msx1-key-row-set 3 #xEE)
  (isa.z80::z80-io-write8 #xAA 3)
  (chk "kbd-row3" (isa.z80::z80-io-read8 #xA9) #xEE)

  ;; 3. AY-3-8910 joystick Port A read via port A2h
  (msx1-pad-set 0 #x0011) ; Up (bit 4) + Trigger A (bit 0) -> active-low bits 0 & 4 clear = EEh
  (isa.z80::z80-io-write8 #xA0 14)
  (chk "ay-joy0" (isa.z80::z80-io-read8 #xA2) #xEE)

  ;; 4. TMS9918A VBlank IRQ line through ports 98h/99h
  (isa.z80::z80-io-write8 #x99 #xE0)
  (isa.z80::z80-io-write8 #x99 #x81) ; R1 = E0h (display on + IE=1)
  (tms-vblank)
  (msx1-update-irq)
  (chk "vdp-irq-on" (z80-irq *cpu*) 1)
  (chk "vdp-stat" (logand (isa.z80::z80-io-read8 #x99) #x80) #x80)
  (chk "vdp-irq-off" (z80-irq *cpu*) 0)

  (say 0 "msx1_dev: " (udec *fails*) " failures"))

(run-dev)
