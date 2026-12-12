;;;; loop.lisp - TRS-80 Color Computer power-on reset, FS VSync IRQ & DAC loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.coco)

(defun coco-power-on (&optional (clear-ram 1))
  (declare (type u8 clear-ram))
  (setq *cycles* 0 *insns* 0 *frames* 0 *coco-stop* 0 *frame-done* 0
        *scanline* 0 *line-cycles* 0
        *sam-vbase* #x0400 *sam-vmode* 0 *sam-allram* 1 *vdg-ctrl* 0)
  (when (= clear-ram 1)
    (dotimes (i #x10000) (mem-write 8 (+ +ram+ i) 0)))
  (pia-reset *pia0*)
  (pia-reset *pia1*)
  (pia-set-in-a *pia0* #xFF)
  (pia-set-in-b *pia0* #xFF)
  (coco-audio-power-on)
  ;; Install default MC6809 vectors in RAM when booting .BIN (reset -> *entry-addr*, IRQ -> FEF0h RTI)
  (mem-write 8 (+ +ram+ #xFEF0) #x3B) ; default RTI
  (mem-write 8 (+ +ram+ #xFFF8) #xFE) (mem-write 8 (+ +ram+ #xFFF9) #xF0)
  (mem-write 8 (+ +ram+ #xFFFE) (logand (ash *entry-addr* -8) #xFF))
  (mem-write 8 (+ +ram+ #xFFFF) (logand *entry-addr* #xFF))
  (m6809-reset *cpu*)
  nil)

(defun coco-advance (dt)
  (declare (type u32 dt))
  (setq *cycles* (wrap 64 (+ *cycles* dt))
        *line-cycles* (+ *line-cycles* dt))
  (coco-audio-advance dt)
  (loop while (>= *line-cycles* +cycles-per-line+) do
    (setq *line-cycles* (- *line-cycles* +cycles-per-line+)
          *scanline* (+ *scanline* 1))
    ;; Scanline 192: MC6847 Field Sync (FS) falling edge -> PIA0 CB1 IRQ
    (when (= *scanline* 192)
      (pia-cb1-edge *pia0* 1)
      (pia-cb1-edge *pia0* 0)
      (coco-update-irqs))
    (when (>= *scanline* +lines-per-frame+)
      (setq *scanline* 0
            *frames* (wrap 64 (+ *frames* 1))
            *frame-done* 1)
      (coco-frame)))
  nil)

(defun coco-step (cpu)
  (declare (type m6809 cpu))
  (let ((c0 (m6809-cycles cpu)))
    (declare (type u64 c0))
    (m6809-step cpu)
    (setq *insns* (wrap 64 (+ *insns* 1)))
    (let ((dt (the u32 (- (m6809-cycles cpu) c0))))
      (declare (type u32 dt))
      (when (> dt 0) (coco-advance dt))))
  nil)

(defun coco-run ()
  (let ((cpu *cpu*))
    (declare (type m6809 cpu))
    (run-until-frame-end (*coco-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (progn
          (coco-step cpu)
          (when (/= (m6809-exc cpu) 0)
            (say 0 "run: the 6809 stopped at $" (hex (m6809-pc cpu) 4) ": opcode $" (hex (m6809-refused cpu) 2))
            (setq *coco-stop* 2)
            (return)))))
  nil)
