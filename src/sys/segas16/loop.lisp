;;;; loop.lisp - Sega System 16B power-on reset and deterministic dual-CPU frame loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.segas16)

(defun s16-line-event ()
  (setq *vline* (+ *vline* 1))
  (when (= *vline* 224)
    (z80-catch-up)
    (s16-render-frame)
    ;; Level 4 VBlank IRQ on 68000
    (setf (m68k-irq *cpu*) 4))
  (when (>= *vline* +lines-per-frame+)
    (z80-catch-up)
    (setq *vline* 0
          *frames* (wrap 64 (+ *frames* 1))
          *frame-done* 1)
    (s16-frame))
  (sched-in +ev-line+ +line-clocks+)
  nil)

(defun s16-power-on ()
  "reset 68000, Z80, YM2151, Tile/Sprite/Palette RAM and event scheduler"
  (setq *now* 0 *insns* 0 *z80-insns* 0 *frames* 0 *s16-stop* 0 *frame-done* 0 *vline* 0)
  (sched-reset)
  (s16-mem-power-on)
  (s16-audio-power-on)
  (z80-power-on)
  (sched-in +ev-line+ +line-clocks+)
  (setf (m68k-irq *cpu*) 0 (m68k-ivec *cpu*) +ivec-autovector+)
  (isa.m68k::m68000-reset *cpu*)
  nil)

(defun s16-step (cpu)
  (declare (type m68k cpu))
  (isa.m68k::m68000-step cpu)
  (setq *insns* (wrap 64 (+ *insns* 1)))
  (when (= (m68k-stop cpu) 1)
    (s16-cycles (max +bus-clocks+ (- *next-event* *now*))))
  nil)

(defun s16-run ()
  (let ((cpu *cpu*))
    (declare (type m68k cpu))
    (s16-pad-set 0 (logand (host-pad-state 0) #xFFFF))
    (s16-pad-set 1 (logand (host-pad-state 1) #xFFFF))
    (run-until-frame-end (*s16-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (m68k-step-or-fault cpu (s16-step cpu) s16-peek16 *s16-stop*)))
  nil)
