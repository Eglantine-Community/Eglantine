;;;; loop.lisp - Galaxian power-on reset, scanline VBlank NMI scheduler and frame loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.galaxian)

(defun gx-power-on (&optional (clear-ram 1))
  (declare (type u8 clear-ram))
  (setq *cycles* 0 *insns* 0 *frames* 0 *gx-stop* 0 *frame-done* 0
        *scanline* 0 *line-cycles* 0 *watchdog-kicks* 0)
  (when (= clear-ram 1)
    (dotimes (i #x800) (mem-write 8 (+ +wram+ i) 0))
    (dotimes (i #x400) (mem-write 8 (+ +vram+ i) 0))
    (dotimes (i #x100) (mem-write 8 (+ +objram+ i) 0)))
  (gx-video-reset)
  (gx-audio-power-on)
  (z80-reset *cpu*)
  nil)

(defun gx-advance (dt)
  (declare (type u32 dt))
  (setq *cycles* (wrap 64 (+ *cycles* dt))
        *line-cycles* (+ *line-cycles* dt))
  (gx-audio-advance dt)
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
      (gx-frame)))
  nil)

(defun gx-step (cpu)
  (declare (type z80 cpu))
  (let ((c0 (z80-cycles cpu)))
    (declare (type u64 c0))
    (z80-step cpu)
    (setq *insns* (wrap 64 (+ *insns* 1)))
    (let ((dt (max 4 (the u32 (- (z80-cycles cpu) c0)))))
      (declare (type u32 dt))
      (gx-advance dt)))
  nil)

(defun gx-run ()
  (let ((cpu *cpu*))
    (declare (type z80 cpu))
    (run-until-frame-end (*gx-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (progn
          (gx-step cpu)
          (when (/= (z80-exc cpu) 0)
            (say 0 "run: the Z80 stopped at $" (hex (z80-pc cpu) 4) ": opcode $" (hex (z80-refused cpu) 2))
            (setq *gx-stop* 2)
            (return)))))
  nil)
