;;;; md.lisp - the Mega Drive's 68000 recompiled: ROM/WRAM code, bus-cycle accounting, run loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The machine's part of the m68000 -> x86-64 recompiler (m68kx86.lisp is
;;;; loaded before this). A recompiled run matches the interpreter
;;;; instruction for instruction, register for register, and cycle for cycle:
;;;;
;;;;  - Code. A block runs from even addresses in cartridge ROM (0..*rom-size*)
;;;;    or 68000 Work RAM (E00000h-FFFFFFh), at least one full block's length
;;;;    before the region's end. Any WRAM write to a translated 256-byte line
;;;;    marks *CODE-DIRTY* (sys.md's mem.lisp) and drops the code cache before
;;;;    the next block runs (REC-CODE-CHECK).
;;;;  - Time. Every native instruction in M68K-X86-TILINGS is a 1-word (2-byte)
;;;;    register or short-branch instruction whose exact bus cost is one
;;;;    opcode fetch (+BUS-CLOCKS+ = 28 master clocks): the auto pair's
;;;;    plans read off for it (src/isel/m68kx86.lisp, M68K-X86-BLOCK-VARIANT-P:
;;;;    no memory access, no trap condition, one opcode word). So a block may
;;;;    stop before any of its instructions (block.lisp's prefix exit,
;;;;    DEFINE-REC-PREFIX-EXIT): it runs as far as its leading native
;;;;    instructions finish strictly before *NEXT-EVENT*, whole when all of them
;;;;    do, and no further than the run's *INSN-LIMIT*; MD-STEP then runs the
;;;;    instruction the event falls in. A block runs only when no interrupt is
;;;;    pending, SR.T1 (trace) is 0, and STOP is 0. REC-ACCOUNT charges the
;;;;    native instructions run before any trailing interpreter step (REC-STEP)
;;;;    and when the block returns.
;;;;  - Fallback. A block with 0 native instructions is stepped directly via
;;;;    MD-STEP so fallback-only addresses do not bloat the block table.

(in-package :rec)

(defun rec-code-p (pc)
  "true when PC is an even address in cartridge ROM or Work RAM with room
   for a full block (+rec-max-insns+ words)"
  (declare (type u32 pc))
  (let ((a (logand pc #xFFFFFF))
        (margin (* 2 +rec-max-insns+)))
    (declare (type u32 a margin))
    (and (= (logand a 1) 0)
         (or (and (> sys.md::*rom-size* margin) (< a (- sys.md::*rom-size* margin)))
             (and (>= a #xE00000) (< (logand a #xFFFF) (- #x10000 margin)))))))

(defun rec-fetch (addr)
  "the 32-bit decoder word (w0 << 16 | w1) at 68000 address ADDR; marks
   WRAM code lines for self-modifying code invalidation"
  (declare (type u64 addr))
  (let ((a (logand addr #xFFFFFF)))
    (declare (type u32 a))
    (when (>= a #xE00000)
      (setf (aref sys.md::*code-lines* (ash (logand a #xFFFF) -8)) 1))
    (logior (ash (sys.md::md-peek16 a) 16)
            (sys.md::md-peek16 (logand (+ a 2) #xFFFFFF)))))

;;; ---- bus-cycle accounting and interpreter entry --------------------------------------------------

(declaim (type u8 *rec-enabled*)
         (type u32 *rec-blk-native* *rec-charged*)
         (type u64 *rec-code-resets*))
(defparameter *rec-enabled* 1 "0: the machine interprets, as without src/rec (--interp)")
(defparameter *rec-blk-native* 0 "leading native instructions in the running block")
(defparameter *rec-charged* 0 "native instructions already charged to *NOW* in the running block")
(defparameter *rec-code-resets* 0 "code cache resets caused by a write to translated Work RAM")

(defun rec-account (upto)
  "charge the running block's native instructions from *REC-CHARGED* to UPTO
   (+bus-clocks+ master clocks each)"
  (declare (type u32 upto))
  (when (> upto *rec-charged*)
    (let ((n (- upto *rec-charged*)))
      (declare (type u32 n))
      (setq *rec-charged* upto)
      (sys.md::md-cycles (* n sys.md::+bus-clocks+))))
  nil)

(define-entry rec-step "rec_step" (cpu insn)
  (declare (type isa.m68k::m68k cpu) (type u32 insn) (ignore insn))
  (rec-account *rec-blk-native*)
  (isa.m68k::m68000-step cpu)
  t)

(defun rec-step-address (insn)
  (declare (type u32 insn) (ignore insn))
  (entry-address rec-step))

;; every native instruction costs one bus cycle (the file's header): a block may stop before any of its instructions
(define-rec-prefix-exit isa.m68k::m68k :cost sys.md::+bus-clocks+)

(defhost host-code-run-upto ((entry u32) (cpu isa.m68k::m68k) (fit u32)) u32
  (rec-reference-run entry cpu fit))

(defun rec-reference-run (entry cpu fit)
  (let* ((slot (rec-slot (isa.m68k::m68k-pc cpu)))
         (len (min fit (aref *rec-len* slot))) (n 0))
    (unless (= (aref *rec-entry* slot) entry)
      (error "no block at ~X has entry ~D" (isa.m68k::m68k-pc cpu) entry))
    (loop
      (when (>= n len) (return n))
      (setq n (+ n 1))
      (isa.m68k::m68000-step cpu)
      (when (or (/= (isa.m68k::m68k-exc cpu) 0) (/= (isa.m68k::m68k-stop cpu) 0))
        (return n)))))

(defun rec-code-check ()
  "drop the code cache if a Work RAM write touched any translated code line"
  (when (/= sys.md::*code-dirty* 0)
    (rec-reset)
    (dotimes (i 256) (setf (aref sys.md::*code-lines* i) 0))
    (setq sys.md::*code-dirty* 0
          *rec-code-resets* (+ *rec-code-resets* 1)))
  nil)

(defun rec-irq-pending-p (cpu)
  "true when an interrupt will be taken before the next instruction (exec.lisp)"
  (declare (type isa.m68k::m68k cpu))
  (let ((lvl (isa.m68k::m68k-irq cpu))
        (ipl (ldb (byte 3 8) (isa.m68k::m68k-sr cpu))))
    (declare (type u8 lvl ipl))
    (and (> lvl 0) (or (> lvl ipl) (and (= lvl 7) (/= (isa.m68k::m68k-irqlast cpu) 7))))))

(defun sys.md::md-step-block (cpu)
  "run a recompiled block at CPU's pc when possible, else one interpreted step"
  (declare (type isa.m68k::m68k cpu))
  (let* ((pc (isa.m68k::m68k-pc cpu))
         (a (logand pc #xFFFFFF)))
    (declare (type u32 pc a))
    (if (or (= *rec-enabled* 0)
            (/= (isa.m68k::m68k-stop cpu) 0)
            (/= (ldb (byte 1 15) (isa.m68k::m68k-sr cpu)) 0)  ; SR.T1 trace
            (rec-irq-pending-p cpu)
            (not (rec-code-p a))
            ;; Only enter a block when a plan takes the first instruction
            (not (rec-native-p (logior (ash (sys.md::md-peek16 a) 16)
                                       (sys.md::md-peek16 (logand (+ a 2) #xFFFFFF))))))
        (sys.md::md-step cpu)
        (progn
          (rec-code-check)
          (let* ((slot (rec-lookup pc))
                 (len (aref *rec-len* slot))
                 (mask (aref *rec-mask* slot))
                 (k (logcount mask))
                 (budget (if (> sys.md::*next-event* sys.md::*now*)
                             (- sys.md::*next-event* sys.md::*now*)
                             0))
                 ;; the native instructions that end before the next event: all of the block when its native ones
                 ;; all do, else those (its prefix exit), and no more than the run's limit leaves
                 (natives (rec-fit budget))
                 (room (cond ((= sys.md::*insn-limit* 0) len)
                             ((> sys.md::*insn-limit* sys.md::*insns*)
                              (min len (- sys.md::*insn-limit* sys.md::*insns*)))
                             (t 0)))
                 (fit (min room (if (>= natives k) len natives))))
            (declare (type u32 slot len k natives room fit) (type u64 mask budget))
            (if (and (> k 0) (> fit 0))
                (progn
                  (setq *rec-blk-native* k *rec-charged* 0
                        *rec-entered* (+ *rec-entered* 1))
                  (let ((ran (host-code-run-upto (aref *rec-entry* slot) cpu fit)))
                    (declare (type u32 ran))
                    (rec-account (min ran k))
                    (rec-count-run slot ran)
                    (setq sys.md::*insns* (wrap 64 (+ sys.md::*insns* ran)))
                    (when (= (isa.m68k::m68k-stop cpu) 1)
                      (sys.md::md-cycles (max sys.md::+bus-clocks+ (- sys.md::*next-event* sys.md::*now*))))))
                (sys.md::md-step cpu))))))
  nil)

(defun rec-summary ()
  "the recompiler's counts, after the run's summary"
  (let ((ran (rec-ran)) (nat (rec-ran-native)))
    (declare (type u64 ran nat))
    (rec-say-blocks)
    (host-write-string " (wram ") (host-write-udec *rec-code-resets*) (host-write-string ")")
    (host-write-string "; ran ") (host-write-udec *rec-entered*) (host-write-string " blocks, ")
    (host-write-udec ran) (host-write-string " instructions (") (host-write-udec nat)
    (host-write-string " native), stepped ") (host-write-udec (- sys.md::*insns* ran))
    (host-newline))
  nil)
