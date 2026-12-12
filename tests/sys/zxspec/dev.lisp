;;;; dev.lisp - ZX Spectrum 48K hardware unit tests: ROM/RAM, ULA, keyboard matrix, Kempston.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.zxspec)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (say 0 "FAIL " name ": got " (hex got 8) " want " (hex want 8))))

(defun run-dev ()
  (setq *rom-size* 0 *sna-loaded* 0 *audio-on* 0)
  (zx-power-on 1)

  ;; 1. ROM write-protection vs 48 KiB RAM read/write
  (let ((orig (isa.z80::z80-bus-read8 #x0000)))
    (isa.z80::z80-bus-write8 #x0000 #xAA)
    (chk "rom-ro" (isa.z80::z80-bus-read8 #x0000) orig))
  (isa.z80::z80-bus-write8 #x8000 #x5A)
  (chk "ram-rw" (isa.z80::z80-bus-read8 #x8000) #x5A)

  ;; 2. Port FEh border & EAR write + 8x5 keyboard half-row scan
  (isa.z80::z80-io-write8 #x00FE #x12) ; border=2 (red), EAR=1
  (chk "border" *ula-border* 2)
  (chk "ear" *ula-ear* 1)
  (zx-key-row-set 0 #x1E) ; row 0 (A8=0 -> port FEFEh), bit 0 pressed
  (chk "kbd-r0" (logand (isa.z80::z80-io-read8 #xFEFE) #x1F) #x1E)
  (chk "kbd-r1" (logand (isa.z80::z80-io-read8 #xFDFE) #x1F) #x1F)

  ;; 3. Kempston joystick (port 1Fh)
  (zx-kempston-set #x0091) ; Fire (0) + Up (4) + Right (7) -> 0x19
  (chk "kempston" (isa.z80::z80-io-read8 #x001F) #x19)

  ;; 4. Non-linear bitmap + bright attribute rendering (scanline 64 -> paper y=0 -> screen y=24)
  (isa.z80::z80-bus-write8 #x4000 #x80) ; leftmost pixel set
  (isa.z80::z80-bus-write8 #x5800 #x4E) ; bright yellow(6) ink on bright blue(1) paper
  (ula-render-line 64)
  (chk "ula-border" (screen-pixel 0 24) #xD70000) ; normal red border
  (chk "ula-ink" (screen-pixel 32 24) #xFFFF00)   ; bright yellow ink
  (chk "ula-paper" (screen-pixel 33 24) #x0000FF) ; bright blue paper

  (say 0 "zxspec_dev: " (udec *fails*) " failures"))

(run-dev)
