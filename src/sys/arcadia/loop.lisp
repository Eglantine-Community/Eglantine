;;;; loop.lisp - Arcadia 2001 power-on reset, UVI VBlank/VRLE scheduler and frame loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.arcadia)

(defun arc-power-on (&optional (clear-ram 1))
  (declare (type u8 clear-ram))
  (setq *cycles* 0 *insns* 0 *frames* 0 *arc-stop* 0 *frame-done* 0
        *scanline* 0 *line-cycles* 0 *vblank-flag* 0 *flag-out* 0
        *pad1* 0 *pad2* 0)
  (when (= clear-ram 1)
    (dotimes (i #x300) (mem-write 8 (+ +uvi-ram+ i) 0)))
  (arc-uvi-reset)
  (arc-audio-power-on)
  (s2650-reset *cpu*)
  nil)

(defun arc-advance (dt)
  (declare (type u32 dt))
  (setq *cycles* (wrap 64 (+ *cycles* dt))
        *line-cycles* (+ *line-cycles* dt))
  (arc-audio-advance dt)
  (loop while (>= *line-cycles* +cycles-per-line+) do
    (setq *line-cycles* (- *line-cycles* +cycles-per-line+)
          *scanline* (+ *scanline* 1))
    ;; Scanline 208: start of VBlank -> assert Sense & optional VRLE IRQ at vector 0003h
    (when (= *scanline* +screen-h+)
      (setq *vblank-flag* 1)
      (when (/= (logand (mem-read 8 (+ +uvi-ram+ #xFD)) 1) 0)
        (s2650-raise-irq *cpu* #x03)))
    (when (>= *scanline* +lines-per-frame+)
      (setq *scanline* 0
            *vblank-flag* 0
            *frames* (wrap 64 (+ *frames* 1))
            *frame-done* 1)
      (arc-frame)))
  nil)

(defun arc-step (cpu)
  (declare (type s2650 cpu))
  (let ((dt (s2650-step cpu)))
    (declare (type u32 dt))
    (setq *insns* (wrap 64 (+ *insns* 1)))
    (arc-advance (max 1 dt)))
  nil)

(defun arc-run ()
  (let ((cpu *cpu*))
    (declare (type s2650 cpu))
    (run-until-frame-end (*arc-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (progn
          (arc-step cpu)
          (when (/= (s2650-exc cpu) 0)
            (say 0 "run: the Signetics 2650 stopped at $" (hex (s2650-pc cpu) 4))
            (setq *arc-stop* 2)
            (return)))))
  nil)
