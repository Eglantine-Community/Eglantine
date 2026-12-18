;;;; spui386.lisp - the SPU on IA-32: its local code, its interpreter entries and its run loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The glue of the SPU guest (src/isa/spu) on the IA-32 host, for the PS3
;;;; on MS-DOS, with its register map (spui386m.lisp). It is spux86.lisp's
;;;; (the x86-64 glue) with these differences:
;;;;
;;;;  - the plans are isel:spu-host-tilings :i386 (src/isel/guest-spu.lisp): a
;;;;    128-bit register as four 32-bit words. The isel's strided word leaves
;;;;    (:reg f) / (:reg (+ off f)) and targets (:gpr ..) / (:gpr-then ..) /
;;;;    (:gpr-seq ..) become gen.lisp's (:word n) and (:word-then n) here
;;;;    (SPU-I386-PLANS): word n at byte 4n of the state's register file
;;;;    (emit.lisp, rec-word-in, rec-word-out);
;;;;  - the local store's loads are native (space.lisp's IA-32 operand
;;;;    [context + the store + address]); its stores, the floats, and every
;;;;    instruction the words do not describe run in the interpreter, called
;;;;    from the block;
;;;;  - no links: emit.lisp's exit link sequence (rec-emit-link) has an
;;;;    IA-32 way for an address table's blocks (the PPU's), not for a
;;;;    local table's (a cell per instance, its epoch and page stamps), so
;;;;    the blocks are run one at a time (host-code-run-spu) and every exit
;;;;    returns to the run loop.
;;;;
;;;; spux86.lisp's header says what spu-rec-run, the lockstep check and the
;;;; counters do; they are the same here.

(in-package :rec)

;;; ---- its local code ---------------------------------------------------------------------------

(defun spu-rec-fetch (ls addr)
  "the instruction word at ADDR of the local store LS (big-endian)"
  (declare (type (simple-array (unsigned-byte 8) (262144)) ls) (type u32 addr))
  (logior (ash (aref ls addr) 24) (ash (aref ls (+ addr 1)) 16) (ash (aref ls (+ addr 2)) 8)
          (aref ls (+ addr 3))))

;; one table instance per local store; with the PS3's HLE in the build, its
;; SPU pool must fit (spu.lisp's SPU-MAX), or the build stops
(define-local-code isa.spu::spu
  :machine (let ((s (and (find-package :sys.ps3.lv2) (find-symbol "SPU-MAX" :sys.ps3.lv2))))
             (and s (boundp s) (symbol-value s)))
  :fetch spu-rec-fetch :mem-type (simple-array (unsigned-byte 8) (262144)))

;; an SPU instruction's own write into its local store (a store, the MFC's
;; DMA), through the space's write hook (defmem spu): a write that hits a
;; block of the running instance makes the block leave after it
(defun isa.spu::spu-mem-wrote (cpu addr nbytes)
  (declare (type isa.spu:spu cpu) (type u32 addr nbytes) (ignore cpu))
  (lcode-written addr nbytes))

;;; ---- the guest ---------------------------------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun spu-machine-call-p (insn)
    "does INSN call into the machine (a channel: an effect of a defined
     function other than a memory write)? (spux86.lisp)"
    (let ((isel::*pure-fns* (isel::guest-readers 'isa.spu::spu)))
      (some (lambda (p)
              (let ((k (car p)))
                (and (consp k) (eq (car k) :effect) (symbolp (second k)) (fboundp (second k))
                     (not (member (symbol-name (second k)) '("SMEM-WRITE" "WMEM-WRITE" "MEM-WRITE")
                                  :test #'string=)))))
            (isel::guest-writes insn (isel::guest-assumptions insn)))))

  (defun spu-ends-block-p (insn)
    "does INSN end a block: it writes npc (DEFCONTROL) or the status
     (DEFEXCEPTIONS' place: a stop, a halt, which the run loop reads), or it
     calls into the machine (spu-machine-call-p)? (spux86.lisp)"
    (or (spu-machine-call-p insn)
        (let ((ends (list (getf (find-control 'isa.spu::spu) :npc)
                          (core::exct-place (find-exceptions 'isa.spu::spu))))
              (isel::*pure-fns* (isel::guest-readers 'isa.spu::spu)))
          (some (lambda (p) (and (consp (car p)) (eq (caar p) :place) (member (second (car p)) ends :test #'equal)))
                (isel::guest-writes insn (isel::guest-assumptions insn))))))

  (defun spu-hook-p (insn)
    "no SPU instruction calls the HLE's hooks"
    (declare (ignore insn))
    nil)

  (defun spu-i386-word-form (x)
    "X, a part of an isel variant, with its strided word leaves and targets in
     gen.lisp's terms: (:reg f) / (:reg (+ (* k 128) f)) -> (:word (+ (* 4 f) k)),
     (:gpr ...) -> (:word ...), (:gpr-then ...) / (:gpr-seq ...) -> (:word-then ...)."
    (labels ((word-index (arg)
               (cond ((integerp arg) (* 4 arg))
                     ((symbolp arg) `(* 4 ,arg))
                     ((and (consp arg) (eq (car arg) '+) (= (length arg) 3))
                      (let* ((a (second arg)) (b (third arg))
                             (off (cond ((integerp a) a) ((integerp b) b)))
                             (f (cond ((integerp a) b) ((integerp b) a))))
                        (cond ((and off (symbolp f) (zerop (mod off 128)))
                               (let ((k (floor off 128)))
                                 (if (= k 0) `(* 4 ,f) `(+ (* 4 ,f) ,k))))
                              ((and (consp a) (eq (car a) '*) (= (length a) 3)
                                    (integerp (second a)) (eql (third a) 128) (symbolp b))
                               (let ((k (second a)))
                                 (if (= k 0) `(* 4 ,b) `(+ (* 4 ,b) ,k))))
                              ((and (consp a) (eq (car a) '*) (= (length a) 3)
                                    (eql (second a) 128) (integerp (third a)) (symbolp b))
                               (let ((k (third a)))
                                 (if (= k 0) `(* 4 ,b) `(+ (* 4 ,b) ,k))))
                              (t arg))))
                     (t arg))))
      (cond ((atom x) x)
            ((eq (car x) 'quote) x)
            ((and (eq (car x) :reg) (consp (cdr x)))
             (list :word (word-index (second x))))
            ((eq (car x) :gpr)
             (list :word (word-index (second x))))
            ((member (car x) '(:gpr-then :gpr-seq))
             (list :word-then (word-index (second x))))
            (t (cons (spu-i386-word-form (car x)) (spu-i386-word-form (cdr x)))))))

  (defun spu-i386-unmapped-slot-p (x slots32)
    "True if X targets or reads a :slot not in SLOTS32 (e.g., 128-bit fpscr and
     its synthetic multi-limb fpscr-hi/l2/l3 slots, or 8-bit ie), or a native
     :call (emitx86.lisp does not lower defcall on IA-32 yet)."
    (cond ((atom x) nil)
          ((eq (car x) 'quote) nil)
          ((member (car x) '(:call :call-arg :call-result)) t)
          ((and (eq (car x) :slot) (consp (cdr x)) (symbolp (second x)))
           (not (member (second x) slots32)))
          (t (or (spu-i386-unmapped-slot-p (car x) slots32)
                 (spu-i386-unmapped-slot-p (cdr x) slots32)))))

  (defun spu-i386-plans ()
    "isel's SPU -> IA-32 plans (isel:spu-host-tilings :i386) in gen.lisp's terms"
    (let ((slots32 (loop for (s . w) in (isel::guest-slots 'isa.spu::spu)
                         when (eql w 32) collect s)))
      (loop for (name . variants) in (isel:spu-host-tilings :i386)
            for kept = (remove-if (lambda (v) (spu-i386-unmapped-slot-p v slots32)) variants)
            when kept collect (cons name (mapcar #'spu-i386-word-form kept))))))

;;; ---- lockstep ----------------------------------------------------------------------------------

(declaim (type u8 *spu-rec-enabled* *spu-rec-lockstep*)
         (type u64 *spu-rec-checked* *spu-rec-mismatches* *spu-rec-calls*)
         (type u8 *spu-rec-pre-taken*) (type u32 *spu-rec-pre-word* *spu-rec-pre-index*)
         (type isa.spu:spu *spu-rec-ref* *spu-rec-pre*))
(defparameter *spu-rec-enabled* 1 "0: SPUs run interpreted")
(defparameter *spu-rec-lockstep* 0 "1: every block checked against the interpreter (spu-rec-set-lockstep)")

(defun spu-rec-set-lockstep (v)
  "lockstep on (V 1) or off, the table's compare on every entry with it: set
   before any SPU runs, so the run loops of several threads only read them"
  (declare (type u8 v))
  (setq *spu-rec-lockstep* v *lcode-check* v)
  nil)
(defparameter *spu-rec-checked* 0 "blocks checked against the interpreter")
(defparameter *spu-rec-mismatches* 0 "blocks whose state differed from the interpreter's")
(defparameter *spu-rec-calls* 0
  "of the blocks checked, those that ended by a call into the machine: checked up to the call")
(defparameter *spu-rec-ref* (isa.spu:make-spu) "the interpreter's state, in lockstep")
(defparameter *spu-rec-pre* (isa.spu:make-spu) "lockstep: the block's state as its call into the machine began")
(defparameter *spu-rec-pre-taken* 0 "1: the block ran a call into the machine, *spu-rec-pre* its state then")
(defparameter *spu-rec-pre-word* 0 "the word the call's entry was given")
(defparameter *spu-rec-pre-index* 0 "the instruction whose entry the call was")

(define-state-mirror spu-mirror-copy spu-mirror-same isa.spu:spu
  ;; the write filter's pages (defmem spu): the run loop's, which an interpreter alone keeps none of; the
  ;; recompiler's spill area
  :unchecked (code-pages written-pages wanted-pages rec-spill))

(defmacro spu-step-body (fn)
  "one SPU instruction (its function FN) as spu-step runs it, the decoding
   done, its count left to the run loop: true when the block must be left
   (spux86.lisp)"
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

;; a word that is no instruction: executed (an invalid one halts the SPU)
(define-entry spu-rec-step "spu_rec_step" (cpu insn)
  (declare (type isa.spu:spu cpu) (type u32 insn))
  (spu-step-body isa.spu:spu-execute))

;; its local store in recompiled code: (:smem form) operands (space.lisp)
(define-rec-space isa.spu::spu)

(define-rec-guest :spu :isa isa.spu::spu :prefix spu-rec :table :local :decode isa.spu:spu-decode
  :fetch spu-rec-fetch :plans (spu-i386-plans) :ends-block-p spu-ends-block-p :hook-p spu-hook-p
  :step spu-step-body :step-default spu-rec-step :chain nil)

;;; ---- running blocks -----------------------------------------------------------------------------

;; a block of SPU code: uint32_t (*)(spu *cpu, uint8_t *mem) -> the
;; instructions run; the reference interprets the block's words with the
;; block's exit rules, for a Lisp that runs no machine code
(defhost host-code-run-spu ((entry u32) (cpu isa.spu:spu)) u32
  (spu-rec-reference-run entry cpu))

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
  "lockstep: the interpreter runs the K instructions the block ran from the
   state before it; any slot that differs is said and counted, and the run
   goes on from the interpreter's state (spux86.lisp's spu-rec-check)"
  (declare (type isa.spu:spu cpu) (type u32 k))
  (let* ((inst (host-lcode-unit)) (call (= *spu-rec-pre-taken* 1))
         (pc (isa.spu:spu-pc *spu-rec-ref*))
         (word (if call (spu-rec-fetch (isa.spu:spu-ls *spu-rec-pre*) (isa.spu:spu-pc *spu-rec-pre*)) 0))
         (same-call (or (not call)
                        (and (= *spu-rec-pre-word* word) (= *spu-rec-pre-index* (isa.spu:spu-decode word))))))
    (declare (type u32 pc word))
    ;; the interpreter's own writes are not the run's: no epoch moves for them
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

(defun spu-rec-native-of (slot k)
  "of the first K instructions of the block in SLOT, the native ones"
  (declare (type u32 slot k))
  (let ((mask (aref *lcode-mask* slot)))
    (logcount (if (>= k 64) mask (logand mask (- (ash 1 k) 1))))))

(defun spu-rec-run (cpu inst limit)
  "isa.spu:spu-run's contract with recompiled blocks, INST its local store's instance"
  (declare (type isa.spu:spu cpu) (type u32 inst) (type u64 limit))
  (isa.spu:spu-resume cpu)
  (host-lcode-arm inst)
  (let ((ran 0) (ls (isa.spu:spu-ls cpu)))
    (declare (type u64 ran))
    (loop while (and (logtest (isa.spu:spu-status cpu) isa.spu::+spu-running+) (< ran limit)) do
      ;; an interrupt is taken between two blocks: every branch and every
      ;; channel instruction ends one (spu-ends-block-p)
      (when (= (isa.spu:spu-ie cpu) 1) (isa.spu:spu-take-interrupt cpu))
      (let* ((pc (isa.spu:spu-pc cpu))
             (slot (spu-rec-lookup inst ls pc))
             (len (aref *lcode-len* slot)))
        ;; the stores' write filter reads the instance's code pages from the state (defmem spu)
        (setf (isa.spu:spu-code-pages cpu) (aref *lcode-pages* inst))
        (if (<= len (- limit ran))
            (progn
              (when (= *spu-rec-lockstep* 1) (spu-mirror-copy *spu-rec-ref* cpu))
              (let ((k (host-code-run-spu (aref *lcode-entry* slot) cpu)))
                (declare (type u32 k))
                (host-rec-count-add +lcode-count-entered+ 1)
                (host-rec-count-add +lcode-count-ran+ k)
                (host-rec-count-add +lcode-count-ran-native+ (spu-rec-native-of slot k))
                (setf (isa.spu:spu-insn-count cpu) (wrap 64 (+ (isa.spu:spu-insn-count cpu) k)))
                (host-lcode-leave-set 0)
                (when (= *spu-rec-lockstep* 1) (spu-rec-check cpu k))
                (setq ran (+ ran k))))
            ;; less budget than the block: the interpreter, up to the budget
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
    ;; the pages the stores wrote go back to the table's (place.lisp prices them)
    (setf (aref *lcode-touched* inst) (logior (aref *lcode-touched* inst) (isa.spu:spu-written-pages cpu))
          (isa.spu:spu-written-pages cpu) 0)
    (host-lcode-arm +lcode-none+)
    ran))

;;; ---- the PS3 HLE's SPU pool, when it is in the build (spu.lisp) -----------------------------

;; its slice runs the slot's SPU through blocks, and its writes into a
;; slot's local store are told to the table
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

;;; ---- a build with no PPU glue on this host ------------------------------------------------------

;; the PS3's entry (src/sys/ps3/recglue.lisp) sets the PPU's switch,
;; *rec-enabled*, which the PPU's glue defines. A build whose PPU has no
;; IA-32 glue yet runs it in its interpreter; the switch is then this one,
;; which nothing reads (the test vehicle of docs/run.md's PS3 on MS-DOS)
(defmacro define-spu-i386-ppu-switch ()
  (unless (boundp '*rec-enabled*)
    '(defparameter *rec-enabled* 0 "the PPU's switch: no PPU glue in the build, so the PPU is interpreted")))

(define-spu-i386-ppu-switch)
