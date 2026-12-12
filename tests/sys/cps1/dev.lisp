;;;; dev.lisp - CPS-1 hardware unit tests: CPS-A/B, multiplier, palette, JAMMA, sound latch.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cps1)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (say 0 "FAIL " name ": got " (hex got 8) " want " (hex want 8))))

(defun run-dev ()
  (setq *prom-size* 0 *srom-size* 0 *gfx-size* 0 *adpcm-size* 0 *audio-on* 0)
  (cps1-power-on)

  ;; 1. 68000 Work RAM big-endian read/write at FF0000h
  (cps-write16 #xFF0010 #xBEEF)
  (chk "wram-w16" (cps-read16 #xFF0010) #xBEEF)
  (chk "wram-hi" (cps-read8 #xFF0010) #xBE)
  (chk "wram-lo" (cps-read8 #xFF0011) #xEF)

  ;; 2. CPS-B hardware 16x16 unsigned multiplier (80016Ah * 80016Ch -> 80016Eh:800170h)
  (cps-write16 #x80016A 1000)
  (cps-write16 #x80016C 2000)
  (let ((prod (logior (ash (cps-read16 #x80016E) 16) (cps-read16 #x800170))))
    (chk "cpsb-mul" prod 2000000))

  ;; 3. JAMMA P1 input active-low mapping (800000h low byte)
  (cps-pad-set 0 #x0011) ; Up (bit 4->3) + B1 (bit 0->4) -> bits 3 & 4 clear = E7h
  (chk "jamma-p1" (logand (cps-read16 #x800000) #xFF) #xE7)

  ;; 4. 68000-to-Z80 sound command latch (800180h -> Z80 F008h)
  (cps-write16 #x800180 #x0042)
  (chk "snd-latch" (isa.z80::z80-bus-read8 #xF008) #x42)

  ;; 5. Palette decoding (bright=15, R=15, G=0, B=0 -> F80000h..FF0000h)
  (cps-write16 #x80010A #x0080) ; palette base = 08000h
  (cps-write16 #x908000 #xFF00)
  (chk "pal-red" (if (> (cps-pal-rgb #x8000 0 0) #xE00000) 1 0) 1)

  (say 0 "cps1_dev: " (udec *fails*) " failures"))

(run-dev)
