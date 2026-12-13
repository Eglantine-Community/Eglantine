;;;; loop.lisp - CDC Cyber 205 reset, step with monitor EXJ dispatch, and run-until-frame-end loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cy205)

(defun cy205-power-on (&optional (clear-ram 1) (start-bit-addr 0) (mon 1))
  "Reset the Cyber 205 processor, 4 KiB page table, station console I/O and optional 256 KiB RAM."
  (declare (type u8 clear-ram mon) (type u64 start-bit-addr))
  (setq *insns* 0 *slices* 0 *insn-limit* 0 *slice-limit* 0
        *cy205-stop* 0 *slice-done* 0)
  (when (= clear-ram 1)
    (dotimes (i +ram-words+)
      (mem-write 64 (* i 8) 0 :be)))
  (cy205-mmu-reset)
  (cy205-io-reset)
  (cy200-reset *cpu* start-bit-addr mon)
  nil)

(defun cy205-step-sys (cpu)
  "Execute one Cyber 205 scalar or vector instruction and dispatch built-in monitor EXJ calls."
  (declare (type cy200 cpu))
  (cy200-step cpu)
  (setq *insns* (wrap 64 (+ *insns* 1)))
  (when (= (cy200-exc cpu) +exc-exchange+)
    (cy205-handle-exchange cpu))
  nil)

(defun cy205-run-sys (max-steps)
  "Run up to MAX-STEPS Cyber 205 instructions until halt, fault, exchange, or limit -> steps executed."
  (declare (type u32 max-steps))
  (let ((cpu *cpu*))
    (declare (type cy200 cpu))
    (run-slice (*cy205-stop* *slice-done* *insns* *insn-limit* *slices* *slice-limit* max-steps)
        (= (cy200-exc cpu) +exc-halt+)
        (and (/= (cy200-exc cpu) +exc-none+) (/= (cy200-exc cpu) +exc-halt+))
        (cy205-step-sys cpu))))
