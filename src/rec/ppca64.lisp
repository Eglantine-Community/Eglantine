;;;; ppca64.lisp - PowerPC on A64: the emitters, state, step entry and run loops.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The glue of the PowerPC guest (src/isa/ppc) on the A64 host (the PS3 on Android), with its register map
;;;; (ppca64m.lisp): ppcx86.lisp's, with the plans of src/isel/ppca64.lisp (PPU-A64-TILINGS); the blocks link
;;;; as there (hosts.lisp's chain record and cells, emita64.lisp's rec-emit-link). An instruction with no plan (the FPU, VMX, the carries, the record forms for now) runs
;;;; in the interpreter, called from the block (emita64.lisp, rec-emit-fallback).
;;;;
;;;; (rec-run cpu stop max) is a drop-in for (ppu-run cpu stop max) (src/isa/ppc/exec.lisp), with the same
;;;; contract: run until pc = STOP, an exception is pending, or MAX instructions ran; -> the number run.

(in-package :rec)

;; the guest's names (its state, decoder and interpreter) in REC
(eval-when (:compile-toplevel :load-toplevel :execute)
  (use-package :isa.ppc :rec))

;;; ---- the state and the step entry ----------------------------------------------------
;; the block ends, hooks, fetch, step body and step entry are ppc.lisp's, every host's

;; The PPU as a guest of the recompiler (guest.lisp): its emitters from
;; (ppu-a64-tilings), its block ends and hooks, an interpreter entry per
;; instruction (ppu-step with the decoding done at translation time: a
;; block's call to one is a direct call that the host predicts, where
;; rec-step's decoding switch was an indirect jump it mostly did not), its
;; translator and lookup. The prefix rec keeps the names the tests and the
;; machine use (rec-native, rec-translate, rec_step_<index>); on the GameCube
;; linked: a block's normal exit goes on to the next through its cell (emita64.lisp, rec-emit-link).
(rec-ppu-guest (ppu-a64-vec-tilings))

;; a block of PPU code: uint32_t (*)(ppu *cpu, uint8_t *mem) -> the
;; instructions run. A Lisp runs no machine code: the reference interprets
;; the guest instructions the block was made from, with the block's exit
;; rules (rec-reference-run), which is what the code must do; so ECL and
;; ctil --eval agree with the compiled program, whose blocks are real A64.
(defhost host-code-run ((entry u32) (cpu ppu)) u32
  (rec-reference-run entry cpu))

;; the blocks' links (hosts.lisp): the block at ENTRY and those its normal exits link to, within LEFT
;; instructions; the reference follows the cells as the exits' code does
(defhost host-code-run-chain ((entry u32) (cpu ppu) (left u32)) u32
  (rec-reference-chain entry cpu left))

;;; ---- run loops ------------------------------------------------------------------------

;; the address-keyed run loops, their links and their reference (guest.lisp, DEFINE-REC-RUN-LOOPS): from the
;; PPU's declarations, its step the interpreter's
(define-rec-run-loops :ppu :step ppu-step)

;;; ---- the HLE scheduler's step (ppc.lisp) ----------------------------------------------

(define-ppc-sched-step)

;;; ---- the GameCube ---------------------------------------------------------------------------
;;; Its runner, CPU-BLOCK, is ppc.lisp's, as on IA-32.

(define-gc-block)
