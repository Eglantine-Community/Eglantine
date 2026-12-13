;;;; loop.lisp - Williams 6809 power-on reset, scanline/PIA IRQ scheduler, and frame loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.williams)

(defun wms-power-on (&optional (clear-ram 1))
  (declare (type u8 clear-ram))
  (setq *cycles* 0 *insns* 0 *frames* 0 *wms-stop* 0 *frame-done* 0
        *scanline* 0 *line-cycles* 0 *rom-bank* 0
        *watchdog-kicks* 0 *blit-count* 0 *sound-cmd* 0)
  (when (= clear-ram 1)
    (dotimes (i #xC000) (mem-write 8 (+ +ram+ i) 0)))
  (wms-video-reset)
  (pia-reset *pia0*)
  (pia-reset *pia1*)
  (pia-set-in-a *pia0* 0)
  (pia-set-in-a *pia1* 0)
  (pia-set-in-b *pia1* 0)
  (wms-audio-power-on)
  (m6809-reset *cpu*)
  nil)

(defun wms-advance (dt)
  "advance scanline counter, PIA0 VBlank/4ms IRQs, and sound synthesizer by DT 1 MHz cycles"
  (declare (type u32 dt))
  (setq *cycles* (wrap 64 (+ *cycles* dt))
        *line-cycles* (+ *line-cycles* dt))
  (wms-audio-advance dt)
  (loop while (>= *line-cycles* +cycles-per-line+) do
    (setq *line-cycles* (- *line-cycles* +cycles-per-line+)
          *scanline* (+ *scanline* 1))
    ;; Scanline 240: COUNT240 rising edge on PIA0 CB1 (VBlank IRQ)
    (when (= *scanline* 240)
      (pia-cb1-edge *pia0* 0)
      (pia-cb1-edge *pia0* 1)
      (wms-update-irq))
    ;; 4 ms (every 64 scanlines): VA11 edge on PIA0 CA1
    (when (= (logand *scanline* #x3F) 0)
      (pia-ca1-edge *pia0* 0)
      (pia-ca1-edge *pia0* 1)
      (wms-update-irq))
    (when (>= *scanline* +lines-per-frame+)
      (setq *scanline* 0
            *frames* (wrap 64 (+ *frames* 1))
            *frame-done* 1)
      (wms-frame)))
  nil)

(defun wms-step (cpu)
  (declare (type m6809 cpu))
  (let ((dt (m6809-step-dt cpu)))
    (declare (type u32 dt))
    (setq *insns* (wrap 64 (+ *insns* 1)))
    (when (> dt 0) (wms-advance dt)))
  nil)

(defun wms-run ()
  (let ((cpu *cpu*))
    (declare (type m6809 cpu))
    (run-until-frame-end (*wms-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (m6809-step-or-fault cpu (wms-step cpu) *wms-stop*)))
  nil)
