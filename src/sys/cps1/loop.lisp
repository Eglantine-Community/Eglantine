;;;; loop.lisp - CPS-1 power-on reset and deterministic dual-CPU (68000 + Z80) frame loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cps1)

(defun cps1-power-on ()
  "reset 68000, Z80, YM2151, MSM6295, CPS-A/B PPU and event scheduler"
  (setq *now* 0 *insns* 0 *z80-insns* 0 *frames* 0 *cps-stop* 0 *frame-done* 0 *vline* 0)
  (sched-reset)
  (cps-mem-power-on)
  (cps-ppu-power-on)
  (cps1-audio-power-on)
  (z80-power-on)
  (sched-in +ev-line+ +line-clocks+)
  (setf (m68k-irq *cpu*) 0 (m68k-ivec *cpu*) +ivec-autovector+)
  (isa.m68k::m68000-reset *cpu*)
  nil)

(defun cps1-step (cpu)
  (declare (type m68k cpu))
  (isa.m68k::m68000-step cpu)
  (setq *insns* (wrap 64 (+ *insns* 1)))
  (when (= (m68k-stop cpu) 1)
    (cps-cycles (max +bus-clocks+ (- *next-event* *now*))))
  nil)

(defun cps1-run ()
  (let ((cpu *cpu*))
    (declare (type m68k cpu))
    (cps-pad-set 0 (logand (host-pad-state 0) #xFFFF))
    (cps-pad-set 1 (logand (host-pad-state 1) #xFFFF))
    (run-until-frame-end (*cps-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (m68k-step-or-fault cpu (cps1-step cpu) cps-peek16 *cps-stop*)))
  nil)
