;;;; loop.lisp - CDC 1604 reset, step (with concurrent I/O channel ticks) and run loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cdc1604)

(defun c1604-power-on (&optional (clear-core 1) (start 0) (keys 1))
  "reset the CDC 1604 processor, core (if CLEAR-CORE=1) and six buffered I/O channels"
  (declare (type u8 clear-core keys) (type u32 start))
  (setq *insns* 0 *slices* 0 *insn-limit* 0 *slice-limit* 0 *c1604-stop* 0 *slice-done* 0)
  (when (= clear-core 1)
    (dotimes (i +mwords+)
      (mem-write 64 (* i 8) 0 :be)))
  (c1604-io-reset)
  (let ((cpu *cpu*))
    (declare (type cdc48 cpu))
    (cdc48-init-cpu cpu keys)
    (isa.cdc48::cdc1604-start cpu start))
  nil)

(defun c1604-step (cpu)
  "execute one 24-bit instruction half and advance active buffered I/O channels"
  (declare (type cdc48 cpu))
  (isa.cdc48::cdc1604-step cpu)
  (setq *insns* (wrap 64 (+ *insns* 1)))
  (c1604-tick-channels)
  nil)

(defun c1604-run (max-steps)
  "run up to MAX-STEPS instructions until stop, fault, refusal, or limit -> steps executed"
  (declare (type u32 max-steps))
  (let ((cpu *cpu*))
    (declare (type cdc48 cpu))
    (run-slice (*c1604-stop* *slice-done* *insns* *insn-limit* *slices* *slice-limit* max-steps)
        (/= (cdc48-stop cpu) +stop-run+)
        (/= (cdc48-exc cpu) 0)
        (c1604-step cpu))))
