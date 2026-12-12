;;;; dev.lisp - ColecoVision hardware unit tests: mirrored RAM, controller mux, VBlank NMI, SN76489.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.coleco)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (say 0 "FAIL " name ": got " (hex got 8) " want " (hex want 8))))

(defun run-dev ()
  (setq *bios-size* 0 *cart-size* 0 *audio-on* 0)
  (let ((buf (stage-alloc 16)))
    (dotimes (i 16) (mem-write 8 (+ buf i) 0))
    (mem-write 8 (+ buf 0) #x55)
    (mem-write 8 (+ buf 1) #xAA)
    (mem-write 8 (+ buf #x0A) #x30)
    (mem-write 8 (+ buf #x0B) #x80)
    (chk "cart-rc" (cart-load-bytes buf 16) 0))
  (coleco-power-on 1)
  (chk "cart-entry" *cart-entry* #x8030)

  ;; 1. 1 KiB Work RAM mirrored across 6000h-7FFFh
  (isa.z80::z80-bus-write8 #x6123 #xAB)
  (chk "ram-mirror1" (isa.z80::z80-bus-read8 #x6523) #xAB)
  (chk "ram-mirror2" (isa.z80::z80-bus-read8 #x7D23) #xAB)

  ;; 2. Dual-mode controller mux: C0h joystick vs 80h keypad
  (coleco-pad-set 0 #x0011) ; Up (bit 4 -> bit 0 clear) + Fire L (bit 0 -> bit 6 clear) = BEh
  (coleco-keypad-set 0 5)
  (isa.z80::z80-io-write8 #xC0 0)
  (chk "ctrl-joy" (isa.z80::z80-io-read8 #xFC) #xBE)
  (isa.z80::z80-io-write8 #x80 0)
  (chk "ctrl-key" (logand (isa.z80::z80-io-read8 #xFC) #x0F) 5)

  ;; 3. TMS9918A VBlank wired directly to Z80 NMI
  (isa.z80::z80-io-write8 #xBF #xE0)
  (isa.z80::z80-io-write8 #xBF #x81) ; R1 = E0h (disp on + IE=1)
  (tms-vblank)
  (coleco-update-nmi)
  (chk "nmi-on" (z80-nmi *cpu*) 1)
  (chk "vdp-stat" (logand (isa.z80::z80-io-read8 #xBF) #x80) #x80)
  (chk "nmi-off" (z80-nmi *cpu*) 0)

  ;; 4. SN76489 PSG write via port FFh
  (isa.z80::z80-io-write8 #xFF #x84)
  (isa.z80::z80-io-write8 #xFF #x02)
  (isa.z80::z80-io-write8 #xFF #x90)
  (chk "sn-sample" (sn-sample) 2048)

  (say 0 "coleco_dev: " (udec *fails*) " failures"))

(run-dev)
