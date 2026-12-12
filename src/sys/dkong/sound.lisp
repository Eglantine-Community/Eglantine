;;;; sound.lisp - TKG4 Intel 8035 (MCS-48) sound MCU subsystem: ROM, BUS latch & 8-bit P1 DAC.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.dkong)

(defun dk-sound-power-on ()
  (mcs48-reset *mcu* #x3F) ; Intel 8035 has 64 B internal RAM
  (setq *mcu-insns* 0 *mcu-accum* 0 *sound-latch* 0 *dac-out* #x80)
  nil)

(defun dk-sound-latch (val)
  "latch sound command from Z80 into i8255 Port A and assert 8035 /INT"
  (declare (type u8 val))
  (setq *sound-latch* val)
  (ppi-set-in 0 val)
  (setf (mcs48-irq *mcu*) (if (/= val 0) 1 0))
  nil)

(defun dk-sound-advance (z80-cycles)
  "catch up Intel 8035 MCU at 400 kHz machine cycles relative to 3.072 MHz Z80"
  (declare (type u32 z80-cycles))
  (when (> *srom-size* 0)
    (setq *mcu-accum* (+ *mcu-accum* (* (the u64 z80-cycles) +mcu-hz+)))
    (let ((cpu *mcu*))
      (declare (type mcs48 cpu))
      (loop while (>= *mcu-accum* +cpu-hz+) do
        (let ((c0 (mcs48-cycles cpu)))
          (declare (type u64 c0))
          (mcs48-step cpu)
          (setq *mcu-insns* (wrap 64 (+ *mcu-insns* 1)))
          (let ((dt (max 1 (the u32 (- (mcs48-cycles cpu) c0)))))
            (declare (type u32 dt))
            (let ((cost (* (the u64 dt) +cpu-hz+)))
              (declare (type u64 cost))
              (if (>= *mcu-accum* cost)
                  (setq *mcu-accum* (- *mcu-accum* cost))
                  (setq *mcu-accum* 0))))))))
  nil)

;;; ---- MCS-48 Harvard Bus Callbacks (redefining src/isa/mcs48/bus.lisp) ---------------------------

(defun isa.mcs48::mcs48-rom-read8 (a)
  (declare (type u32 a))
  (if (> *srom-size* 0)
      (mem-read 8 (+ +srom+ (mod (logand a #xFFF) *srom-size*)))
      0))

(defun isa.mcs48::mcs48-xram-read8 (a)
  (declare (type u32 a) (ignore a))
  *sound-latch*)

(defun isa.mcs48::mcs48-xram-write8 (a v)
  (declare (type u32 a) (type u8 v) (ignore a v))
  nil)

(defun isa.mcs48::mcs48-io-read8 (port)
  (declare (type u8 port))
  (case port
    (0 *sound-latch*)
    (1 *dac-out*)
    (2 (mcs48-p2 *mcu*))
    (t #xFF)))

(defun isa.mcs48::mcs48-io-write8 (port v)
  (declare (type u8 port) (type u8 v))
  (when (= port 1)
    ;; Port 1 drives the 8-bit R-2R audio DAC
    (setq *dac-out* v))
  nil)
