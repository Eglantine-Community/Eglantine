;;;; loop.lisp - CDC Cyber 180 Virtual State reset, step, trap dispatch and run loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cy180)

(defun cy180-power-on (&optional (clear-ram 1) (ring 1) (seg 0) (start-off 0) (mon 1))
  "Reset the Cyber 180 CPU, segmented MMU, console I/O and optional 256 KiB RAM."
  (declare (type u8 clear-ram ring mon) (type u16 seg) (type u32 start-off))
  (setq *insns* 0 *slices* 0 *insn-limit* 0 *slice-limit* 0
        *cy180-stop* 0 *slice-done* 0)
  (when (= clear-ram 1)
    (dotimes (i (ash +ram-bytes+ -3))
      (mem-write 64 (* i 8) 0 :be)))
  (cy180-mmu-reset)
  (cy180-io-reset)
  (cy180-reset *cpu* (cy180-make-pva ring seg start-off) mon)
  nil)

(defun cy180-step-sys (cpu)
  "Execute one Cyber 180 Virtual State instruction and dispatch built-in monitor traps."
  (declare (type cy180 cpu))
  (cy180-step cpu)
  (setq *insns* (wrap 64 (+ *insns* 1)))
  (when (= (cy180-exc cpu) +exc-trap+)
    (cy180-handle-trap cpu))
  nil)

(defun cy180-run-sys (max-steps)
  "Run up to MAX-STEPS Cyber 180 instructions until halt, fault, exchange, or limit -> steps executed."
  (declare (type u32 max-steps))
  (let ((cpu *cpu*))
    (declare (type cy180 cpu))
    (run-slice (*cy180-stop* *slice-done* *insns* *insn-limit* *slices* *slice-limit* max-steps)
        (= (cy180-exc cpu) +exc-halt+)
        (and (/= (cy180-exc cpu) +exc-none+) (/= (cy180-exc cpu) +exc-halt+))
        (cy180-step-sys cpu))))
