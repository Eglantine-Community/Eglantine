;;;; loop.lisp - CDC 3300 reset, step (with concurrent 18-bit data channel ticks) and run loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cdc3300)

(defun c3300-power-on (&optional (clear-core 1) (start 0) (keys 1) (bank 0))
  "reset the CDC 3300 processor, 262K 24-bit core (if CLEAR-CORE=1), PIF, OB/IB banks and data channels"
  (declare (type u8 clear-core keys bank) (type u32 start))
  (setq *insns* 0 *slices* 0 *insn-limit* 0 *slice-limit* 0 *c3300-stop* 0 *slice-done* 0)
  (when (= clear-core 1)
    (dotimes (i +mwords+)
      (mem-write 32 (* i 4) 0 :be)))
  (c3300-io-reset)
  (let ((cpu *cpu*)
        (b (logand bank 7)))
    (declare (type cdc48 cpu) (type u8 b))
    (cdc48-init-cpu cpu keys)
    ;; Default Page Index File: identity-map logical pages 0..15 to bank B's 2K frames, valid & writable
    (dotimes (p 16)
      (setf (aref (cdc48-pif cpu) p) (logior #x100 (+ (* b 16) p))))
    (setf (cdc48-ob cpu) b
          (cdc48-ib cpu) b
          (cdc48-reloc cpu) 0
          (cdc48-protect cpu) 0
          (cdc48-bounds-lo cpu) 0
          (cdc48-bounds-hi cpu) +mwords+)
    (isa.cdc48::cdc3300-start cpu start))
  nil)

(defun c3300-step (cpu)
  "execute one 24-bit instruction word and advance active 18-bit data channels"
  (declare (type cdc48 cpu))
  (isa.cdc48::cdc3300-step cpu)
  (setq *insns* (wrap 64 (+ *insns* 1)))
  (c3300-tick-channels)
  nil)

(defun c3300-run (max-steps)
  "run up to MAX-STEPS instructions until stop, fault, refusal, or limit -> steps executed"
  (declare (type u32 max-steps))
  (let ((cpu *cpu*))
    (declare (type cdc48 cpu))
    (run-slice (*c3300-stop* *slice-done* *insns* *insn-limit* *slices* *slice-limit* max-steps)
        (/= (cdc48-stop cpu) +stop-run+)
        (/= (cdc48-exc cpu) 0)
        (c3300-step cpu))))
