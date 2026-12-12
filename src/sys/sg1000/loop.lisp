;;;; loop.lisp - SG-1000 power-on reset and NTSC scanline / VBlank IRQ run loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.sg1000)

(defun sg1000-power-on (&optional (clear-ram 1))
  "reset Z80, TMS9918A, SN76489 and i8255 PPI"
  (declare (type u8 clear-ram))
  (setq *cycles* 0 *insns* 0 *frames* 0 *sg-stop* 0 *frame-done* 0
        *scanline* 0 *line-cycles* 0)
  (when (= clear-ram 1)
    (dotimes (i #x400) (mem-write 8 (+ +ram+ i) 0)))
  (tms-reset)
  (ppi-reset)
  (sg1000-audio-power-on)
  (sg1000-io-power-on)
  (z80-reset *cpu*)
  (setf (z80-sp *cpu*) #xC3F0)
  nil)

(defun sg1000-advance-line ()
  (when (< *scanline* +screen-h+)
    (tms-render-line *scanline*))
  (setq *scanline* (+ *scanline* 1))
  (when (= *scanline* +screen-h+)
    (tms-vblank)
    (sg1000-update-irq))
  (when (>= *scanline* +lines-per-frame+)
    (setq *scanline* 0
          *frames* (wrap 64 (+ *frames* 1))
          *frame-done* 1)
    (sg1000-frame))
  nil)

(defun sg1000-step (cpu)
  (declare (type z80 cpu))
  (let ((before (z80-cycles cpu)))
    (declare (type u64 before))
    (z80-step cpu)
    (let ((dt (wrap 32 (- (z80-cycles cpu) before))))
      (declare (type u32 dt))
      (setq *insns* (wrap 64 (+ *insns* 1))
            *cycles* (wrap 64 (+ *cycles* dt))
            *line-cycles* (wrap 16 (+ *line-cycles* dt)))
      (sg1000-audio-advance dt)
      (loop while (>= *line-cycles* +cycles-per-line+) do
        (setq *line-cycles* (- *line-cycles* +cycles-per-line+))
        (sg1000-advance-line))))
  nil)

(defun sg1000-run ()
  (let ((cpu *cpu*))
    (declare (type z80 cpu))
    (sg1000-pad-set 0 (logand (host-pad-state 0) #xFFFF))
    (sg1000-pad-set 1 (logand (host-pad-state 1) #xFFFF))
    (run-until-frame-end (*sg-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (sg1000-step cpu)))
  nil)
