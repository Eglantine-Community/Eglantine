;;;; loop.lisp - Taito F2 power-on reset and deterministic dual-CPU (68000 + Z80) frame loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.taitof2)

(defun tf2-power-on ()
  (setq *now* 0 *insns* 0 *z80-insns* 0 *frames* 0 *tf2-stop* 0 *frame-done* 0 *vline* 0)
  (sched-reset)
  (tf2-mem-power-on)
  (tf2-video-reset)
  (tf2-audio-power-on)
  (z80-power-on)
  (sched-in +ev-line+ +line-clocks+)
  (setf (m68k-irq *cpu*) 0 (m68k-ivec *cpu*) +ivec-autovector+)
  (isa.m68k::m68000-reset *cpu*)
  nil)

(defun tf2-step (cpu)
  (declare (type m68k cpu))
  (isa.m68k::m68000-step cpu)
  (setq *insns* (wrap 64 (+ *insns* 1)))
  (when (= (m68k-stop cpu) 1)
    (tf2-cycles (max +bus-clocks+ (- *next-event* *now*))))
  nil)

(defun tf2-run ()
  (let ((cpu *cpu*))
    (declare (type m68k cpu))
    (run-until-frame-end (*tf2-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (m68k-step-or-fault cpu (tf2-step cpu) tf2-peek16 *tf2-stop*)))
  nil)
