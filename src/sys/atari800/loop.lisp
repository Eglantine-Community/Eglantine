;;;; loop.lisp - Atari 800 power-on reset, cycle-accurate POKEY/ANTIC/VBI loop, and frame loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.atari800)

(defun a8-tick-cycle ()
  "advance POKEY audio/timers and ANTIC NTSC scanline/VBI by one 1.79 MHz cycle"
  (setq *cycles* (wrap 64 (+ *cycles* 1))
        *line-cycles* (+ *line-cycles* 1))
  (a8-audio-tick)
  (a8-update-irq)
  (when (>= *line-cycles* +cycles-per-line+)
    (setq *line-cycles* (- *line-cycles* +cycles-per-line+)
          *scanline* (+ *scanline* 1))
    ;; Scanline 248: VBI (Vertical Blank Interrupt) NMI if NMIEN bit 6 set
    (when (= *scanline* 248)
      (antic-render-frame)
      (setq *antic-nmist* (logior (logand *antic-nmist* #x3F) #x40))
      (when (logbitp 6 *antic-nmien*)
        (setf (m6502-nmi *cpu*) 1)))
    (when (= *scanline* 249)
      (setf (m6502-nmi *cpu*) 0))
    (when (>= *scanline* +lines-per-frame+)
      (setq *scanline* 0
            *frames* (wrap 64 (+ *frames* 1))
            *frame-done* 1)
      (a8-frame)))
  nil)

(defun a8-power-on (&optional (clear-ram 1))
  (declare (type u8 clear-ram))
  (setq *cycles* 0 *insns* 0 *frames* 0 *a8-stop* 0 *frame-done* 0
        *scanline* 0 *line-cycles* 0)
  (when (= clear-ram 1)
    (dotimes (i #x10000) (mem-write 8 (+ +ram+ i) 0)))
  (antic-reset)
  (pia-reset *pia*)
  (pia-set-in-a *pia* #xFF)
  (pia-set-in-b *pia* #xFF)
  (a8-audio-power-on)
  (let ((cpu *cpu*))
    (declare (type m6502 cpu))
    (m6502-init-cpu cpu)
    (if (> *os-size* 0)
        (let ((vec (logior (a8-peek8 #xFFFC) (ash (a8-peek8 #xFFFD) 8))))
          (declare (type u16 vec))
          (setf (m6502-pc cpu) vec (m6502-npc cpu) vec))
        (progn
          (mem-write 8 (+ +ram+ #xFFF0) #x40) ; default RTI
          (mem-write 8 (+ +ram+ #xFFFA) #xF0) (mem-write 8 (+ +ram+ #xFFFB) #xFF)
          (mem-write 8 (+ +ram+ #xFFFC) (logand *entry-addr* #xFF))
          (mem-write 8 (+ +ram+ #xFFFD) (ash *entry-addr* -8))
          (mem-write 8 (+ +ram+ #xFFFE) #xF0) (mem-write 8 (+ +ram+ #xFFFF) #xFF)
          (setf (m6502-pc cpu) *entry-addr* (m6502-npc cpu) *entry-addr*))))
  nil)

(defun a8-step (cpu)
  (declare (type m6502 cpu))
  (isa.m6502::mos6502-step cpu)
  (setq *insns* (wrap 64 (+ *insns* 1)))
  nil)

(defun a8-run ()
  (let ((cpu *cpu*))
    (declare (type m6502 cpu))
    (run-until-frame-end (*a8-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
      (m6502-step-or-fault cpu (a8-step cpu) *a8-stop*)))
  nil)
