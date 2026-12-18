;;;; loop.lisp - the N64's run loop: the CPU's steps, Count, the RSP in step, the devices' events, interrupts.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From [AETHER64] src/core/n64.c (n64_step, n64_run_frame), include/
;;;; aether64/n64.h (n64_advance) and src/core/scheduler.c
;;;; (sched_dispatch).
;;;;
;;;; A step: an interrupt the CPU can take is taken (vr4300-interrupt-p,
;;;; vr4300-take-interrupt: the MI's line is Cause.IP2, mi.lisp; Count's
;;;; match IP7), else instructions run (CPU-STEPS: one, vr4300-step, or a
;;;; recompiled block; an exception one leaves in mips-exc is taken,
;;;; vr4300-take-exception, and one that the description refuses,
;;;; +exc-unsupported+, stops the run); then *CPI* PClocks per instruction
;;;; pass: Count advances (vr4300-count), the RSP runs as many (sp.lisp),
;;;; and the
;;;; events due run (RUN-EVENTS), each with *NOW* at its own deadline, in
;;;; the order of their deadlines. The RDP runs when its list's end is
;;;; written (dp.lisp), from the CPU or the RSP.
;;;;
;;;; Not described (a gap): the VR4300's cycles per instruction (its
;;;; pipeline, cache misses, the multiplier's and FPU's latencies). Each
;;;; instruction takes *CPI* PClocks (--cpi, 1 by default), so time runs
;;;; at the instruction count, not the console's.
;;;;
;;;; LLE only: nothing.

(in-package :sys.n64)

;;; ---- the RSP on its own thread (rspthr.lisp): its unit's turns, and the CPU's side -------------------

;; src/core/sched's hooks for the RSP's unit (src/core/sched/hooks.lisp): a queued window is a turn
(build-case
 (:threads-host
  (defun sched:os-unit-ready-p (u) (declare (type u32 u)) (and (= u +rsp-unit+) (> *rsp-q-count* 0)))
  (defun sched:os-unit-begin (u)
    (declare (type u32 u))
    (when (= u +rsp-unit+)
      (setq *rsp-from* (aref *rsp-q-from* *rsp-q-head*)
            *rsp-quota* (aref *rsp-q-quota* *rsp-q-head*)))
    nil)
  (defun sched:os-unit-run (u max)
    (declare (type u32 u) (type u64 max) (ignore max))
    (if (= u +rsp-unit+)
        (let ((before *rsp-insns*))
          (declare (type u64 before))
          (rsp-run-cycles (wrap 32 *rsp-quota*))
          (- *rsp-insns* before))
        0))
  (defun sched:os-unit-end (u n)
    (declare (type u32 u) (type u64 n) (ignore n))
    (when (= u +rsp-unit+)
      (dotimes (l 6)
        (let ((op (aref *rsp-w-mi* l)))
          (unless (= op 0)
            (setf (aref *rsp-mi* l) op (aref *rsp-w-mi* l) 0)
            (setq *rsp-pending* 1))))
      (if (= *rsp-w-lines-full* 1)
          (setq *rsp-lines-full* 1 *rsp-w-lines-full* 0 *rsp-w-nlines* 0 *rsp-pending* 1)
          (when (> *rsp-w-nlines* 0)
            (setq *rsp-pending* 1)
            (if (= *rsp-lines-full* 0)
                (dotimes (k *rsp-w-nlines*)
                  (let ((line (aref *rsp-w-line* k)))
                    (declare (type u32 line))
                    (unless (and (> *rsp-nlines* 0) (= (aref *rsp-line* (- *rsp-nlines* 1)) line))
                      (if (< *rsp-nlines* +rsp-lines+)
                          (progn (setf (aref *rsp-line* *rsp-nlines*) line)
                                 (setq *rsp-nlines* (+ *rsp-nlines* 1)))
                          (setq *rsp-lines-full* 1)))))
                nil)
            (setq *rsp-w-nlines* 0)))
      (when (= *rsp-w-hle-take* 1)
        (setq *rsp-hle-take* 1 *rsp-w-hle-take* 0 *rsp-pending* 1))
      (setq *rsp-q-head* (logand (+ *rsp-q-head* 1) +rsp-lag-mask+)
            *rsp-q-count* (- *rsp-q-count* 1)
            *rsp-windows* (+ *rsp-windows* 1))
      (sched::host-sched-signal sched:thread-max))
    nil))
 (t nil))

(defun rsp-drain-locked ()
  "under host-sched-lock: move finished RSP outputs into CPU-local buffers -> 1 if any"
  (if (= *rsp-pending* 0)
      0
      (progn
        (dotimes (l 6)
          (setf (aref *rsp-c-mi* l) (aref *rsp-mi* l)
                (aref *rsp-mi* l) 0))
        (setq *rsp-c-lines-full* *rsp-lines-full* *rsp-lines-full* 0
              *rsp-c-nlines* *rsp-nlines* *rsp-nlines* 0
              *rsp-c-hle-take* *rsp-hle-take* *rsp-hle-take* 0
              *rsp-pending* 0)
        (when (= *rsp-c-lines-full* 0)
          (dotimes (k *rsp-c-nlines*)
            (setf (aref *rsp-c-line* k) (aref *rsp-line* k))))
        1)))

(defun rsp-take ()
  "apply drained RSP outputs on the CPU's thread (unlocked)"
  (dotimes (l 6)
    (let ((op (aref *rsp-c-mi* l)))
      (unless (= op 0)
        (setf (aref *rsp-c-mi* l) 0)
        (if (= op 1) (mi-raise l) (mi-clear l)))))
  (if (= *rsp-c-lines-full* 1)
      (dotimes (k (ash *rdram-size* -8)) (code-write (ash k 8)))
      (dotimes (k *rsp-c-nlines*) (code-write (aref *rsp-c-line* k))))
  (setq *rsp-c-nlines* 0 *rsp-c-lines-full* 0)
  (when (= *rsp-c-hle-take* 1)
    (setq *rsp-c-hle-take* 0)
    (sched-in ev-sp-task 1))
  nil)

(defun rsp-wait ()
  "the CPU's thread: wait for all queued RSP windows to finish and apply what they left"
  (let ((has 0))
    (declare (type u8 has))
    (sched:host-sched-lock)
    (loop while (> *rsp-q-count* 0) do (sched::host-sched-wait sched:thread-max 0))
    (setq has (rsp-drain-locked))
    (sched:host-sched-unlock)
    (when (= has 1) (rsp-take)))
  nil)

(defun rsp-edge ()
  "the CPU's time reached an edge: drain any finished RSP outputs and enqueue the PClocks since
   the last edge (blocking only when the RSP lags +RSP-MAX-LAG+ windows behind)"
  (let ((from *rsp-given*) (has 0) (active 0))
    (declare (type u64 from) (type u8 has active))
    (setq *rsp-given* *now* *rsp-edge* (+ *now* +rsp-window+))
    (unless (or (= *now* from) (/= (logand *sp-status* sp-halt) 0) (build-case (:n64-gfx (= *rsp-hle* 1)) (t nil)))
      (setq active 1))
    (sched:host-sched-lock)
    (when (= active 1)
      (loop while (>= *rsp-q-count* +rsp-max-lag+) do (sched::host-sched-wait sched:thread-max 0)))
    (setq has (rsp-drain-locked))
    (when (= active 1)
      (setf (aref *rsp-q-from* *rsp-q-tail*) from
            (aref *rsp-q-quota* *rsp-q-tail*) (- *now* from))
      (setq *rsp-q-tail* (logand (+ *rsp-q-tail* 1) +rsp-lag-mask+)
            *rsp-q-count* (+ *rsp-q-count* 1))
      (sched:sched-unit-wake +rsp-unit+))
    (sched:host-sched-unlock)
    (when (= has 1) (rsp-take)))
  nil)

(defun rsp-thread-start ()
  "at the boot: in a run on host threads, the RSP's host thread (started once, parked until its first
   window); a host that starts none keeps the RSP in step on the CPU's thread, said"
  (setq *rsp-thread* 0)
  (build-case
   (:threads-host
    (when (sched:sched-host-mode-p)
      (setq sched:*sched-stop* sched:sched-stop-running *rsp-given* *now* *rsp-edge* (+ *now* +rsp-window+))
      (sched:host-sched-lock)
      (setq *rsp-thread* (cond ((= (aref sched:*unit-host* +rsp-unit+) 1) 1)
                               ((>= (sched::host-sched-start (sched::unit-who +rsp-unit+)) 0)
                                (setf (aref sched:*unit-host* +rsp-unit+) 1)
                                1)
                               (t 2)))
      (sched:host-sched-unlock)
      (when (= *rsp-thread* 2)
        (say 0 "n64: the host started no thread for the RSP: it runs in step on the CPU's thread"))))
   (t nil))
  nil)

(defun run-event (slot)
  (declare (type u8 slot))
  (case slot
    (0 (vi-line-event))
    (1 (pi-dma-event))
    (2 (pi-io-event))
    (3 (si-dma-event))
    (4 (ai-buffer-event))
    ;; the HLE's task changes the SP's and MI's registers: the RSP's window first ends (rspthr.lisp)
    (t (rsp-sync) (rsp-hle-finish)))
  nil)

(defun n64-limits ()
  (when (or (and (/= *frame-limit* 0) (>= *frames* *frame-limit*))
            (and (/= *insn-limit* 0) (>= *insns* *insn-limit*)))
    (when (= *n64-stop* 0) (setq *n64-stop* 1)))
  nil)

(declaim (type u64 *trace-at* *trace-left*))
(defparameter *trace-at* 0)             ; --trace-at: the instruction count the trace starts at
(defparameter *trace-left* 0)           ; --trace: instructions still to print

(defun trace-line (cpu)
  "the instruction about to run: count, pc, its word (through vr4300-vtop), the pending exception"
  (let* ((pc (mips-pc cpu)) (p (vr4300-vtop cpu (wrap 64 (sext 32 pc)))))
    (say 0 "trace " (udec *insns*) " pc " (hex pc 8) " insn "
         (hex (if (< p #x100000000) (mips-bus-read32 (wrap 32 p)) 0) 8)
         " sr " (hex (aref (mips-cop0 cpu) 12) 8) " cause " (hex (aref (mips-cop0 cpu) 13) 8)
         " bad " (hex (aref (mips-cop0 cpu) 8) 8) " ra " (hex (wrap 32 (aref (mips-gpr cpu) 31)) 8)))
  (setq *trace-left* (- *trace-left* 1))
  nil)

(defun n64-exception (cpu)
  "take the exception the CPU's last instruction left in mips-exc, if any"
  (declare (type mips cpu))
  (when (/= (mips-exc cpu) 0)
    (vr4300-take-exception cpu)
    ;; a thing the CPU's description refuses (said, src/isa/mips/README.md): a fault
    (when (= (mips-exc cpu) +exc-unsupported+) (setq *n64-stop* 3)))
  nil)

(declaim (type u8 *cpu-counted* *cpu-rsp-one*))
(defparameter *cpu-counted* 0 "1 when CPU-INTERP-STEPS already ran VR4300-COUNT after an MTC0 Count")
(defparameter *cpu-rsp-one* 0 "1 when an in-step batch unhalted the RSP on its final instruction")

(defun cpu-interp-steps (cpu cpi)
  "batched interpreter: step up to (N64-BUDGET cpu CPI) instructions, keeping mips-cycles exact for
   MFC0 Count and stopping on any exception, MTC0 Count, COP0/interrupt/event/SP change, or libultra site"
  (declare (type mips cpu) (type u32 cpi))
  (let* ((limit (n64-budget cpu cpi))
         (cop0 (mips-cop0 cpu))
         (sr (aref cop0 12))
         (cause (aref cop0 13))
         (cmp (aref cop0 11))
         (start-cyc (mips-cycles cpu))
         (cur-cyc start-cyc)
         (ev *next-event*)
         (spst *sp-status*)
         (ran 0))
    (declare (type u32 limit sr cause cmp spst ran) (type u64 start-cyc cur-cyc ev))
    ;; When the RSP runs in step on the CPU's thread and is active, keep 1-step granularity.
    (when (and (not (rsp-threaded-p)) (= (logand spst sp-halt) 0))
      (setq limit 1))
    (loop
      (vr4300-step cpu)
      (setq ran (+ ran 1))
      (when (/= (mips-exc cpu) 0)
        (n64-exception cpu)
        (setf (mips-cycles cpu) start-cyc)
        (return ran))
      ;; MTC0 Count overwrote mips-cycles: apply this instruction's count advance directly
      ;; so n64-run does not add the preceding batch's cycles onto the newly written Count.
      (when (/= (mips-cycles cpu) cur-cyc)
        (vr4300-count cpu cpi)
        (setq *cpu-counted* 1)
        (return ran))
      (setq cur-cyc (wrap 64 (+ cur-cyc cpi)))
      (setf (mips-cycles cpu) cur-cyc)
      (when (or (>= ran limit)
                (/= (aref cop0 12) sr)
                (/= (aref cop0 13) cause)
                (/= (aref cop0 11) cmp)
                (/= *next-event* ev)
                (/= *sp-status* spst)
                (sys.n64.libultra:ultra-site-pending-p cpu))
        (when (and (not (rsp-threaded-p)) (> ran 1) (/= *sp-status* spst)
                   (= (logand *sp-status* sp-halt) 0))
          (setq *cpu-rsp-one* 1))
        (setf (mips-cycles cpu) start-cyc)
        (return ran)))))

;; The instructions at the pc: at most (N64-BUDGET cpu CPI) of them, each
;; exception taken -> how many ran. The interpreter batches via CPU-INTERP-STEPS;
;; the recompiler (src/rec/n64.lisp, loaded after this) redefines it to run blocks.
(declaim (notinline cpu-steps))
(defun cpu-steps (cpu cpi)
  (declare (type mips cpu) (type u32 cpi))
  ;; a libultra function's HLE at its site (src/sys/n64/libultra.lisp), else a batched run
  (let ((h (sys.n64.libultra:ultra-step cpu 0)))
    (declare (type u32 h))
    (if (/= h 0) h (cpu-interp-steps cpu cpi))))

(defun n64-budget (cpu cpi)
  "the instructions the CPU may run before something it would see happens:
   the next event, Count's match with Compare (IP7), the limits, a trace"
  (declare (type mips cpu) (type u32 cpi))
  (let* ((cycles (if (> *next-event* *now*) (- *next-event* *now*) 1))
         (n (if (= cpi 1) cycles (ceiling cycles cpi)))
         ;; Count is half the PClocks (vr4300-count): the cycles to its match
         (old (wrap 32 (ash (mips-cycles cpu) -1)))
         (to (wrap 32 (- (aref (mips-cop0 cpu) 11) old))))
    (declare (type u64 cycles n) (type u32 old to))
    (when (/= to 0)
      (let ((c (- (* 2 to) (logand (mips-cycles cpu) 1))))
        (declare (type u64 c))
        (setq n (min n (max 1 (if (= cpi 1) c (ceiling c cpi)))))))
    (when (/= *insn-limit* 0)
      (setq n (min n (if (> *insn-limit* *insns*) (- *insn-limit* *insns*) 1))))
    (when (/= *trace-left* 0) (setq n 1))
    ;; the RSP on its own thread: the next edge (rspthr.lisp)
    (when (rsp-threaded-p)
      (let ((c (if (> *rsp-edge* *now*) (- *rsp-edge* *now*) 1)))
        (declare (type u64 c))
        (setq n (min n (if (= cpi 1) c (ceiling c cpi))))))
    (max 1 (min n #xFFFF))))

(defun n64-run ()
  "run the machine until a limit (*FRAME-LIMIT*, *INSN-LIMIT*): *N64-STOP* then says why"
  (let ((cpu *cpu*) (cpi *cpi*))
    (declare (type u32 cpi))
    (loop
      (when (/= *n64-stop* 0) (return))
      (when (and (/= *trace-left* 0) (>= *insns* *trace-at*)) (trace-line cpu))
      (let ((n 1))
        (declare (type u32 n))
        (setq *cpu-counted* 0 *cpu-rsp-one* 0)
        (if (vr4300-interrupt-p cpu)
            (vr4300-take-interrupt cpu)
            (setq n (cpu-steps cpu cpi)))
        ;; the time the N instructions took: Count, the RSP in step (or at the edges, on its own thread),
        ;; the events
        (when (= *cpu-counted* 0) (vr4300-count cpu (* n cpi)))
        (unless (rsp-threaded-p) (rsp-advance (if (= *cpu-rsp-one* 1) cpi (* n cpi))))
        (setq *now* (+ *now* (* n cpi)) *insns* (+ *insns* n)))
      (when (and (rsp-threaded-p) (>= *now* *rsp-edge*)) (rsp-edge))
      (when (>= *now* *next-event*)
        (run-events)
        (n64-limits))
      (when (and (/= *insn-limit* 0) (>= *insns* *insn-limit*)) (n64-limits))))
  ;; the RSP caught up with the CPU, what it left taken: the run's caller sees the machine at one time
  (when (rsp-threaded-p)
    (rsp-edge)
    (rsp-wait))
  nil)
