;;;; a32x86.lisp - AArch32 -> x86-64: the auto pair, every A32, T32 and T16 instruction searched, sampled and proved (autopair.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; AArch32 (src/isa/a32: three instruction sets, A32, T32 and T16, on one
;;;; state) as a guest and x86-64 (src/isa/x86) as a host, over the generic
;;;; DEFINSN front (front.lisp):
;;;;
;;;;  - predication (A32's cond field, Thumb branches' :own-cond, Thumb IT
;;;;    blocks' ITSTATE) and per-bit CPSR dead-flag contracts (N, Z, C, V,
;;;;    Q, GE) are derived from DEFPREDICATE arm (src/isa/a32/state.lisp);
;;;;  - static PC-as-source, static block-end guards, trap promotion, and
;;;;    data-guarded traps (:trap) come from front.lisp and *TRAP-GUESTS*;
;;;;  - its plans are the auto pair's (DEFINE-AUTO-PAIR "a32x86"): every
;;;;    instruction across A32, T32 and T16 searched with :strategy :best
;;;;    and :limit 3600, checked on samples and proved by SAT, under the
;;;;    guest's derived seeds (GUEST-SEEDS, seeds.lisp).
;;;;
;;;; What the recompiler's blocks need besides the plans (condition plans
;;;; and static block-end / IT tables) is derived from the same generic
;;;; helpers (GUEST-PREDICATE-PLANS, GUEST-PREDICATE-CARRIED-WRITTEN).

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; for the recompiler (src/rec/a32x86.lisp) and tests (tests/isel/a32*.lisp)
  (export '(a32-x86-tilings a32-x86-search a32-writes a32-effects a32-guards a32-isas a32-pc-len
            a32-it-written print-a32-x86 dump-a32-x86-tilings verify-a32 *a32-slots* itstate
            a32-cond-plans a32-cond-plans* a32-rec-tables a32-rec-tables* *a32-x86-tilings*
            a32-live-mask a32-write-contract))

  (defun a32-memory-model (x)
    "X with the guest's accesses written as the x86-64 host's (HOST-MEMORY-MODEL:
     both little-endian, at membase + (wrap 32 a))"
    (host-memory-model x (isel-host :x86) 'isa.a32::a32))

  (defun a32-effects (insn assume itstate &optional (memory-model #'a32-memory-model))
    "GUEST-EFFECTS of AArch32 instruction INSN under ASSUME and ITSTATE"
    (let* ((isa (insn-isa insn))
           (*trap-guests* (adjoin isa *trap-guests*)))
      (guest-effects isa insn assume :host (isel-host :x86) :memory-model memory-model
                     :slots *a32-slots* :carried itstate)))

  (defun a32-guards (insn itstate &optional (base (guest-assumptions insn)))
    "GUEST-GUARDS of AArch32 instruction INSN under BASE and ITSTATE"
    (let ((isa (insn-isa insn)))
      (guest-guards insn (lambda (i a)
                           (let ((*field-widths* (guest-field-widths isa i))
                                 (*pure-fns* (guest-readers isa))
                                 (*static-test-p* #'static-p)
                                 (*static-guards* nil)
                                 (*trap-place* *guest-trap-place*))
                             (guest-writes i a :canon (guest-predicate-canon isa i itstate)
                                           :static-pc t)))
                    base)))

  (defun a32-it-written (insn)
    "the ITSTATE INSN writes, an expression of its fields (IT), or nil: the
     recompiler follows the IT block with it"
    (guest-predicate-carried-written (insn-isa insn) insn))

  ;; ---- what the recompiler's blocks need besides the plans ---------------------------

  (defun a32-cond-plans ()
    "for each condition c of 0 to 13: (c cost plan expr), PLAN covering EXPR, (b2i
     (condition-holds c)) (state.lisp: a test of the CPSR's N Z C V), which
     the recompiler tests before a conditional instruction's code"
    (guest-predicate-plans 'isa.a32::a32 (isel-host :x86)))

  (defun a32-ends-block-p (insn)
    "may INSN write the next pc (a branch, a write of R15)? Its code then
     ends a block"
    (labels ((walk (x) (cond ((atom x) (and (symbolp x) (string= (symbol-name x) "ARM-NPC")))
                             ((eq (car x) 'quote) nil)
                             (t (or (walk (car x)) (walk (cdr x)))))))
      (walk (insn-canon insn))))

  (defun a32-rec-tables ()
    "(ends it) for the recompiler: ENDS the names of the instructions that
     end a block, by ISA ((isa name ...) ...); IT ((name . expr) ...) the
     T16 instructions that write ITSTATE, an expression of their fields"
    (list (loop for isa in *a32-isas*
                collect (cons isa (loop for i in (isa-insn-list isa)
                                        when (a32-ends-block-p i) collect (insn-name i))))
          (loop for i in (isa-insn-list 'isa.a32::t16)
                for w = (a32-it-written i)
                when w collect (cons (insn-name i) w))))

  (defvar *a32-cond-plans* nil "A32-COND-PLANS, from the build's file when there is one")
  (defvar *a32-rec-tables* nil "A32-REC-TABLES, from the build's file when there is one")

  (defvar *a32-x86-tilings* nil
    "A32-X86-TILINGS, once known (A32X86-PLANS, recplans.lisp)")

  (defun a32-x86-tilings ()
    "the recompiler's plans: the auto pair's (A32X86-PLANS, below), kept once in a run of ctil"
    (or *a32-x86-tilings* (setq *a32-x86-tilings* (a32x86-plans))))

  (defun dump-a32-x86-tilings (&optional (shard 0) (shards 1))
    "dump part SHARD of SHARDS of the A32 -> x86-64 auto-pair plans"
    (dump-a32x86-plans shard shards))

  (defun a32-cond-plans* () (or *a32-cond-plans* (setq *a32-cond-plans* (a32-cond-plans))))
  (defun a32-rec-tables* () (or *a32-rec-tables* (setq *a32-rec-tables* (a32-rec-tables))))

  (defmacro with-a32-x86 (&body body)
    "BODY with the cover's hooks bound to the x86-64 host's table and the
     AArch32 state; the pair has no 128-bit leaf, so it searches the host's
     scalar tiles, as a guest of the generic front does"
    `(with-isel-host ((isel-host :x86))
       (let ((*static-p* #'static-p) (*uwidth-leaf* #'a32-uwidth-leaf) (*pure-fns* (a32-readers))
             (*prove-isa* 'isa.a32::a32)
             (*tile-source* (host-entry (isel-host :x86) :narrow-tiles)))
         ,@body)))

  (defun a32-x86-search (&optional names (shard 0) (shards 1) (strategy :best))
    "AArch32 -> x86-64 variants via the generic DEFINSN front (GUEST-SEARCH) across A32, T32 and T16"
    (let ((*trap-guests* (union *a32-isas* *trap-guests*))
          (out nil))
      (loop for isa in *a32-isas*
            for res = (guest-search isa (isel-host :x86) :names names :strategy strategy
                                    :seeds (guest-seeds isa) :part shard :parts shards)
            do (dolist (e res)
                 (push (list* (first e) isa (cdr e)) out)))
      (nreverse out)))

  ;; ---- verification & printing --------------------------------------------------

  (defun verify-a32 (isa name variant samples)
    "VERIFY-GUEST-VARIANT of VARIANT of instruction NAME of ISA on x86-64"
    (let ((*trap-guests* (adjoin isa *trap-guests*)))
      (verify-guest-variant isa (isel-host :x86) name variant samples)))

  (defun print-a32-x86 (&optional (samples 0) names)
    "print the plans of NAMES, or of A32-X86-TILINGS (padding missing instructions across
     A32, T32 and T16 when printing the auto pair's full plans)"
    (let* ((ts (if names (a32-x86-search names) (a32-x86-tilings)))
           (padded (if (and (null names) *a32x86-auto* (eq ts (car *a32x86-auto*)))
                       (loop for isa in *a32-isas*
                             append (loop for i in (isa-insn-list isa)
                                          collect (or (find-if (lambda (x)
                                                                 (and (eq (first x) (insn-name i))
                                                                      (eq (second x) isa)))
                                                               ts)
                                                      (list (insn-name i) isa))))
                       ts))
           (*print-pretty* nil))
      (format t "x86 tiles: ~D (cost model ~(~A~))~%" (length (x86-tiles)) *cost-cpu*)
      (flet ((show (x)
               (let ((*seed* (guest-sample-seed (first x))))
                 (dolist (v (cddr x))
                   (destructuring-bind (cost guards writes assume) v
                     (declare (ignore assume))
                     (format t "~(~A~) [~D]" (first x) cost)
                     (loop with *prove-isa* = (second x)
                           for w in writes for steps in (writes-ssa writes #'write-kind)
                           do (format t " ~S:~{ ~S~}" (car w)
                                      (or steps (list (list :leaf (if (eq (car (cdr w)) :leaf)
                                                                      (second (cdr w))
                                                                      :shared))))))
                     (when guards (format t " when~{ ~S~}" guards))
                     (when (> samples 0)
                       (multiple-value-bind (ok n) (verify-a32 (second x) (first x) v samples)
                         (format t " verified ~D/~D" ok n)))
                     (terpri))))
               nil))
        (if (> samples 0)
            (worker-map #'show padded :what "the a32 plans' samples" :name #'first)
            (mapc #'show padded)))
      (dolist (isa *a32-isas*)
        (let ((mine (remove-if-not (lambda (x) (eq (second x) isa)) padded)))
          (format t "~(~A~): ~D instructions, ~D with native code~%"
                  isa (length mine) (count-if #'cddr mine)))))))

;; the recompiler's plans with no list; a kit searches them ahead (cmake/pairplans.cmake)
(define-auto-pair "a32x86" :guest isa.a32::a32 :guests (isa.a32::a32 isa.a32::t32 isa.a32::t16) :host :x86 :var *a32x86-auto* :parts 8 :strategy :best :limit 3600)
