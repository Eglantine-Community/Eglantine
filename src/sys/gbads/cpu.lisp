;;;; cpu.lisp - the CPU's privileged state for the machine and its BIOS, its stop, and the run loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; One AArch32 state (*CPU*, board.lisp; src/isa/a32 with the machine's
;;;; model: arm7tdmi on the GBA, arm946e for the DS's ARM9) runs the game,
;;;; every access through the machine's bus. The run loop runs a frame (until
;;;; the vertical blank begins, *FRAME-DONE*), the board's events at their
;;;; cycles between instructions.
;;;;
;;;; In a build with the recompiler (src/rec/a32x86.lisp, the machine's
;;;; XSPE_MACHINE_REC) the instructions at the pc run a block at a time
;;;; (CPU-STEPS, CPU-BLOCK): native instructions and interpreted loads, up to
;;;; an interpreted instruction that may change what the loop looks at (a
;;;; store's interrupt, halt, DMA cycles or code, a write of the CPSR), last.
;;;; Every instruction of a block starts only where the loop would let it
;;;; (CPU-BLOCK-FITS, CPU-LOOP-ACTS-P: before the next event and the run's
;;;; limit, with no frame whole, stop, halt or interrupt to take first); the
;;;; native ones read no clock, and their fetches are counted in order, before
;;;; the next interpreted one's, so that its accesses see the clock they see
;;;; when every instruction is interpreted. A run is the same recompiled and
;;;; interpreted (--interp).
;;;;
;;;; Exceptions (the Arm ARM v5's exception entry, GBATEK "ARM CPU
;;;; Exceptions" *(unverified)*): an IRQ is taken before the next instruction
;;;; when IME is on, IE AND IF is not zero and the CPSR's I bit is clear: the
;;;; IRQ mode's LR the next instruction's address + 4, its SPSR the CPSR, the
;;;; CPSR IRQ mode in ARM state with I set, the pc the IRQ vector (18h from
;;;; the model's vector base). An SVC (SWI) enters the supervisor mode the
;;;; same way at 08h, its LR the next instruction. The vectors are in the
;;;; BIOS, which is no code here: the run loop sees a pc in the BIOS's range
;;;; (+BIOS-START+ to +BIOS-END+, the machine's) before it fetches and gives
;;;; it to the BIOS (BIOS-CALL, board.lisp: the HLE BIOS defines it again).
;;;; The machine's wait for an interrupt (the GBA's HALTCNT, the DS's CP15)
;;;; and the BIOS's Halt stop the CPU (*HALTED*) until IE AND IF is not zero,
;;;; whatever IME says.
;;;;
;;;; The clock an instruction takes is the machine's: with +INSNS-PER-CYCLE+
;;;; 2 (the DS's ARM9) two instructions are a cycle; with 0 (the GBA) the bus
;;;; counts each access's cycles, and the BIOS's code costs its fetch,
;;;; +BIOS-FETCH-CYCLES+.

(in-package :sys.gbads)

;;; ---- the privileged state ----------------------------------------------------------------------------------
;;; src/isa/a32's (mode.lisp: the banks, the SPSRs, the exception entry); these name its calls on *CPU* for the
;;; machine and the HLE BIOS

(defun cpu-mode-set (mode) (declare (type u32 mode)) (arm-switch-mode (running-arm) mode) nil)
(defun cpu-cpsr-set (v) (declare (type u32 v)) (arm-write-cpsr (running-arm) v) nil)
(defun cpu-spsr () (arm-spsr-of (running-arm)))

(defun cpu-jump (addr)
  "the pc to ADDR, Thumb when its bit 0 is set (BX)"
  (declare (type u32 addr))
  (let ((c (running-arm)))
    (setf (arm-pc c) (logand addr #xFFFFFFFE)
          (arm-cpsr c) (logior (logand (arm-cpsr c) (lognot #x20)) (if (logbitp 0 addr) #x20 0))))
  nil)

;;; ---- the trail and the stop --------------------------------------------------------------------------------

(declaim (type (simple-array u32 (16)) *cpu-trail*) (type u32 *swi-count* *irq-count*))
(defparameter *cpu-trail* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *swi-count* 0)
(defparameter *irq-count* 0)

(defun say-trail ()
  "the last 16 addresses run, oldest first"
  (host-write-string "cpu: trail")
  (dotimes (i 16)
    (host-write-string " ") (host-write-hex (aref *cpu-trail* (wrap 4 (+ *insns* i))) 8))
  (host-newline))

(defun say-regs ()
  (host-write-string "cpu:")
  (dotimes (i 15) (host-write-string " r") (host-write-udec i) (host-write-string "=") (host-write-hex (gr i) 8))
  (host-write-string " cpsr=") (host-write-hex (arm-cpsr *cpu*) 8)
  (host-newline))

(defun say-stop ()
  "the CPU raised an exception the machine does not take: what, where, the instruction"
  (let* ((c *cpu*) (pc (arm-pc c)) (thumb (logbitp 5 (arm-cpsr c))))
    (host-write-string "cpu: exception ")
    (host-write-string (case (arm-exc c) (1 "undefined instruction") (2 "unpredictable") (3 "svc") (4 "bkpt")
                         (5 "alignment") (t "?")))
    (host-write-string (if thumb " at (thumb) " " at (arm) "))
    (host-write-hex pc 8)
    (say 0 ": " (hex (if thumb (peek 16 pc) (peek 32 pc)) 8) " after " (udec *insns*) " instructions")
    (say-regs)
    (say-trail)))

;;; ---- the run loop --------------------------------------------------------------------------------------------

(declaim (type u64 *insn-limit*))
(defparameter *insn-limit* 0)            ; 0: none

(defun run-events ()
  "every event due by *CYCLES*, the earliest first"
  (loop while (>= *cycles* *next-event*)
        do (let ((slot 0) (at +ev-never+))
             (declare (type u8 slot) (type u64 at))
             (dotimes (i +ev-count+)
               (when (< (aref *ev-at* i) at) (setq at (aref *ev-at* i) slot i)))
             (board-schedule slot +ev-never+)
             (board-event slot at)))
  nil)

;; the clock of one instruction, and of the BIOS's code, as the machine's base.lisp says
(defmacro insn-clock ()
  (case +insns-per-cycle+
    (0 nil)
    (2 '(if (= *half* 1) (setq *half* 0 *cycles* (+ *cycles* 1)) (setq *half* 1)))
    (t (error "+INSNS-PER-CYCLE+ is ~A: 0 or 2" +insns-per-cycle+))))
(defmacro bios-fetch-clock ()
  (if (= +bios-fetch-cycles+ 0) nil '(setq *cycles* (+ *cycles* +bios-fetch-cycles+))))
(defmacro bios-pc-p (pc)
  (cond ((= +bios-start+ 0) `(< ,pc +bios-end+))
        ((= +bios-end+ #x100000000) `(>= ,pc +bios-start+))
        (t `(and (>= ,pc +bios-start+) (< ,pc +bios-end+)))))

(defun cpu-exception (c)
  "after the first CPU, C, ran: an SVC it raised taken, any other exception the board's stop"
  (declare (type arm c))
  (unless (= (arm-exc c) 0)
    (cond ((= (arm-exc c) +exc-syscall+)
           (setq *swi-count* (+ *swi-count* 1))
           (arm-take-exception c))
          (t (say-stop) (setq *board-stop* 3))))
  nil)

(defun cpu-step-one (c pc)
  "the instruction at PC (not the BIOS's code) interpreted"
  (declare (type arm c) (type u32 pc))
  (setf (aref *cpu-trail* (wrap 4 *insns*)) pc)
  (setq *insns* (+ *insns* 1))
  (insn-clock)
  (arm-step c)
  (cpu-exception c))

(defun cpu-steps (c pc)
  "the instructions at PC (not the BIOS's code): a block of them, where the recompiler runs one (CPU-BLOCK),
   else one interpreted"
  (declare (type arm c) (type u32 pc))
  (build-case (:interp (cpu-step-one c pc))
              (t (when (= (cpu-block c pc) 0) (cpu-step-one c pc))))
  nil)

(defun cpu-step ()
  "the instructions at the pc, or the BIOS's code at a pc in its range"
  (let* ((c *cpu*) (pc (arm-pc c)))
    (if (bios-pc-p pc)
        (progn
          (setf (aref *cpu-trail* (wrap 4 *insns*)) pc)
          (setq *insns* (+ *insns* 1))
          (insn-clock)
          (bios-fetch-clock)
          (unless (bios-call pc)
            (board-say 0 :cpu " is in the BIOS at " (hex pc 8) " (lr " (hex (gr 14) 8) "), which runs no code there")
            (say-trail)
            (setq *board-stop* 3)))
        (cpu-steps c pc)))
  nil)

;; a board of more than one CPU: the others run up to the first's time every +BOARD-SLICE+ cycles (base.lisp),
;; BOARD-RUN-OTHERS the machine's (the DS's ARM7); the first, halted, waits a slice at most, so that what the
;; others do in it (an IPC word) can wake it
(declaim (type u64 *others-at*))
(defparameter *others-at* 0)
(defmacro others-due ()
  (if (= +board-cpus+ 1)
      nil
      '(when (>= *cycles* *others-at*) (board-run-others) (setq *others-at* (+ *cycles* +board-slice+)))))
;; the cycle of the next thing the loop does between instructions: an event, the others' run
(defmacro next-due ()
  (if (= +board-cpus+ 1) '*next-event* '(min *next-event* *others-at*)))

;; The recompiler's blocks (src/rec/a32x86.lisp): the board's side of running one. Its native instructions read
;; no clock and take no step of their own, so their clock (the machine's FETCH-CYCLES and FETCH-TAKE: the GBA's
;; bus counts each fetch, the DS's ARM9 runs two instructions a cycle) is taken in order before the next
;; interpreted instruction's, and the run of them that comes next is let start only where the loop would let each
;; of its instructions start (CPU-BLOCK-FITS).
(defun cpu-due ()
  "the cycle of the next thing the loop does between instructions (NEXT-DUE)"
  (next-due))

(defun cpu-block-fits (pc m bytes n)
  "may a block of the recompiler of N instructions of BYTES bytes at PC run, its first M fetched before the last of
   its first run of native instructions starts (or its first interpreted one)? Before the run's instruction limit,
   and that start before the next thing the loop does (CPU-DUE)"
  (declare (type u32 pc m bytes n))
  (and (or (= *insn-limit* 0) (<= (+ *insns* n) *insn-limit*))
       (< (+ *cycles* (fetch-cycles pc m bytes)) (cpu-due))))

(defun cpu-block-ran (pc n bytes)
  "a block's N instructions of BYTES bytes from PC ran: their count and trail, as their steps (CPU-STEP-ONE) would
   have taken them"
  (declare (type u32 pc n bytes))
  (let ((from (if (> n 16) (- n 16) 0)))
    (declare (type u32 from))
    (loop for k of-type u32 from from below n
          do (setf (aref *cpu-trail* (wrap 4 (+ *insns* k))) (wrap 32 (+ pc (* k bytes))))))
  (setq *insns* (+ *insns* n))
  nil)

(defun cpu-loop-acts-p ()
  "would the loop do something before the next instruction, besides an event (CPU-DUE)? A frame whole, a stop, a
   halt, an interrupt the CPU takes, or a store to code (a DMA's: *CODE-STORED*), whose blocks are dropped first:
   what a load's read of a register (its events run) may bring"
  (or (/= *frame-done* 0) (/= *board-stop* 0) (= *halted* 1) (/= *code-stored* 0)
      (and (irq-pending-p) (= (bit-at (arm-cpsr *cpu*) 7) 0))))

(defun board-run-frame ()
  "run the machine until its frame is whole (the vertical blank begins), a limit or a stop"
  (run-until-frame-end (*board-stop* *frame-done* *insns* *insn-limit* *frames* 0)
    (progn
      (others-due)
      (cond ((>= *cycles* *next-event*) (run-events))
            ((= *halted* 1)
             (if (/= (logand *ie* *if* +irq-mask+) 0)
                 (setq *halted* 0)
                 (setq *cycles* (max (+ *cycles* 1) (next-due)))))
            ((progn (setf (arm-irq-line *cpu*) (if (irq-pending-p) 1 0))
                    (= (arm-take-interrupt *cpu*) 1))
             (setq *irq-count* (+ *irq-count* 1)))
            (t (cpu-step)))))
  nil)
