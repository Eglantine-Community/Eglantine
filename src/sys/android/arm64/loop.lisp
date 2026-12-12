;;;; loop.lisp - Android reset, SVC/bionic trap handling and AArch64 EL0 run loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.android)

(defun vsync-event ()
  "Periodic 60 Hz display VSync event: advances VBL count, schedules next VSync and runs frame hook."
  (setq *vbl-count* (+ *vbl-count* 1)
        *frames* (+ *frames* 1)
        *frame-done* 1)
  (sched-in ev-vsync +frame-cycles+)
  (android-frame)
  nil)

(defun run-event (slot)
  (declare (type u8 slot))
  (case slot
    (t (vsync-event)))
  nil)

(defun android-boot ()
  "Initialize AArch64 EL0 CPU state at *android-entry* with stack, bionic TPIDR_EL0 and exit LR."
  (let ((cpu *cpu*))
    (declare (type a64 cpu))
    (dotimes (i 32)
      (setf (aref (a64-x cpu) i) 0
            (aref (a64-v cpu) i) 0))
    (setf (a64-nzcv cpu) 0
          (a64-fpcr cpu) 0
          (a64-fpsr cpu) 0
          (a64-excl-on cpu) 0
          (a64-exc cpu) 0
          (a64-tpidr cpu) +tls-base+
          (a64-tpidrro cpu) +tls-base+
          (a64-pc cpu) *android-entry*
          (a64-npc cpu) *android-entry*
          (aref (a64-x cpu) 31) (- +stack-top+ #x80)
          (aref (a64-x cpu) 30) (bionic-thunk-addr +hook-exit+)))
  nil)

(defun android-reset ()
  "Reset AArch64 EL0 CPU, 39-bit wide address space, bionic TLS, display, SVC/bionic HLE and scheduler."
  (setq *now* 0 *insns* 0 *frames* 0 *android-stop* 0 *frame-done* 0
        *exit-code* 0 *last-exc* 0 *last-exc-pc* 0)
  (sched-reset)
  (android-configure-abi)
  (mem-reset)
  (display-reset)
  (svc-reset)
  (android-boot)
  (sched-in ev-vsync +frame-cycles+)
  nil)

(defun android-handle-exception (cpu)
  "Handle AArch64 EL0 exception: SVC #0 -> Linux syscall, SVC #imm -> bionic hook, else fault."
  (declare (type a64 cpu))
  (let ((exc (a64-exc cpu))
        (pc (a64-pc cpu)))
    (declare (type u8 exc) (type u64 pc))
    (cond
      ((= exc +exc-none+) nil)
      ((= exc +exc-syscall+)
       (let* ((insn (wmem-read 32 pc))
              (imm (ldb (byte 16 5) insn)))
         (declare (type u32 insn imm))
         (setf (a64-exc cpu) +exc-none+
               (a64-pc cpu) (wrap 64 (+ pc 4))
               (a64-npc cpu) (wrap 64 (+ pc 4)))
         (if (= imm 0)
             (svc-dispatch cpu)
             (bionic-dispatch cpu imm))))
      (t
       (setq *last-exc* exc
             *last-exc-pc* pc
             *android-stop* 3)
       (setf (a64-exc cpu) +exc-none+))))
  nil)

(defun android-run ()
  "Run AArch64 EL0 until a frame ends, *frame-limit*, *insn-limit*, guest exit (*android-stop*=2) or fault (*android-stop*=3)."
  (let ((cpi *cpi*))
    (declare (type u32 cpi))
    (run-until-frame-end (*android-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
      (let ((cpu *cpu*))
        (declare (type a64 cpu))
        (a64-step cpu)
        (when (/= (a64-exc cpu) +exc-none+)
          (android-handle-exception cpu))
        (setq *insns* (+ *insns* 1)
              *now* (+ *now* cpi))
        (when (and (= *android-stop* 0) (>= *now* *next-event*))
          (run-events)))))
  nil)
