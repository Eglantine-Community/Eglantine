;;;; loop.lisp - TKG4 power-on reset, dual-CPU (Z80 + 8035) scanline scheduler and frame loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.dkong)

(defun dk-power-on (&optional (clear-ram 1))
  (declare (type u8 clear-ram))
  (setq *cycles* 0 *insns* 0 *frames* 0 *dk-stop* 0 *frame-done* 0
        *scanline* 0 *line-cycles* 0)
  (when (= clear-ram 1)
    (dotimes (i #x1000) (mem-write 8 (+ +wram+ i) 0))
    (dotimes (i #x0400) (mem-write 8 (+ +oam+ i) 0))
    (dotimes (i #x0400) (mem-write 8 (+ +vram+ i) 0)))
  (ppi-reset)
  (dk-video-reset)
  (dk-audio-power-on)
  (dk-sound-power-on)
  (z80-reset *cpu*)
  nil)

(defun dk-advance (dt)
  (declare (type u32 dt))
  (setq *cycles* (wrap 64 (+ *cycles* dt))
        *line-cycles* (+ *line-cycles* dt))
  (dk-sound-advance dt)
  (dk-audio-advance dt)
  (loop while (>= *line-cycles* +cycles-per-line+) do
    (setq *line-cycles* (- *line-cycles* +cycles-per-line+)
          *scanline* (+ *scanline* 1))
    (when (and (= *scanline* 240) (= *nmi-en* 1))
      (setf (z80-nmi *cpu*) 1))
    (when (= *scanline* 241)
      (setf (z80-nmi *cpu*) 0))
    (when (>= *scanline* +lines-per-frame+)
      (setq *scanline* 0
            *frames* (wrap 64 (+ *frames* 1))
            *frame-done* 1)
      (dk-frame)))
  nil)

(defun dk-step (cpu)
  (declare (type z80 cpu))
  (let ((dt (z80-step-dt cpu 4)))
    (declare (type u32 dt))
    (setq *insns* (wrap 64 (+ *insns* 1)))
    (dk-advance dt))
  nil)

(defun dk-run ()
  (let ((cpu *cpu*))
    (declare (type z80 cpu))
    (run-until-frame-end (*dk-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (z80-step-or-fault cpu (dk-step cpu) *dk-stop*)))
  nil)
