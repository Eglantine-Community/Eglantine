;;;; loop.lisp - Namco Z80 arcade board power-on reset, IM 2 VBlank IRQ & WSG frame loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.pacman)

(defun pac-power-on (&optional (clear-ram 1))
  (declare (type u8 clear-ram))
  (setq *cycles* 0 *insns* 0 *frames* 0 *pac-stop* 0 *frame-done* 0
        *scanline* 0 *line-cycles* 0)
  (when (= clear-ram 1)
    (dotimes (i #x400)
      (mem-write 8 (+ +vram+ i) 0)
      (mem-write 8 (+ +cram+ i) 0)
      (mem-write 8 (+ +ram+ i) 0)))
  (pac-mem-power-on)
  (pac-audio-power-on)
  (z80-reset *cpu*)
  (setf (z80-sp *cpu*) #x4FE0 (z80-ivec *cpu*) 0)
  nil)

(defun pac-advance-line ()
  (setq *scanline* (+ *scanline* 1))
  (when (= *scanline* 224)
    (pac-render-frame)
    (when (= *irq-en* 1)
      (setf (z80-ivec *cpu*) *irq-vec*
            (z80-irq *cpu*) 1)))
  (when (= *scanline* 228)
    (setf (z80-irq *cpu*) 0))
  (when (>= *scanline* +lines-per-frame+)
    (setq *scanline* 0
          *frames* (wrap 64 (+ *frames* 1))
          *frame-done* 1)
    (pac-frame))
  nil)

(defun pac-step (cpu)
  (declare (type z80 cpu))
  (let ((before (z80-cycles cpu)))
    (declare (type u64 before))
    (z80-step cpu)
    (let ((dt (wrap 32 (- (z80-cycles cpu) before))))
      (declare (type u32 dt))
      (setq *insns* (wrap 64 (+ *insns* 1))
            *cycles* (wrap 64 (+ *cycles* dt))
            *line-cycles* (wrap 16 (+ *line-cycles* dt)))
      (pac-audio-advance dt)
      (loop while (>= *line-cycles* +cycles-per-line+) do
        (setq *line-cycles* (- *line-cycles* +cycles-per-line+))
        (pac-advance-line))))
  nil)

(defun pac-run ()
  (let ((cpu *cpu*))
    (declare (type z80 cpu))
    (pac-pad-set 0 (logand (host-pad-state 0) #xFFFF))
    (run-until-frame-end (*pac-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (pac-step cpu)))
  nil)
