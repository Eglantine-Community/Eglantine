;;;; spua64.lisp - the SPU on A64: its local code, derived NEON emitters, interpreter entries and run loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The glue of the SPU guest (src/isa/spu) on the A64 host (spua64m.lisp). Its code lives in its 256 KiB
;;;; local store, tracked by content in lcode.lisp (one table instance per local store). Every instruction
;;;; covered by isel:spu-a64-tilings emits native A64/NEON code through emita64.lisp, veca64.lisp and
;;;; spacea64.lisp (with 128-bit GPRs in caller-saved V registers and local-store writes checked against
;;;; tracked code pages); every other instruction calls its decoded interpreter entry directly.

(in-package :rec)

;;; ---- its local code ---------------------------------------------------------------------------

(defun spu-rec-fetch (ls addr)
  "the instruction word at ADDR of the local store LS (big-endian)"
  (declare (type (simple-array (unsigned-byte 8) (262144)) ls) (type u32 addr))
  (logior (ash (aref ls addr) 24) (ash (aref ls (+ addr 1)) 16) (ash (aref ls (+ addr 2)) 8)
          (aref ls (+ addr 3))))

(define-local-code isa.spu::spu
  :machine (let ((s (and (find-package :sys.ps3.lv2) (find-symbol "SPU-MAX" :sys.ps3.lv2))))
             (and s (boundp s) (symbol-value s)))
  :fetch spu-rec-fetch :mem-type (simple-array (unsigned-byte 8) (262144))
  :fast-bits 16 :slot-bits 18 :pool-bits 22)

(defun isa.spu::spu-mem-wrote (cpu addr nbytes)
  (declare (type isa.spu:spu cpu) (type u32 addr nbytes) (ignore cpu))
  (lcode-written addr nbytes))

;;; ---- the guest ---------------------------------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun spu-machine-call-p (insn)
    "does INSN call into the machine (a channel: an effect of a defined function other than a memory write)?"
    (let ((isel::*pure-fns* (isel::guest-readers 'isa.spu::spu)))
      (some (lambda (p)
              (let ((k (car p)))
                (and (consp k) (eq (car k) :effect) (symbolp (second k)) (fboundp (second k))
                     (not (member (symbol-name (second k)) '("SMEM-WRITE" "WMEM-WRITE" "MEM-WRITE")
                                  :test #'string=)))))
            (isel::guest-writes insn (isel::guest-assumptions insn)))))

  (defun spu-ends-block-p (insn)
    "does INSN end a block: it writes npc (DEFCONTROL) or status (DEFEXCEPTIONS), or calls into the machine?"
    (or (spu-machine-call-p insn)
        (let ((ends (list (getf (find-control 'isa.spu::spu) :npc)
                          (core::exct-place (find-exceptions 'isa.spu::spu))))
              (isel::*pure-fns* (isel::guest-readers 'isa.spu::spu)))
          (some (lambda (p) (and (consp (car p)) (eq (caar p) :place) (member (second (car p)) ends :test #'equal)))
                (isel::guest-writes insn (isel::guest-assumptions insn))))))

  (defun spu-no-chain-p (insn)
    "does INSN write a channel (spu-chan-write)? Only channels that can alter the decrementer,
     unmask or raise an event, or drain the MFC queue (0, 1, 2, 7, 21, 26) disable chaining;
     pure state-slot writes (MFC_LSA..TagID, WrTagMask, WrTagUpdate, WrSRR0, mailboxes) chain"
    (let ((isel::*pure-fns* (isel::guest-readers 'isa.spu::spu)))
      (when (some (lambda (p)
                    (let ((k (car p)))
                      (and (consp k) (eq (car k) :effect) (symbolp (second k))
                           (string= (symbol-name (second k)) "SPU-CHAN-WRITE"))))
                  (isel::guest-writes insn (isel::guest-assumptions insn)))
        `(case (ldb (byte 7 7) insn)
           ((,isa.spu::+spu-rdeventstat+ ,isa.spu::+spu-wreventmask+ ,isa.spu::+spu-wreventack+
             ,isa.spu::+spu-wrdec+ ,isa.spu::+mfc-cmd+ ,isa.spu::+mfc-wrliststallack+) t)
           (t nil)))))

  (defun spu-hook-p (insn)
    "no SPU instruction calls the HLE's hooks"
    (declare (ignore insn))
    nil))

;;; ---- lockstep ----------------------------------------------------------------------------------

(declaim (type u8 *spu-rec-enabled* *spu-rec-lockstep*)
         (type u64 *spu-rec-checked* *spu-rec-mismatches* *spu-rec-calls*)
         (type u8 *spu-rec-pre-taken*) (type u32 *spu-rec-pre-word* *spu-rec-pre-index*)
         (type isa.spu:spu *spu-rec-ref* *spu-rec-pre*))
(defparameter *spu-rec-enabled* 1 "0: SPUs run interpreted")
(defparameter *spu-rec-lockstep* 0 "1: every block checked against the interpreter (spu-rec-set-lockstep)")

(defun spu-rec-set-lockstep (v)
  (declare (type u8 v))
  (setq *spu-rec-lockstep* v *lcode-check* v)
  nil)

(defparameter *spu-rec-checked* 0 "blocks checked against the interpreter")
(defparameter *spu-rec-mismatches* 0 "blocks whose state differed from the interpreter's")
(defparameter *spu-rec-calls* 0 "checked blocks that ended by a call into the machine")
(defparameter *spu-rec-ref* (isa.spu:make-spu) "the interpreter's state, in lockstep")
(defparameter *spu-rec-pre* (isa.spu:make-spu) "lockstep: the block's state as its call into the machine began")
(defparameter *spu-rec-pre-taken* 0 "1: the block ran a call into the machine, *spu-rec-pre* its state then")
(defparameter *spu-rec-pre-word* 0 "the word the call's entry was given")
(defparameter *spu-rec-pre-index* 0 "the instruction whose entry the call was")

(define-state-mirror spu-mirror-copy spu-mirror-same isa.spu:spu
  :unchecked (code-pages written-pages wanted-pages rec-spill))

(defmacro spu-step-body (fn)
  "one SPU instruction (its function FN) as spu-step runs it, decoding done, count left to the run loop"
  (let* ((c (find-control 'isa.spu::spu)) (aw (getf c :addr-width)) (ib (getf c :insn-bytes))
         (i (find fn (isa-insn-list 'isa.spu::spu) :key #'insn-fn :test #'equal))
         (call (and i (spu-machine-call-p i))))
    `(with-isa (isa.spu::spu)
       (let ((pc (isa.spu:spu-pc cpu)))
         ,@(when call
             `((unless (= *spu-rec-lockstep* 0)
                 (spu-mirror-copy *spu-rec-pre* cpu)
                 (setf (isa.spu:spu-npc *spu-rec-pre*) (isa.spu:spu-pc *spu-rec-pre*))
                 (setq *spu-rec-pre-taken* 1 *spu-rec-pre-word* insn *spu-rec-pre-index* ,(insn-index i)))))
         (step-begin)
         (,fn cpu insn)
         (step-end)
         (or (not (logtest (isa.spu:spu-status cpu) isa.spu::+spu-running+))
             (/= (isa.spu:spu-pc cpu) (wrap ,aw (+ pc ,ib)))
             (/= (host-lcode-leave) 0))))))

(define-entry spu-rec-step "spu_rec_step" (cpu insn)
  (declare (type isa.spu:spu cpu) (type u32 insn))
  (spu-step-body isa.spu:spu-execute))

(define-entry spu-rec-pre-call "spu_rec_pre_call" (cpu insn)
  (declare (type isa.spu:spu cpu) (type u32 insn))
  (unless (= *spu-rec-lockstep* 0)
    (spu-mirror-copy *spu-rec-pre* cpu)
    (setf (isa.spu:spu-npc *spu-rec-pre*) (isa.spu:spu-pc *spu-rec-pre*))
    (setq *spu-rec-pre-taken* 1 *spu-rec-pre-word* insn *spu-rec-pre-index* (isa.spu:spu-decode insn)))
  nil)

(define-rec-space isa.spu::spu)

(define-rec-guest :spu :isa isa.spu::spu :prefix spu-rec :table :local :decode isa.spu:spu-decode
  :fetch spu-rec-fetch :plans (isel:spu-a64-tilings) :ends-block-p spu-ends-block-p :hook-p spu-hook-p
  :step spu-step-body :step-default spu-rec-step :chain t :no-chain-p spu-no-chain-p
  :call-hook spu-rec-pre-call :call-hook-if (/= *spu-rec-lockstep* 0))

;;; ---- running blocks -----------------------------------------------------------------------------

(defhost host-code-run-spu ((entry u32) (cpu isa.spu:spu)) u32
  (spu-rec-reference-run entry cpu))

(defhost host-code-run-chain-spu ((entry u32) (cpu isa.spu:spu) (left u32)) u32
  (spu-rec-reference-chain entry cpu left))

(declaim (type u8 *spu-ref-normal*))
(defparameter *spu-ref-normal* 0 "reference only: the last block ended normally (its exit may link)")

(defun spu-rec-reference-block (slot cpu)
  (let ((len (aref *lcode-len* slot)) (mask (aref *lcode-mask* slot)) (ls (isa.spu:spu-ls cpu)) (n 0))
    (setq *spu-ref-normal* 1)
    (loop
      (when (>= n len) (return n))
      (let ((leave (spu-rec-step cpu (spu-rec-fetch ls (isa.spu:spu-pc cpu)))))
        (setq n (+ n 1))
        (when (and leave (not (logbitp (- n 1) mask)))
          (setq *spu-ref-normal* 0)
          (return n))))))

(defun spu-rec-reference-chain (entry cpu left)
  (setq *ref-chain-total* 0 *ref-chain-left* left *ref-chain-last* +code-full+ *ref-chain-native* 0)
  (let* ((inst (host-lcode-unit)) (ls (isa.spu:spu-ls cpu)) (slot (lcode-find inst ls (isa.spu:spu-pc cpu))))
    (unless (= (aref *lcode-entry* slot) entry)
      (error "no SPU block at ~X has entry ~D" (isa.spu:spu-pc cpu) entry))
    (loop
      (let* ((mask (aref *lcode-mask* slot)) (n (spu-rec-reference-block slot cpu))
             (native (logcount (if (>= n 64) mask (logand mask (- (ash 1 n) 1))))))
        (when (= *spu-ref-normal* 0)
          (setq *ref-chain-native* (+ *ref-chain-native* native))
          (return (+ *ref-chain-total* n)))
        (setq *ref-chain-total* (+ *ref-chain-total* n) *ref-chain-left* (- *ref-chain-left* n)
              *ref-chain-native* (+ *ref-chain-native* native))
        (if (= (aref *lcode-cell* slot) +code-full+)
            (return *ref-chain-total*)
            (let* ((cell (+ (aref *lcode-cell* slot) (* 2 *ref-chain-inst*)))
                   (pc (isa.spu:spu-pc cpu))
                   (base (* *ref-chain-inst* 64))
                   (c (if (and (/= (aref *ref-link-entry* cell) 0) (/= (aref *ref-link-pc* cell) pc))
                          (+ cell 1)
                          cell))
                   (e (aref *ref-link-entry* c))
                   (le (aref *ref-link-epoch* c))
                   (pages (aref *ref-link-pages* c))
                   (p0 (logand pages #xFF))
                   (p1 (ash pages -8)))
              (if (and (/= e 0)
                       (= (aref *ref-link-pc* c) pc)
                       (<= (aref *lcode-stamp* (+ base p0)) le)
                       (<= (aref *lcode-stamp* (+ base p1)) le)
                       (<= (aref *ref-link-len* c) *ref-chain-left*))
                  (progn
                    (setq slot (lcode-find inst ls pc))
                    (unless (= (aref *lcode-entry* slot) (- e 1))
                      (error "the SPU link at ~X names entry ~D, the block there has ~D" pc (- e 1)
                             (aref *lcode-entry* slot))))
                  (progn (setq *ref-chain-last* c)
                         (return *ref-chain-total*)))))))))

(defun spu-rec-link-pending (inst pc slot)
  (declare (type u32 inst pc slot))
  (let ((cell (host-rec-pending-cell)))
    (when (and (/= cell +code-full+) (= pc (host-rec-pending-pc)) (= (host-rec-pending-gen) *rec-gen*))
      (let* ((len (aref *lcode-len* slot))
             (end (+ pc (- (* +lcode-insn-bytes+ len) 1)))
             (p0 (ash (logand pc +lcode-addr-mask+) (- +lcode-page-shift+)))
             (p1 (ash (logand end +lcode-addr-mask+) (- +lcode-page-shift+))))
        (declare (type u32 len end p0 p1))
        (host-code-link-own cell (aref *lcode-entry* slot) pc len (aref *lcode-epoch* inst)
                            (logior p0 (ash p1 8))))))
  (host-rec-pending-set +code-full+ 0 0)
  nil)

(defun spu-rec-reference-run (entry cpu)
  (let* ((ls (isa.spu:spu-ls cpu)) (pc (isa.spu:spu-pc cpu))
         (slot (lcode-find (host-lcode-unit) ls pc)) (len (aref *lcode-len* slot)) (n 0))
    (unless (= (aref *lcode-entry* slot) entry)
      (error "no SPU block at ~X has entry ~D" pc entry))
    (loop
      (when (>= n len) (return n))
      (setq n (+ n 1))
      (when (spu-rec-step cpu (spu-rec-fetch ls (isa.spu:spu-pc cpu))) (return n)))))

(defun spu-rec-check (cpu k)
  (declare (type isa.spu:spu cpu) (type u32 k))
  (let* ((inst (host-lcode-unit)) (call (= *spu-rec-pre-taken* 1))
         (pc (isa.spu:spu-pc *spu-rec-ref*))
         (word (if call (spu-rec-fetch (isa.spu:spu-ls *spu-rec-pre*) (isa.spu:spu-pc *spu-rec-pre*)) 0))
         (same-call (or (not call)
                        (and (= *spu-rec-pre-word* word) (= *spu-rec-pre-index* (isa.spu:spu-decode word))))))
    (declare (type u32 pc word))
    (host-lcode-arm +lcode-none+)
    (setq *spu-rec-pre-taken* 0)
    (dotimes (j (if call (- k 1) k)) (isa.spu:spu-step *spu-rec-ref*))
    (host-lcode-arm inst)
    (setq *spu-rec-checked* (wrap 64 (+ *spu-rec-checked* 1)))
    (when call
      (setq *spu-rec-calls* (wrap 64 (+ *spu-rec-calls* 1)))
      (setf (isa.spu:spu-insn-count *spu-rec-pre*) (wrap 64 (+ (isa.spu:spu-insn-count *spu-rec-pre*) (- k 1)))))
    (unless same-call
      (host-write-string "lockstep: the call at ") (host-write-hex (isa.spu:spu-pc *spu-rec-pre*) 5)
      (host-write-string " ran instruction ") (host-write-udec *spu-rec-pre-index*)
      (host-write-string " with word ") (host-write-hex *spu-rec-pre-word* 8)
      (host-write-string "; the word there is ") (host-write-hex word 8)
      (host-write-string ", instruction ") (host-write-udec (isa.spu:spu-decode word)) (host-newline))
    (unless (and same-call (spu-mirror-same (if call *spu-rec-pre* cpu) *spu-rec-ref*))
      (host-write-string "lockstep: SPU ") (host-write-udec inst)
      (host-write-string ", the block at ") (host-write-hex pc 5)
      (host-write-string ", ") (host-write-udec k) (host-write-string " instructions")
      (when call (host-write-string ", up to its call"))
      (host-newline)
      (setq *spu-rec-mismatches* (wrap 64 (+ *spu-rec-mismatches* 1)))
      (unless call (spu-mirror-copy cpu *spu-rec-ref*))
      (lcode-bump inst)))
  nil)

(defun spu-rec-chain-budget (cpu len avail)
  "instruction budget for a chain starting with a block of LEN instructions within AVAIL
   (pure read of CPU state; allows chaining when ie = 1 if no event is pending and caps at
   decrementer underflow)"
  (declare (type isa.spu:spu cpu) (type u32 len) (type u64 avail))
  (let ((cap (min avail #xFFFFFFFF))
        (mask (isa.spu:spu-event-mask cpu)))
    (declare (type u32 cap mask))
    (cond
      ((/= (logand (isa.spu:spu-event-stat cpu) mask) 0) len)
      ((and (logtest mask isa.spu:+spu-event-tm+) (= (isa.spu:spu-dec-frozen cpu) 0))
       (let ((rem (wrap 64 (- (isa.spu:spu-dec cpu)
                              (wrap 64 (- (isa.spu:spu-timebase cpu) (isa.spu:spu-dec-tb cpu)))))))
         (declare (type u64 rem))
         (if (/= (ash rem -32) 0)
             len
             (let ((until (if (>= rem #xFFFFFFFE) #xFFFFFFFF (+ (wrap 32 rem) 1))))
               (declare (type u32 until))
               (min cap (max len until))))))
      (t cap))))

(defun spu-rec-run (cpu inst limit)
  "isa.spu:spu-run's contract with recompiled A64 blocks, INST its local store's instance"
  (declare (type isa.spu:spu cpu) (type u32 inst) (type u64 limit))
  (isa.spu:spu-resume cpu)
  (host-lcode-arm inst)
  (host-rec-pending-set +code-full+ 0 0)
  (let ((ran 0) (ls (isa.spu:spu-ls cpu)))
    (declare (type u64 ran))
    (loop while (and (logtest (isa.spu:spu-status cpu) isa.spu::+spu-running+) (< ran limit)) do
      (when (= (isa.spu:spu-ie cpu) 1) (isa.spu:spu-take-interrupt cpu))
      (let* ((pc (isa.spu:spu-pc cpu))
             (slot (spu-rec-lookup inst ls pc))
             (len (aref *lcode-len* slot)))
        (setf (isa.spu:spu-code-pages cpu) (aref *lcode-pages* inst))
        (if (<= len (- limit ran))
            (progn
              (when (= *spu-rec-lockstep* 1) (spu-mirror-copy *spu-rec-ref* cpu))
              (spu-rec-link-pending inst pc slot)
              (host-code-chain-ctx inst *lcode-stamp*)
              (let ((k (host-code-run-chain-spu (aref *lcode-entry* slot) cpu
                                                (spu-rec-chain-budget cpu len (- limit ran)))))
                (declare (type u32 k))
                (host-rec-count-add +lcode-count-entered+ 1)
                (host-rec-count-add +lcode-count-ran+ k)
                (host-rec-count-add +lcode-count-ran-native+ (host-code-chain-native))
                (when (> k len) (host-rec-count-add +lcode-count-linked+ 1))
                ;; in lockstep, do not link past a block that ran a machine call: spu-rec-check checks up to the
                ;; call and must not re-run an earlier call through a chain
                (host-rec-pending-set (if (and (= *spu-rec-lockstep* 1) (= *spu-rec-pre-taken* 1))
                                          +code-full+ (host-code-last-cell))
                                      (isa.spu:spu-pc cpu) *rec-gen*)
                (setf (isa.spu:spu-insn-count cpu) (wrap 64 (+ (isa.spu:spu-insn-count cpu) k)))
                (host-lcode-leave-set 0)
                (when (= *spu-rec-lockstep* 1) (spu-rec-check cpu k))
                (setq ran (+ ran k))))
            (let ((n 0))
              (declare (type u32 n))
              (loop
                (let ((p0 (isa.spu:spu-pc cpu)))
                  (isa.spu:spu-step cpu)
                  (setq n (+ n 1) ran (+ ran 1))
                  (when (or (>= n len) (>= ran limit) (/= (host-lcode-leave) 0)
                            (not (logtest (isa.spu:spu-status cpu) isa.spu::+spu-running+))
                            (/= (isa.spu:spu-pc cpu) (logand (+ p0 +lcode-insn-bytes+) +lcode-addr-mask+)))
                    (return))))
              (host-lcode-leave-set 0)))))
    (setf (aref *lcode-touched* inst) (logior (aref *lcode-touched* inst) (isa.spu:spu-written-pages cpu))
          (isa.spu:spu-written-pages cpu) 0)
    (host-lcode-arm +lcode-none+)
    ran))

;;; ---- the PS3 HLE's SPU pool, when it is in the build (spu.lisp) -----------------------------

(defmacro define-spu-hle-hooks ()
  (let ((slice (and (find-package :sys.ps3.lv2) (find-symbol "SPU-EXEC-SLICE" :sys.ps3.lv2)))
        (changed (and (find-package :sys.ps3.lv2) (find-symbol "SPU-LS-CHANGED" :sys.ps3.lv2))))
    `(progn
       ,@(when (and slice (fboundp slice))
           `((defun ,slice (slot cpu budget)
               (declare (type u32 slot) (type isa.spu:spu cpu) (type u64 budget))
               (if (= *spu-rec-enabled* 0)
                   (isa.spu:spu-run cpu budget)
                   (spu-rec-run cpu slot budget)))))
       ,@(when (and changed (fboundp changed))
           `((defun ,changed (slot addr nbytes)
               (declare (type u32 slot addr nbytes))
               (lcode-wrote slot addr nbytes)
               nil))))))

(define-spu-hle-hooks)
