;;;; loop.lisp - Sega Master System power-on reset and NTSC scanline / VDP IRQ frame loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.sms)

(defun sms-power-on (&optional (clear-ram 1))
  (declare (type u8 clear-ram))
  (setq *cycles* 0 *insns* 0 *frames* 0 *sms-stop* 0 *frame-done* 0
        *scanline* 0 *line-cycles* 0)
  (when (= clear-ram 1)
    (dotimes (i #x2000) (mem-write 8 (+ +ram+ i) 0))
    (dotimes (i #x8000) (mem-write 8 (+ +sram+ i) 0)))
  (sms-mem-power-on)
  (vdp-reset)
  (sms-audio-power-on)
  (z80-reset *cpu*)
  (setf (z80-sp *cpu*) #xDFF0)
  nil)

(defun sms-advance-line ()
  "render current scanline, step VDP line counter / VBlank IRQ, wrap frame at line 262"
  (when (< *scanline* +screen-h+)
    (vdp-render-line *scanline*))
  ;; Line interrupt counter decrements on lines 0..192, reloads on lines > 192
  (if (<= *scanline* +screen-h+)
      (if (= *vdp-line-cnt* 0)
          (progn
            (setq *vdp-line-cnt* (aref *vdp-regs* 10)
                  *vdp-line-irq* 1)
            (sms-update-irq))
          (setq *vdp-line-cnt* (- *vdp-line-cnt* 1)))
      (setq *vdp-line-cnt* (aref *vdp-regs* 10)))
  (setq *scanline* (+ *scanline* 1))
  (when (= *scanline* +screen-h+)
    (setq *vdp-status* (logior *vdp-status* #x80))
    (sms-update-irq))
  (when (>= *scanline* +lines-per-frame+)
    (setq *scanline* 0
          *frames* (wrap 64 (+ *frames* 1))
          *frame-done* 1)
    (sms-frame))
  nil)

(defun sms-step (cpu)
  (declare (type z80 cpu))
  (let ((before (z80-cycles cpu)))
    (declare (type u64 before))
    (z80-step cpu)
    (let ((dt (wrap 32 (- (z80-cycles cpu) before))))
      (declare (type u32 dt))
      (setq *insns* (wrap 64 (+ *insns* 1))
            *cycles* (wrap 64 (+ *cycles* dt))
            *line-cycles* (wrap 16 (+ *line-cycles* dt)))
      (sms-audio-advance dt)
      (loop while (>= *line-cycles* +cycles-per-line+) do
        (setq *line-cycles* (- *line-cycles* +cycles-per-line+))
        (sms-advance-line))))
  nil)

(defun sms-run ()
  (let ((cpu *cpu*))
    (declare (type z80 cpu))
    (sms-pad-set 0 (logand (host-pad-state 0) #xFFFF))
    (sms-pad-set 1 (logand (host-pad-state 1) #xFFFF))
    (run-until-frame-end (*sms-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (sms-step cpu)))
  nil)
