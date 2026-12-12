;;;; loop.lisp - Odyssey 2 power-on reset, VDC VBlank/T1 scheduler and frame loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.odyssey2)

(defun o2-power-on (&optional (clear-ram 1))
  (declare (type u8 clear-ram))
  (setq *cycles* 0 *insns* 0 *frames* 0 *o2-stop* 0 *frame-done* 0
        *scanline* 0 *line-cycles* 0 *rom-bank* 0 *p1-latch* #xFF *p2-latch* #xFF)
  (when (= clear-ram 1)
    (dotimes (i 128) (mem-write 8 (+ +xram+ i) 0)))
  (o2-vdc-reset)
  (o2-audio-power-on)
  (mcs48-reset *cpu* #x3F) ; Intel 8048 has 64 B internal RAM
  nil)

(defun o2-advance (dt)
  (declare (type u32 dt))
  (setq *cycles* (wrap 64 (+ *cycles* dt))
        *line-cycles* (+ *line-cycles* dt))
  (o2-audio-advance dt)
  (loop while (>= *line-cycles* +cycles-per-line+) do
    (setq *line-cycles* (- *line-cycles* +cycles-per-line+)
          *scanline* (+ *scanline* 1))
    ;; Scanline 200: start of VBlank -> assert status bit 3, T1 and 8048 /INT
    (when (= *scanline* 200)
      (setq *vdc-status* (logior *vdc-status* #x08))
      (mcs48-set-t1 *cpu* 1)
      (setf (mcs48-irq *cpu*) 1))
    ;; Clear /INT pulse after 1 scanline
    (when (= *scanline* 201)
      (setf (mcs48-irq *cpu*) 0))
    (when (>= *scanline* +lines-per-frame+)
      (setq *scanline* 0
            *vdc-status* (logand *vdc-status* #xF7)
            *frames* (wrap 64 (+ *frames* 1))
            *frame-done* 1)
      (mcs48-set-t1 *cpu* 0)
      (o2-frame)))
  nil)

(defun o2-step (cpu)
  (declare (type mcs48 cpu))
  (let ((c0 (mcs48-cycles cpu)))
    (declare (type u64 c0))
    (mcs48-step cpu)
    (setq *insns* (wrap 64 (+ *insns* 1)))
    (let ((dt (max 1 (the u32 (- (mcs48-cycles cpu) c0)))))
      (declare (type u32 dt))
      (o2-advance dt)))
  nil)

(defun o2-run ()
  (let ((cpu *cpu*))
    (declare (type mcs48 cpu))
    (run-until-frame-end (*o2-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (progn
          (o2-step cpu)
          (when (/= (mcs48-exc cpu) 0)
            (say 0 "run: the 8048 stopped at $" (hex (mcs48-pc cpu) 3) ": opcode $" (hex (mcs48-refused cpu) 2))
            (setq *o2-stop* 2)
            (return)))))
  nil)
