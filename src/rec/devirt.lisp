;;;; devirt.lisp - virtual calls made known: a fold over any ISA's description, the RTTI reader's facts.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The solver strategy "devirtualisation" (docs/rec.md, "Solver
;;;; strategies"), the same for every guest. A virtual call loads the vptr
;;;; from an object, loads a slot from the vptr, and branches to it; where the
;;;; vptr is known the target is, as the vtable is read-only data
;;;; (docs/relaxations.md). Nothing here names an ISA, a compiler or a
;;;; console: what an instruction does is its description's (isel's
;;;; GUEST-WRITES, the symexec of its semantics: which registers it writes,
;;;; from which registers, fields and memory reads, under which tests), and
;;;; what a vtable is the ABI's object model's (src/core/abi.lisp, read by the
;;;; RTTI reader of src/core/rtti.lisp).
;;;;
;;;;   (define-rec-devirt PREFIX :isa ISA :decode DECODER :rtti RT :abi ABI [:gprs G])
;;;;
;;;; makes a forward fold over instructions as a translator's first pass
;;;; reads them, named from PREFIX: (PREFIX-BEGIN) at a block's start,
;;;; (PREFIX-STEP INSN PC) for each instruction -> the decision at an
;;;; indirect branch through a slot (0 none, else RT-DEVIRT's: 1 direct, 2
;;;; guarded on the vptr, 3 guarded on the slot's value; the target and the
;;;; guard in RT-TARGET, RT-GUARD), and counts. RT is the prefix of the
;;;; machine's DEFINE-RTTI; G the GPRs (the ISA's :gpr file's count by
;;;; default). The fold's cells are the GPRs and the registers of one
;;;; register an indirect branch reads (a link or count register: a call
;;;; through CTR is a copy to CTR, then a branch through it). What it keeps,
;;;; for each cell:
;;;;
;;;;   - a value known at translation time (an expression of the fields, the
;;;;     pc and known cells; a load from read-only data at a known address:
;;;;     its word);
;;;;   - a vptr: a load of a pointer at the object model's :vptr offset from a
;;;;     cell, its value proven (a constructor's store of a vtable's address
;;;;     to that object in the block, or a word of read-only data) or seen
;;;;     (the object's address known: its word read now; the call guarded);
;;;;   - a slot: a load of a pointer at an offset from a vptr (or from a known
;;;;     vtable address), with that vptr's fact;
;;;;   - an entry, where the ABI's function pointer is a descriptor's address
;;;;     (:kind :descriptor, ELFv1's OPD): the word at the descriptor's :entry
;;;;     offset loaded from a slot, the code; the branch is through it, and a
;;;;     branch through the slot's own word is refused (a descriptor is no
;;;;     code).
;;;;
;;;; A copy of a cell (a move, one of two equal register fields or'ed) keeps
;;;; its facts. A store of a known vtable address at the :vptr offset from a
;;;; cell is a constructor's: a later vptr load from that cell has the value,
;;;; proven, until the cell is written, a store over the vptr's bytes, or a
;;;; store through another cell (which may alias it). An instruction that
;;;; writes a cell from what the fold does not know makes it unknown, and one
;;;; that calls what its description does not give (an effect) makes every
;;;; cell unknown. A write the instruction makes under a test its word does
;;;; not decide (a condition on flags) makes the cell unknown; a branch under
;;;; one is decided for where it is taken. A register field holding a value
;;;; the description tests for (A64's 31, PowerPC's (RA|0)) has a reading of
;;;; its own; two at once make what the instruction writes unknown.
;;;;
;;;; At an indirect branch through a cell that holds a slot (an entry), the
;;;; decision is RT-DEVIRT's, and the branch's own expression of the cell (a
;;;; mask of its low bits) is computed on the word the cell holds where the
;;;; target is taken (PREFIX-CVAL): a target other than the slot's code is
;;;; refused. Where the ABI's function pointer carries a mode bit (:mode-bit
;;;; B, A32/T32 interworking), that word is the slot's own, read from the
;;;; vtable the decision names (from every vtable that has the slot when it
;;;; names none, refused where their bit B differs); the branch must write
;;;; other state from the cell alone that changes with bit B (BX's CPSR.T),
;;;; and PREFIX-MODE is then bit B, the target's instruction set; a branch
;;;; that selects none (no interworking) is refused. A refusal is named in
;;;; PREFIX-REFUSED (*DV-REFUSALS*: 1 target, 2 descriptor, 3 mode), with
;;;; the value given and the one it should have been in PREFIX-GIVEN and
;;;; PREFIX-ACTIVE; the step then gives 0, counted among the none and in
;;;; PREFIX-COUNTS's last entry.
;;;;
;;;; The decision then feeds the same call decision as any statically known
;;;; call (dethunking, an :inline hook's plan, a :via :vtable hook's slot):
;;;; the target is a guest address like a BL's. The host code of a guarded
;;;; call (compare, direct call, the indirect one where it differs) is each
;;;; host's emitter's (docs/todo.md, "Shared hooks").

(in-package :rec)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun dv-name (prefix s) (intern (format nil "~A-~A" (symbol-name prefix) s) :rec))

  (defun dv-mem-read-p (x)
    "is X a read of guest memory in core's vocabulary, (WMEM-READ n a) or (MEM-READ n a)?"
    (and (consp x) (symbolp (car x)) (member (symbol-name (car x)) '("WMEM-READ" "MEM-READ") :test #'string=)))

  (defun dv-mem-write-key-p (k)
    (and (consp k) (eq (car k) :effect) (symbolp (second k))
         (member (symbol-name (second k)) '("WMEM-WRITE" "MEM-WRITE") :test #'string=)))

  (defun dv-state-read-p (x pc)
    "does X read state other than GPRs and the pc (a form (accessor cpu)), a function's result unknown?"
    (cond ((atom x) nil)
          ((equal x pc) nil)
          ((eq (car x) :reg) nil)
          ((eq (car x) 'quote) nil)
          ((and (= (length x) 2) (symbolp (second x)) (string= (symbol-name (second x)) "CPU")) t)
          ((member (car x) '(:rf :flag :unknown)) t)
          (t (some (lambda (y) (dv-state-read-p y pc)) (cdr x)))))

  (defun dv-regs (x)
    "the GPRs X reads ((:reg F) -> F, a field or a number)"
    (cond ((atom x) nil)
          ((eq (car x) :reg) (list (second x)))
          (t (remove-duplicates (append (dv-regs (car x)) (dv-regs (cdr x))) :test #'equal))))

  (defun dv-sub (x pc kv &optional zero)
    "X with each (:reg F) the fold's value (ZERO's register 0), the pc form PC as the variable pc"
    (cond ((atom x) x)
          ((equal x pc) 'pc)
          ((eq (car x) :reg) (if (equal (second x) zero) 0 `(aref ,kv ,(second x))))
          ((eq (car x) 'quote) x)
          (t (cons (dv-sub (car x) pc kv zero) (dv-sub (cdr x) pc kv zero)))))

  (defun dv-find-read (x)
    "the memory reads in X"
    (cond ((atom x) nil)
          ((dv-mem-read-p x) (list x))
          (t (append (dv-find-read (car x)) (dv-find-read (cdr x))))))

  (defun dv-classify (insn pc)
    "what the fold makes of INSN (header), from its description: (:value F E) (:load F BITS ADDR BASE)
     (:store BITS ADDR BASE VALUE-REG) (:branch F) with :also (the other GPRs written), or (:other GPRS ALL)"
    (let* ((w (ignore-errors (isel::guest-writes insn (isel::guest-assumptions insn))))
           (w (remove-if (lambda (x) (and (consp (car x)) (eq (car (car x)) :effect) (consp (cdr x))
                                          (= (length (cdr x)) 2) (symbolp (second (cdr x)))
                                          (string= (symbol-name (second (cdr x))) "CPU")))
                         w))
           (regw (remove-if-not (lambda (x) (and (consp (car x)) (eq (car (car x)) :reg))) w))
           (npc-place (list :place (getf (find-control (insn-isa insn) nil) :npc)))
           (npc (find npc-place w :key #'car :test #'equal))
           (mw (remove-if-not (lambda (x) (dv-mem-write-key-p (car x))) w))
           (rest (remove-if (lambda (x) (or (member x regw) (eq x npc) (member x mw))) w))
           (gprs (remove-duplicates (mapcar (lambda (x) (second (car x))) regw) :test #'equal))
           (all (or (null w) (some (lambda (x) (eq (cdr x) :unknown)) w) rest)))
      (flet ((strip (e) (loop while (and (consp e) (member (car e) '(wrap ldb)) (= (length e) 3)
                                         (or (integerp (second e)) (consp (second e))))
                              do (setq e (third e)))
                         e)
             (other () (list :other gprs (and all t))))
        (cond
          (all (other))
          ;; an indirect branch: the next pc a GPR's value
          ((and npc (let ((e (strip (cdr npc)))) (and (consp e) (eq (car e) :reg) (null mw))))
           (list :branch (second (strip (cdr npc))) :also gprs))
          (npc (other))
          ;; a store of one GPR's value at an address of one GPR (a writeback of the base besides)
          ((and (= (length mw) 1) (<= (length regw) 1))
           (let* ((e (cdr (first mw))) (bits (second e)) (addr (third e)) (val (strip (fourth e)))
                  (base (dv-regs addr)))
             (if (and (integerp bits) (= (length base) 1) (consp val) (eq (car val) :reg)
                      (not (dv-state-read-p addr pc)) (null (dv-find-read addr)))
                 (list :store bits addr (first base) (second val) :also gprs)
                 (other))))
          (mw (other))
          ;; one GPR's value from one memory read at an address of one GPR (a writeback besides)
          ((and regw (<= (length regw) 2)
                (let ((loads (remove-if-not (lambda (x) (dv-find-read (cdr x))) regw)))
                  (and (= (length loads) 1)
                       (let* ((x (first loads)) (rd (dv-find-read (cdr x))))
                         (and (= (length rd) 1) (integerp (second (first rd)))
                              (= (length (dv-regs (third (first rd)))) 1)
                              (null (dv-regs (subst 0 (first rd) (cdr x) :test #'equal)))
                              (not (dv-state-read-p (third (first rd)) pc)))))))
           (let* ((x (find-if (lambda (x) (dv-find-read (cdr x))) regw)) (rd (first (dv-find-read (cdr x)))))
             (list :load (second (car x)) (second rd) (third rd) (first (dv-regs (third rd)))
                   :also (remove (second (car x)) gprs :test #'equal))))
          ;; one GPR's value, an expression of the fields, the pc and GPRs
          ((and (= (length regw) 1) (not (dv-state-read-p (cdr (first regw)) pc)) (null (dv-find-read (cdr (first regw)))))
           (list :value (second (car (first regw))) (cdr (first regw))))
          (t (other)))))))

;;; ---- an instruction read for the fold: its writes, split on the tests its fields decide ----------------------
;;; DV-READINGS reads each instruction from its description (the header): its writes under isel's base
;;; assumptions with the flag fields left free, a trap's condition taken as not holding (SYMEXEC-TRAPS: a block
;;; ends at a trap), the branches of a test on fields where the body raises left out as static guards, and a store
;;; a test guards kept as (if test store :none). DV-SPLIT lifts the tests the fields decide to a tree, so that each
;;; leaf is one shape of the instruction (PowerPC's mtspr: which SPR; bcctr: LK; A32's P, U, W). A leaf's write is
;;; then read as conditional where its value is (if TEST new old) on a TEST the fields do not decide alone (A32's
;;; condition, PowerPC's BO and CR bit): a helper made from the test (DV-TRI-TREE) decides it per word where its
;;; fields can (A32's AL, BO's "branch always"), else the write may or may not happen. A register field holding a
;;; value the description tests for has a reading of its own (PowerPC's (RA|0), A64's 31): (li rD, imm) is addi
;;; with RA 0, a constant. A write the fold never reads (a flag, an FP or vector register) is left out first, and a
;;; value read from state no cell holds is :unknown before the split (DV-LEAN), so a vector instruction is not split.

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *dv-refusals* '("" "target" "descriptor" "mode")
    "the names of the fold's refusals, by their number in PREFIX-REFUSED (the header): 1 the branch's target, its
     expression of the slot's word, is not the slot's code; 2 a branch through a slot's word where the ABI's function
     pointer is a descriptor's address (the code is its entry); 3 where the ABI's function pointer carries a mode
     bit, the branch selects no instruction set from it, or the vtables' words for the slot differ in it")

  (defun dv-call-with-insn (insn fn)
    "FN called with isel's view of INSN's fields bound: the state readers pure, the fields' widths, deep splits"
    (let* ((isa (insn-isa insn))
           (isel::*pure-fns* (isel::guest-readers isa))
           (isel::*field-widths* (isel::guest-field-widths isa insn))
           (isel::*static-split-depth* 16))
      (funcall fn)))

  (defun dv-fold-write-p (key isa branch)
    "is a write to KEY one the fold reads: a GPR, the next pc, a register of one register (no GPR, no scratch), an
     effect (a store, a call), a body not read; with BRANCH (the instruction writes the next pc) any place, as the
     state an interworking branch selects from the target's word (A32's CPSR.T)? A flag's, a register file's
     element's (FP, vector) are not otherwise"
    (let ((npc (getf (find-control isa nil) :npc)))
      (cond ((eq key :unsupported) t)
            ((atom key) nil)
            ((member (car key) '(:reg :effect)) t)
            ((not (eq (car key) :place)) nil)
            ((equal (second key) npc) t)
            (branch t)
            ((and (consp (second key)) (eq (car (second key)) :rf) (= (length (second key)) 2)
                  (symbolp (second (second key))))
             (let ((f (core::regs-file isa (second (second key)) nil)))
               (and f (null (core::rf-count f)) (not (core::rf-scratch f)) (not (eq (core::rf-role f) :gpr)) t)))
            (t nil))))

  (defun dv-opaque-p (x pc)
    "does X read what no cell holds (a flag, an element of a register file, other state but the pc and a register of
     one register) on every path of the tests its fields decide? A path that does not is split, its value kept. Each
     shared form answered once"
    (let ((memo (make-hash-table :test 'eq)))
      (labels ((op (y)
                 (cond ((eq y :unknown) t)
                       ((atom y) nil)
                       ((nth-value 1 (gethash y memo)) (gethash y memo))
                       (t (setf (gethash y memo) (op-1 y)))))
               (op-1 (y)
                 (cond ((equal y pc) nil)
                       ((eq (car y) 'quote) nil)
                       ((eq (car y) :reg) (not (= (length y) 2)))
                       ((eq (car y) :rf) (not (and (= (length y) 2) (symbolp (second y)))))
                       ((member (car y) '(:flag :slot :unknown)) t)
                       ((some (lambda (a) (and (symbolp a) a (string= (symbol-name a) "CPU"))) (cdr y)) t)
                       ((and (eq (car y) 'if) (= (length y) 4) (isel::static-p (second y)))
                        (and (op (third y)) (op (fourth y))))
                       (t (some #'op (cdr y))))))
        (op x))))

  (defun dv-lean (p pc)
    "the write P with a value the fold cannot read made :unknown, its conditions kept (DV-CONDS): an effect other than
     a store, a value read from what no cell holds on every path (DV-OPAQUE-P), a store's value so read"
    (let* ((key (car p))
           (old (cond ((and (consp key) (eq (car key) :place)) (second key))
                      ((and (consp key) (eq (car key) :effect)) :none)
                      (t key))))
      (labels ((lean (v)
                 (cond ((and (consp v) (eq (car v) 'if) (= (length v) 4))
                        (list 'if (second v) (lean (third v)) (lean (fourth v))))
                       ((or (equal v old) (atom v)) v)
                       ((dv-mem-write-key-p key)
                        (if (and (= (length v) 4) (dv-opaque-p (fourth v) pc))
                            (list (first v) (second v) (third v) :unknown)
                            v))
                       ((and (consp key) (eq (car key) :effect)) :unknown)
                       ((dv-opaque-p v pc) :unknown)
                       (t v))))
        (if (consp (cdr p)) (cons key (lean (cdr p))) p))))

  (defun dv-writes (insn assume)
    "INSN's writes the fold reads (DV-FOLD-WRITE-P, DV-LEAN) under ASSUME where no trap condition holds, latest first,
     and its static guards (the section's header) -> (values writes guards); writes ((:unsupported . :unknown)) where
     its body is not read"
    (let* ((isel::*static-test-p* #'isel::static-p)
           (isel::*static-guards* nil)
           (isel::*guarded-effects* (append '("MEM-WRITE" "WMEM-WRITE") isel::*guarded-effects*))
           (pc (getf (find-control (insn-isa insn) nil) :pc))
           (npc (list :place (getf (find-control (insn-isa insn) nil) :npc)))
           (w (ignore-errors (list (isel::guest-writes insn assume :traps t))))
           (branch (and w (assoc npc (first w) :test #'equal) t)))
      (values (if w
                  (loop for p in (first w)
                        when (dv-fold-write-p (car p) (insn-isa insn) branch) collect (dv-lean p pc))
                  (list (cons :unsupported :unknown)))
              (reverse isel::*static-guards*))))

  (defun dv-static-test (x)
    "the first test of X its fields decide, outside the tests the fields do not decide (those stay in the leaf)"
    (let ((seen (make-hash-table :test 'eq)))
      (labels ((walk (x)
                 (cond ((atom x) nil)
                       ((eq (car x) 'quote) nil)
                       ((gethash x seen) nil)
                       (t (setf (gethash x seen) t)
                          (if (and (eq (car x) 'if) (= (length x) 4))
                              (if (and (not (member (second x) '(t nil))) (isel::static-p (second x)))
                                  (second x)
                                  (or (walk (third x)) (walk (fourth x))))
                              (some #'walk (cdr x)))))))
        (walk x))))

  (defun dv-fold (x)
    "X with its choices on constant tests made, each shared form folded once"
    (let ((memo (make-hash-table :test 'eq)))
      (labels ((f (x)
                 (cond ((atom x) x)
                       ((eq (car x) 'quote) x)
                       ((nth-value 1 (gethash x memo)) (gethash x memo))
                       (t (setf (gethash x memo)
                                (let ((y (cons (car x) (mapcar #'f (cdr x)))))
                                  (cond ((and (eq (car y) 'if) (= (length y) 4) (member (second y) '(t nil)))
                                         (if (second y) (third y) (fourth y)))
                                        ((and (eq (car y) 'not) (= (length y) 2) (member (second y) '(t nil)))
                                         (not (second y)))
                                        ((and (member (car y) '(< <= > >= = /=)) (= (length y) 3)
                                              (integerp (second y)) (integerp (third y)))
                                         (and (funcall (car y) (second y) (third y)) t))
                                        (t y))))))))
        (f x))))

  (defun dv-split (w depth)
    "the writes W as a tree of (:if TEST yes no) on the tests the fields decide, its leaves (:leaf writes)"
    (let* ((w (mapcar (lambda (p) (if (consp (cdr p)) (cons (car p) (dv-fold (cdr p))) p)) w))
           (test (and (< depth 8)
                      (some (lambda (p) (and (consp (cdr p)) (dv-static-test (cdr p)))) w))))
      (flet ((under (v) (mapcar (lambda (p) (if (consp (cdr p)) (cons (car p) (isel::static-assume (cdr p) test v)) p))
                                w)))
        (if test
            (list :if test (dv-split (under t) (1+ depth)) (dv-split (under nil) (1+ depth)))
            (list :leaf w)))))

  (defun dv-reading (insn assume)
    "(GUARDS TREE): INSN read under ASSUME (DV-WRITES), split (DV-SPLIT)"
    (multiple-value-bind (w guards) (dv-writes insn assume)
      (list guards (dv-split w 0))))

  (defun dv-readings (insn)
    "INSN's readings (the section's header): (:base (guards tree) :variants ((field k (guards tree)) ...) :check
     tests), the base one under its register fields' distinct values with its flag fields free, one for each value
     K a register field FIELD of the base reading's writes is tested for, and the values of its mode fields the
     readings take"
    (dv-call-with-insn
     insn
     (lambda ()
       (let* ((base (remove-if (lambda (a) (isel::guest-flag-field-p insn (car a))) (isel::guest-assumptions insn)))
              (reading (dv-reading insn base))
              (used (let ((out nil) (seen (make-hash-table :test 'eq)))
                      (labels ((walk (y) (cond ((atom y))
                                               ((gethash y seen))
                                               ((progn (setf (gethash y seen) t) nil))
                                               ((and (eq (car y) :reg) (symbolp (second y))) (pushnew (second y) out))
                                               (t (walk (car y)) (walk (cdr y))))))
                        (mapc #'walk (dv-leaves (second reading))))
                      out))
              (specials (and used (ignore-errors (isel::guest-register-specials insn)))))
         (list :base reading
               :variants (loop for (f . ks) in specials
                               when (and (symbolp f) (assoc f base) (member f used))
                                 append (loop for k in ks
                                              collect (list f k (dv-reading insn (cons (cons f k)
                                                                                       (remove f base :key #'car))))))
               :check (loop for a in base
                            when (isel::guest-mode-field-p insn (car a)) collect `(= ,(car a) ,(cdr a))))))))

  (defun dv-leaves (tree)
    (if (eq (first tree) :if) (append (dv-leaves (third tree)) (dv-leaves (fourth tree))) (list (second tree))))

  ;; ---- a leaf's writes as the fold's operations -----------------------------------------------------------------
  ;; The fold's cells are the GPRs (0 .. G-1), then the places an indirect branch reads that are no GPR (PowerPC's
  ;; LR and CTR: a call through CTR), then Z (always 0, the base of an address of no register), then scratch cells.
  ;; CTX is a plist: :pc and :npc (DEFCONTROL's places), :gprs G, :places ((name . cell) ...), :widths ((cell .
  ;; bits) ...) of the places, :gpr-width, :endian (the guest's byte order), :scratch (the scratch registers' names).

  (defun dv-cell (x ctx)
    "the cell X reads or writes: (:reg F) F (a field, or a number below G), (:rf NAME) of a tracked place its number;
     nil for none"
    (cond ((and (consp x) (eq (car x) :reg) (= (length x) 2))
           ;; a field whose values all name a GPR, or a GPR's number
           (let* ((f (second x)) (w (and (symbolp f) f (cdr (assoc f isel::*field-widths*)))))
             (and (or (and (integerp w) (<= (ash 1 w) (getf ctx :gprs))) (and (integerp f) (< -1 f (getf ctx :gprs))))
                  f)))
          ((and (consp x) (eq (car x) :rf) (= (length x) 2) (symbolp (second x)))
           (cdr (assoc (symbol-name (second x)) (getf ctx :places) :test #'string=)))
          (t nil)))

  (defun dv-reads (x ctx)
    "-> (values cells opaque): the cells X reads, each once, and whether it reads anything else the fold does not
     know when it translates (memory, other state, a value symexec could not give)"
    (let ((cells nil) (opaque nil) (pc (getf ctx :pc)) (seen (make-hash-table :test 'eq)))
      (labels ((walk (y)
                 (cond ((eq y :unknown) (setq opaque t))
                       ((atom y))
                       ((gethash y seen))
                       ((progn (setf (gethash y seen) t) nil))
                       ((equal y pc))
                       ((eq (car y) 'quote))
                       ((member (car y) '(:reg :rf :flag :slot :unknown))
                        (let ((c (dv-cell y ctx)))
                          (if c (pushnew c cells :test #'equal) (setq opaque t))))
                       ((dv-mem-read-p y) (setq opaque t))
                       ((and (symbolp (car y)) (string= (symbol-name (car y)) "SMEM-READ")) (setq opaque t))
                       ((some (lambda (a) (and (symbolp a) a (string= (symbol-name a) "CPU"))) (cdr y)) (setq opaque t))
                       (t (mapc #'walk (cdr y))))))
        (walk x))
      (values (nreverse cells) opaque)))

  (defun dv-conds (v old)
    "-> (values conds new): V, a write's value, as the tests the fields do not decide alone under which it is NEW
     ((test . holds) ...), and NEW; OLD the place's value before (the place itself, or :none for an effect)"
    (let ((conds nil))
      (loop (if (and (consp v) (eq (car v) 'if) (= (length v) 4) (not (isel::static-p (second v))))
                (cond ((equal (fourth v) old) (push (cons (second v) t) conds) (setq v (third v)))
                      ((equal (third v) old) (push (cons (second v) nil) conds) (setq v (fourth v)))
                      (t (return)))
                (return)))
      (values (nreverse conds) v)))

  (defun dv-strip-zext (e bits)
    "E without the zero extensions around it of BITS bits or more, (wrap W x) and (ldb (byte W 0) x)"
    (loop (cond ((and (consp e) (eq (car e) 'wrap) (= (length e) 3) (integerp (second e)) (>= (second e) bits))
                 (setq e (third e)))
                ((and (consp e) (eq (car e) 'ldb) (= (length e) 3) (consp (second e)) (eq (car (second e)) 'byte)
                      (integerp (second (second e))) (eql (third (second e)) 0) (>= (second (second e)) bits))
                 (setq e (third e)))
                (t (return e)))))

  (defun dv-access-swapped-p (op bits ctx)
    "does an access of BITS bits by OP (MEM-READ, WMEM-WRITE ...) swap its bytes to be in the guest's order? (core's
     memory holds its words in *MEM-LAYOUT*, the wide space in *WMEM-LAYOUT*)"
    (let ((layout (if (char= (char (symbol-name op) 0) #\W) core::*wmem-layout* core::*mem-layout*)))
      (and (> bits 8) (not (eq (if (eq layout :be) :big :little) (getf ctx :endian))))))

  (defun dv-unswap (e op bits ctx)
    "E, a value read or written by OP in the guest's byte order, as the access's own: its BSWAP taken off where the
     access swaps; nil where E is not so"
    (if (dv-access-swapped-p op bits ctx)
        (and (consp e) (symbolp (car e)) (string= (symbol-name (car e)) "BSWAP") (= (length e) 3) (eql (second e) bits)
             (third e))
        e))

  (defun dv-load-of (new ctx)
    "(:load BITS ADDR BASE) where NEW is the zero-extended guest-order value of BITS bits at ADDR, an address of the
     cell BASE (nil: none), the fields and the pc; else nil"
    (let ((rd (let ((out nil) (seen (make-hash-table :test 'eq)))
                (labels ((walk (y)
                           (cond ((atom y))
                                 ((gethash y seen))
                                 (t (setf (gethash y seen) t)
                                    (if (dv-mem-read-p y) (pushnew y out :test #'equal) (mapc #'walk (cdr y)))))))
                  (walk new))
                out)))
      (when (= (length rd) 1)
        (let* ((r (first rd)) (bits (second r)) (addr (third r)))
          (when (and (integerp bits) (= (length r) 3)
                     (let ((v (dv-strip-zext new bits))) (equal (dv-unswap v (car r) bits ctx) r)))
            (multiple-value-bind (cells opaque) (dv-reads addr ctx)
              (when (and (not opaque) (<= (length cells) 1))
                (list :load bits addr (first cells)))))))))

  (defun dv-identity-p (e cells ctx)
    "is E the value of its CELLS where they are one cell? Each read made x, then (wrap W y) and (ldb (byte W 0) y) of
     a W no narrower than the cell, (logior y y), (logand y y), and y or'ed, xored or added with 0 are y"
    (let ((w (reduce #'min (mapcar (lambda (c) (or (cdr (assoc c (getf ctx :widths))) (getf ctx :gpr-width))) cells)))
          (memo (make-hash-table :test 'eq)))
      (labels ((norm (y)
                 (cond ((and (consp y) (dv-cell y ctx) (member (dv-cell y ctx) cells :test #'equal)) :x)
                       ((atom y) y)
                       ((nth-value 1 (gethash y memo)) (gethash y memo))
                       (t (setf (gethash y memo) (norm-1 (cons (car y) (mapcar #'norm (cdr y))))))))
               (norm-1 (y)
                 (cond ((eq (dv-strip-zext y w) :x) :x)
                       ((and (member (car y) '(logior logand)) (= (length y) 3) (equal (second y) (third y)))
                        (second y))
                       ((and (member (car y) '(logior logxor +)) (= (length y) 3) (eql (third y) 0)) (second y))
                       ((and (member (car y) '(logior logxor +)) (= (length y) 3) (eql (second y) 0)) (third y))
                       (t y))))
        (eq (norm e) :x))))

  (defun dv-cell-kind (new ctx)
    "how the fold knows a cell's new value NEW: (:load BITS ADDR BASE), (:copy C), (:value E CELLS SAME) (SAME: E is
     a copy where its register fields are equal, DV-IDENTITY-P), (:unknown)"
    (or (dv-load-of new ctx)
        (multiple-value-bind (cells opaque) (dv-reads new ctx)
          (cond (opaque '(:unknown))
                ((and (= (length cells) 1) (dv-identity-p new cells ctx)) (list :copy (first cells)))
                (t (list :value new cells
                         (and (> (length cells) 1) (every #'symbolp cells) (dv-identity-p new cells ctx))))))))

  (defun dv-store-op (conds new ctx)
    "a store's operation: (:store CONDS BITS ADDR BASE VALUE) where NEW writes BITS bits at ADDR of one cell BASE (nil:
     none) and VALUE in the guest's order (nil: not one the fold reads), else (:store-any CONDS)"
    (if (and (consp new) (dv-mem-write-key-p (list :effect (car new))) (= (length new) 4) (integerp (second new)))
        (let* ((bits (second new)) (addr (third new))
               (v (dv-unswap (fourth new) (car new) bits ctx))
               (v (and v (dv-strip-zext v bits))))
          (multiple-value-bind (cells opaque) (dv-reads addr ctx)
            (if (or opaque (> (length cells) 1))
                (list :store-any conds)
                (list :store conds bits addr (first cells)
                      (and v (not (nth-value 1 (dv-reads v ctx))) v)))))
        (list :store-any conds)))

  (defun dv-leaf-ops (w ctx)
    "the fold's operations for a leaf's writes W (latest first), in program order: (:all) (every cell unknown: a
     call, an effect, a body not read), (:cell C CONDS . kind) (DV-CELL-KIND), (:store ...) or (:store-any CONDS)
     (DV-STORE-OP), (:branch CONDS C E) (the next pc E, an expression of the one cell C), (:side CONDS PLACE E) (a
     branch's write of other state from cells only, E: CPSR.T from the target's bit 0); a write of other state is
     not the fold's"
    (let ((ops nil) (npc (getf ctx :npc)))
      (dolist (p (reverse w) (nreverse ops))
        (let ((key (car p)) (v (cdr p)))
          (cond
            ((eq key :unsupported) (push '(:all) ops))
            ((dv-mem-write-key-p key)
             (multiple-value-bind (conds new) (dv-conds v :none)
               (cond ((eq new :none))
                     ((eq new :unknown) (push (list :store-any conds) ops))
                     (t (push (dv-store-op conds new ctx) ops)))))
            ((and (consp key) (eq (car key) :effect)) (push '(:all) ops))
            ((equal key (list :place npc))
             (multiple-value-bind (conds new) (dv-conds v npc)
               (unless (equal new npc)
                 (multiple-value-bind (cells opaque) (dv-reads new ctx)
                   (when (and (= (length cells) 1) (not opaque))
                     (push (list :branch conds (first cells) new) ops))))))
            ;; a scratch register: no value between instructions
            ((and (consp key) (eq (car key) :place) (consp (second key)) (eq (car (second key)) :rf)
                  (symbolp (second (second key)))
                  (member (symbol-name (second (second key))) (getf ctx :scratch) :test #'string=)))
            ((and (consp key) (eq (car key) :reg) (not (dv-cell key ctx))) (push '(:all) ops))
            ((dv-cell (if (eq (car key) :place) (second key) key) ctx)
             (let* ((old (if (eq (car key) :place) (second key) key)) (c (dv-cell old ctx)))
               (multiple-value-bind (conds new) (dv-conds v old)
                 (cond ((equal new old))
                       ((eq new :unknown) (push (list :cell c conds :unknown) ops))
                       (t (push (list* :cell c conds (dv-cell-kind new ctx)) ops))))))
            ;; other state an instruction that writes the next pc writes from cells
            ((eq (car key) :place)
             (multiple-value-bind (conds new) (dv-conds v (second key))
               (unless (equal new (second key))
                 (multiple-value-bind (cells opaque) (dv-reads new ctx)
                   (when (and cells (not opaque))
                     (push (list :side conds (second key) new) ops)))))))))))

  (defun dv-branch-places (insn tree isa)
    "the names of the registers of one register (no GPR) that an indirect branch of TREE reads (DV-SPLIT's)"
    (let ((npc (getf (find-control isa nil) :npc)) (out nil))
      (dolist (w (dv-leaves tree) out)
        (let ((p (assoc (list :place npc) w :test #'equal)))
          (when (and p (consp (cdr p)))
            (labels ((walk (y)
                       (cond ((atom y))
                             ((and (eq (car y) :rf) (= (length y) 2) (symbolp (second y)))
                              (let ((f (core::regs-file isa (second y) nil)))
                                (when (and f (null (core::rf-count f)) (not (eq (core::rf-role f) :gpr))
                                           (not (core::rf-scratch f)))
                                  (pushnew (symbol-name (second y)) out :test #'string=))))
                             (t (mapc #'walk (cdr y))))))
              (walk (nth-value 1 (dv-call-with-insn insn (lambda () (dv-conds (cdr p) npc)))))))))))

  (defun dv-file-width (isa name)
    "the bits of ISA's register file NAME (a string)"
    (let ((f (find name (core::find-regs isa) :key (lambda (f) (symbol-name (core::rf-name f))) :test #'string=)))
      (let ((core::*isa-context* isa)) (core::static-value (core::rf-width f) nil))))

  (defun dv-expr (x ctx kv &optional cell var)
    "X as code: a cell's read its value in KV (CELL's the variable VAR), the pc place the variable PC"
    (cond ((atom x) x)
          ((equal x (getf ctx :pc)) 'pc)
          ((eq (car x) 'quote) x)
          ((dv-cell x ctx)
           (let ((c (dv-cell x ctx))) (if (and var (equal c cell)) var `(aref ,kv ,c))))
          (t (cons (car x) (mapcar (lambda (y) (dv-expr y ctx kv cell var)) (cdr x))))))

  (defun dv-subst-cell (x ctx cell value)
    "X with each read of CELL the code VALUE"
    (cond ((atom x) x)
          ((eq (car x) 'quote) x)
          ((and (dv-cell x ctx) (equal (dv-cell x ctx) cell)) value)
          (t (cons (car x) (mapcar (lambda (y) (dv-subst-cell y ctx cell value)) (cdr x))))))

  (defun dv-plan (insn readings ctx)
    "INSN's READINGS (DV-READINGS) with each leaf's writes the fold's operations (DV-LEAF-OPS)"
    (dv-call-with-insn
     insn
     (lambda ()
       (labels ((walk (tr) (if (eq (first tr) :if)
                               (list :if (second tr) (walk (third tr)) (walk (fourth tr)))
                               (list :leaf (dv-leaf-ops (second tr) ctx))))
                (ops (rd) (list (first rd) (walk (second rd)))))
         (list :base (ops (getf readings :base))
               :variants (loop for (f k rd) in (getf readings :variants) collect (list f k (ops rd)))
               :check (getf readings :check))))))

  (defun dv-tri-tree (c)
    "the code of the test C's value per word, 1 true, 0 false, 2 not known when translated (isel's STATIC-SPLIT). A
     test that reads the guest's state, which isel's guest readers make pure (a form of CPU: A64's exclusive
     monitor), or a register is not known: the fold's step has neither"
    (labels ((state-p (x)
               (cond ((symbolp x) (and x (string= (symbol-name x) "CPU")))
                     ((atom x) nil)
                     ((eq (car x) 'quote) nil)
                     ((member (car x) '(:reg :rf :flag :slot :unknown)) t)
                     (t (or (state-p (car x)) (state-p (cdr x))))))
             (known-p (x) (and (isel::static-p x) (not (state-p x))))
             (walk (x)
               (cond ((and (consp x) (eq (car x) 'if) (= (length x) 4))
                      (let ((a (walk (third x))) (b (walk (fourth x))))
                        (cond ((equal a b) a)
                              ((known-p (second x)) `(if ,(second x) ,a ,b))
                              (t 2))))
                     ((eq x t) 1)
                     ((null x) 0)
                     ((known-p x) `(if ,x 1 0))
                     (t 2))))
      (walk (isel::static-split c)))))

;;; ---- the fold ----------------------------------------------------------------------------------------------------
;;; Its facts, for each cell: known (KN, its value in KV); a vptr (VP: its fact in VF, 1 proven 2 seen 0 not known,
;;; its value in VV); a slot (SL: the slot's offset in SO, its vptr's fact and value in SF and SV); an entry (EN:
;;; where function pointers are descriptors, a slot's code read from its descriptor at the :entry offset, the
;;; slot's facts kept); a constructor's vptr stored through it (CS, the vptr in CV). A leaf's operations read the
;;; cells as they were before the instruction: the branch's decision first, each cell's new facts into its scratch
;;; cell, the stores, then each write in order (where its condition is not known, the cell unknown).

(defmacro define-rec-devirt (prefix &key isa decode rtti abi gprs)
  (let* ((isa-sym isa)
         (ctrl (find-control isa-sym nil))
         (pc (getf ctrl :pc))
         (om (or (abi-object-model abi) (error "define-rec-devirt: the ABI ~(~A~) has no C++ object model" abi)))
         (fp (getf om :function-pointer))
         (desc (eq (getf fp :kind) :descriptor))
         (mb (getf fp :mode-bit))
         (vptr-off (getf om :vptr)) (pbytes (getf om :pointer-bytes)) (pbits (* 8 pbytes))
         (vt (getf om :vtable)) (slot0 (getf vt :slot0)) (sb (getf vt :slot-bytes))
         (gpr-file (find :gpr (core::find-regs isa-sym nil) :key #'core::rf-role))
         (gprs (or gprs (and gpr-file (core::rf-count gpr-file))
                   (error "define-rec-devirt: ~S declares no :gpr register file (DEFREGS) and no :gprs was given" isa)))
         (n (lambda (s) (dv-name prefix s)))
         (rt (lambda (s) (intern (format nil "~A-~A" (symbol-name rtti) s) (symbol-package rtti)))))
    (unless (member (getf fp :kind) '(:address :descriptor))
      (error "define-rec-devirt: the ABI ~(~A~)'s function pointers are ~S; the fold reads (:kind :address) and ~
              (:kind :descriptor)" abi fp))
    (let* ((insns (isa-insn-list isa-sym))
           (readings (mapcar (lambda (i) (cons i (dv-readings i))) insns))
           (places (sort (remove-duplicates
                          (loop for (i . r) in readings append (dv-branch-places i (second (getf r :base)) isa-sym))
                          :test #'string=)
                         #'string<))
           (z (+ gprs (length places)))
           (ctx (list :pc pc :npc (getf ctrl :npc) :gprs gprs
                      :places (loop for p in places for k from gprs collect (cons p k))
                      :widths (loop for p in places for k from gprs collect (cons k (dv-file-width isa-sym p)))
                      :gpr-width (dv-file-width isa-sym (symbol-name (core::rf-name gpr-file)))
                      :endian (core::isa-endian (core::find-isa isa-sym))
                      :scratch (mapcar #'symbol-name (isel::guest-scratch-registers isa-sym))))
           (plans (loop for (i . r) in readings collect (cons i (dv-plan i r ctx))))
           (most (loop for (nil . p) in plans
                       maximize (loop for rd in (cons (getf p :base) (mapcar #'third (getf p :variants)))
                                      maximize (loop for ops in (dv-leaves (second rd))
                                                     maximize (count :cell ops :key #'first)))))
           (nscratch (min most (- 64 (+ z 1))))
           (ncells (+ z 1 nscratch))
           (kn (funcall n "KN")) (kv (funcall n "KV")) (vp (funcall n "VP")) (vf (funcall n "VF")) (vv (funcall n "VV"))
           (sl (funcall n "SL")) (so (funcall n "SO")) (sf (funcall n "SF")) (sv (funcall n "SV")) (en (funcall n "EN"))
           (cs (funcall n "CS")) (cv (funcall n "CV")) (counts (funcall n "COUNTS"))
           (refused (funcall n "REFUSED")) (given (funcall n "GIVEN")) (active (funcall n "ACTIVE"))
           (cval (funcall n "CVAL")) (mode (funcall n "MODE")) (raw (funcall n "RAW"))
           (clear (funcall n "CLEAR")) (keep (funcall n "KEEP")) (known (funcall n "KNOWN")) (load (funcall n "LOAD"))
           (store (funcall n "STORE")) (all (funcall n "ALL")) (decide (funcall n "DECIDE"))
           (refuse (funcall n "REFUSE")) (count (funcall n "COUNT")) (commit (funcall n "COMMIT"))
           (tand (funcall n "TAND"))
           (in-ro (lambda (a) `(= (,(funcall rt "IN") ,a ,(funcall rt "RO-LO") ,(funcall rt "RO-HI") ,pbytes) 1)))
           (helpers nil))
      (when (> (+ z 1) 64)
        (error "define-rec-devirt: ~S has ~D GPRs and ~D places a branch reads (~{~(~A~)~^ ~}): ~D cells with Z, the ~
                fold's masks hold 64" isa gprs (length places) places (+ z 1)))
      (labels ((op-conds (o) (if (eq (first o) :cell) (third o) (second o)))
               (tri-of (c)
                 ;; the helper deciding the test C per word, made once for each test
                 (let ((h (assoc c helpers :test #'equal)))
                   (unless h
                     (let* ((name (funcall n (format nil "C~D" (length helpers))))
                            (args (remove-duplicates
                                   (remove-if-not (lambda (s) (and (symbolp s) s (assoc s isel::*field-widths*)
                                                                   (not (eq s 'pc))))
                                                  (let ((out nil))
                                                    (labels ((walk (y) (cond ((and (symbolp y) y) (push y out))
                                                                             ((and (consp y) (not (eq (car y) 'quote)))
                                                                              (mapc #'walk y)))))
                                                      (walk c))
                                                    out)))))
                       (setq h (list c name args (dv-tri-tree c)))
                       (push h helpers)))
                   `(,(second h) ,@(third h))))
               (tri-code (conds)
                 (if (null conds)
                     1
                     (reduce (lambda (a b) `(,tand ,a ,b))
                             (mapcar (lambda (c) (if (cdr c)
                                                     (tri-of (car c))
                                                     `(let ((dv-x ,(tri-of (car c)))) (if (= dv-x 2) 2 (- 1 dv-x)))))
                                     conds))))
               (val (e) `(wrap 64 ,(dv-expr e ctx kv)))
               (mode-check (ops c)
                 ;; the branch through cell C selects the target's instruction set from the word's mode bit: one of
                 ;; its writes of other state (:side) from C alone changes where the bit does
                 (let ((sides (loop for o in ops
                                    when (and (eq (first o) :side) (equal (dv-reads (fourth o) ctx) (list c)))
                                      collect (fourth o))))
                   `((when (> dv-k 0)
                       (let ((dv-flip (logxor ,cval ,(ash 1 mb))))
                         (declare (type u64 dv-flip) (ignorable dv-flip))
                         (if (or ,@(mapcar (lambda (e) `(/= (wrap 64 ,(dv-expr e ctx kv c cval))
                                                            (wrap 64 ,(dv-expr e ctx kv c 'dv-flip))))
                                           sides))
                             (setq ,mode (ldb (byte 1 ,mb) ,cval))
                             (setq dv-k (,refuse 3 ,cval ,(funcall rt "TARGET")))))))))
               (leaf-code (ops)
                 (let* ((conds (remove-duplicates (loop for o in ops unless (eq (first o) :all) collect (op-conds o))
                                                  :test #'equal))
                        (tris (loop for c in (remove nil conds) for k from 0
                                    collect (cons c (intern (format nil "DV-T~D" k) :rec))))
                        (tri (lambda (o) (if (null (op-conds o)) 1 (cdr (assoc (op-conds o) tris :test #'equal)))))
                        (cells (remove-if-not (lambda (o) (eq (first o) :cell)) ops))
                        (fits (<= (length cells) nscratch))
                        (scratch (loop for o in cells for k from (+ z 1) collect (cons o k))))
                   `(let (,@(loop for (c . v) in tris collect `(,v ,(tri-code c))))
                      (declare (ignorable ,@(mapcar #'cdr tris)))
                      ;; the branch, through the cells as they were
                      ,@(loop for o in ops
                              when (eq (first o) :branch)
                                collect (destructuring-bind (c e) (cddr o)
                                          `(unless (= ,(funcall tri o) 0)
                                             (let ((dv-k (,decide ,c)))
                                               (unless (= dv-k 255)
                                                 (when (> dv-k 0)
                                                   (let ((dv-to (wrap 64 ,(dv-expr e ctx kv c cval))))
                                                     (unless (= dv-to ,(funcall rt "TARGET"))
                                                       (setq dv-k (,refuse 1 dv-to ,(funcall rt "TARGET"))))))
                                                 ,@(when mb (mode-check ops c))
                                                 (,count dv-k)
                                                 (setq result dv-k))))))
                      ;; each cell's new facts, into its scratch cell
                      ,@(when fits
                          (loop for (o . s) in scratch
                                collect (destructuring-bind (c conds kind &rest args) (rest o)
                                          (declare (ignore c conds))
                                          (ecase kind
                                            (:unknown `(,clear ,s))
                                            (:copy `(,keep ,s ,(first args)))
                                            (:value
                                             (destructuring-bind (e vcells same) args
                                               (let ((plain `(if (and ,@(mapcar (lambda (c) `(logbitp ,c ,kn)) vcells))
                                                                 (,known ,s ,(val e))
                                                                 (,clear ,s))))
                                                 (if same
                                                     `(if (and ,@(mapcar (lambda (c) `(= ,c ,(first vcells)))
                                                                         (rest vcells)))
                                                          (,keep ,s ,(first vcells))
                                                          ,plain)
                                                     plain))))
                                            (:load
                                             (destructuring-bind (bits addr base) args
                                               (let ((b (or base z)))
                                                 `(,load ,s ,b ,bits
                                                         (wrap 64 ,(dv-expr addr ctx kv))
                                                         (wrap 64 ,(dv-expr (if base (dv-subst-cell addr ctx base 0)
                                                                                    addr)
                                                                            ctx kv))))))))))
                      ;; the stores
                      ,@(loop for o in ops
                              when (eq (first o) :store-any)
                                collect `(unless (= ,(funcall tri o) 0) (setq ,cs 0))
                              when (eq (first o) :store)
                                collect (destructuring-bind (bits addr base v) (cddr o)
                                          (let ((vcells (and v (dv-reads v ctx))))
                                            `(,store ,(or base z) ,bits
                                                     (wrap 64 ,(dv-expr (if base (dv-subst-cell addr ctx base 0) addr)
                                                                        ctx kv))
                                                     ,(if v
                                                          `(if (and ,@(mapcar (lambda (c) `(logbitp ,c ,kn)) vcells))
                                                               1 0)
                                                          0)
                                                     ,(if v (val v) 0)
                                                     ,(funcall tri o)))))
                      ;; the writes, in order
                      ,@(if (find :all ops :key #'first)
                            `((,all))
                            (loop for o in cells
                                  collect (if fits
                                              (let ((s (cdr (assoc o scratch))))
                                                (if (eql (funcall tri o) 1)
                                                    `(,keep ,(second o) ,s)
                                                    `(,commit ,(second o) ,s ,(funcall tri o))))
                                              `(,clear ,(second o))))))))
               (tree-code (tr)
                 (if (eq (first tr) :if)
                     `(if ,(second tr) ,(tree-code (third tr)) ,(tree-code (fourth tr)))
                     (leaf-code (second tr))))
               (reading-code (rd)
                 (if (first rd)
                     `(if (and ,@(first rd)) ,(tree-code (second rd)) (,all))
                     (tree-code (second rd))))
               (written-code (rd)
                 ;; a reading's written cells made unknown (two register fields at values the description tests)
                 (let ((ops (loop for l in (labels ((walk (tr) (if (eq (first tr) :if)
                                                                   (append (walk (third tr)) (walk (fourth tr)))
                                                                   (list (second tr)))))
                                             (walk (second rd)))
                                  append l)))
                   (if (find :all ops :key #'first)
                       `((,all))
                       `(,@(mapcar (lambda (c) `(,clear ,c))
                                   (remove-duplicates (loop for o in ops when (eq (first o) :cell) collect (second o))
                                                      :test #'equal))
                         ,@(when (find-if (lambda (o) (member (first o) '(:store :store-any))) ops) `((setq ,cs 0)))))))
               (insn-code (i p)
                 (let* ((variants (getf p :variants))
                        (body (if variants
                                  `(let ((dv-nsp (+ ,@(loop for (f k) in variants collect `(if (= ,f ,k) 1 0)))))
                                     (declare (type u32 dv-nsp))
                                     (cond ((= dv-nsp 0) ,(reading-code (getf p :base)))
                                           ((= dv-nsp 1) (cond ,@(loop for (f k rd) in variants
                                                                    collect `((= ,f ,k) ,(reading-code rd)))))
                                           (t ,@(written-code (getf p :base)))))
                                  (reading-code (getf p :base))))
                        (body (if (getf p :check)
                                  `(if (and ,@(getf p :check)) ,body (progn ,@(written-code (getf p :base))))
                                  body)))
                   `(,(insn-index i)
                     (let ,(mapcar (lambda (f) `(,(first f) (ldb (byte ,(third f) ,(second f)) insn))) (insn-fields i))
                       (declare (ignorable ,@(mapcar #'first (insn-fields i))))
                       ,body)))))
        (let ((cases (loop for (i . p) in plans
                           collect (dv-call-with-insn i (lambda () (insn-code i p))))))
          `(progn
             (declaim (type u64 ,kn ,vp ,sl ,en ,cs ,given ,active ,cval) (type u8 ,refused ,mode)
                      (type (simple-array u64 (,ncells)) ,kv ,vv ,so ,sv ,cv)
                      (type (simple-array u8 (,ncells)) ,vf ,sf) (type (simple-array u64 (6)) ,counts))
             (defparameter ,kn ,(ash 1 z) "a bit for each cell whose value is known (Z's always)")
             (defparameter ,kv (make-array ,ncells :element-type '(unsigned-byte 64) :initial-element 0))
             (defparameter ,vp 0 "a bit for each cell that holds a vptr")
             (defparameter ,vf (make-array ,ncells :element-type '(unsigned-byte 8) :initial-element 0)
               "its fact (0 1 2)")
             (defparameter ,vv (make-array ,ncells :element-type '(unsigned-byte 64) :initial-element 0) "its value")
             (defparameter ,sl 0 "a bit for each cell that holds a slot loaded from a vptr")
             (defparameter ,so (make-array ,ncells :element-type '(unsigned-byte 64) :initial-element 0) "its offset")
             (defparameter ,sf (make-array ,ncells :element-type '(unsigned-byte 8) :initial-element 0)
               "its vptr's fact")
             (defparameter ,sv (make-array ,ncells :element-type '(unsigned-byte 64) :initial-element 0)
               "its vptr's value")
             (defparameter ,en 0 "a bit for each cell that holds a slot's code read from its descriptor")
             (defparameter ,cs 0 "a bit for each cell an object's vptr was stored through")
             (defparameter ,cv (make-array ,ncells :element-type '(unsigned-byte 64) :initial-element 0) "that vptr")
             (defparameter ,counts (make-array 6 :element-type '(unsigned-byte 64) :initial-element 0)
               "indirect branches through a slot; of them none, direct, guarded on the vptr, guarded on the slot; and of
                the none the fold refused")
             (defparameter ,refused 0 "why the last step refused a decision (*DV-REFUSALS*), 0 none")
             (defparameter ,given 0 "the refused value") (defparameter ,active 0 "the value it should have been")
             (defparameter ,cval 0 "the word the branch's cell holds where the decision's target is taken")
             (defparameter ,mode 0
               "where the ABI's function pointer carries a mode bit: that bit of CVAL at a decision, the target's
                instruction set (the branch selects it from the word: checked); else 0")

             (defun ,clear (c)
               (declare (type u32 c))
               (let ((b (ash 1 c)))
                 (declare (type u64 b))
                 (setq ,kn (logandc2 ,kn b) ,vp (logandc2 ,vp b) ,sl (logandc2 ,sl b) ,en (logandc2 ,en b)
                       ,cs (logandc2 ,cs b)))
               nil)
             (defun ,keep (c s)
               "cell C with cell S's facts"
               (declare (type u32 c s))
               (,clear c)
               (let ((b (ash 1 c)))
                 (declare (type u64 b))
                 (when (logbitp s ,kn) (setq ,kn (logior ,kn b)))
                 (when (logbitp s ,vp) (setq ,vp (logior ,vp b)))
                 (when (logbitp s ,sl) (setq ,sl (logior ,sl b)))
                 (when (logbitp s ,en) (setq ,en (logior ,en b)))
                 (when (logbitp s ,cs) (setq ,cs (logior ,cs b))))
               (setf (aref ,kv c) (aref ,kv s) (aref ,vf c) (aref ,vf s) (aref ,vv c) (aref ,vv s)
                     (aref ,so c) (aref ,so s) (aref ,sf c) (aref ,sf s) (aref ,sv c) (aref ,sv s)
                     (aref ,cv c) (aref ,cv s))
               nil)
             (defun ,known (c v)
               (declare (type u32 c) (type u64 v))
               (,clear c)
               (setf (aref ,kv c) v)
               (setq ,kn (logior ,kn (ash 1 c)))
               nil)
             (defun ,commit (c s tri)
               "cell C with scratch cell S's facts where its write's condition TRI is 1, unknown where it is 2"
               (declare (type u32 c s) (type u8 tri))
               (cond ((= tri 1) (,keep c s)) ((= tri 2) (,clear c)))
               nil)
             (defun ,tand (a b)
               (declare (type u8 a b))
               (cond ((or (= a 0) (= b 0)) 0) ((and (= a 1) (= b 1)) 1) (t 2)))
             (defun ,all ()
               (setq ,kn ,(ash 1 z) ,vp 0 ,sl 0 ,en 0 ,cs 0)
               (setf (aref ,kv ,z) 0)
               nil)
             (defun ,load (s b bits a off)
               "cell S's facts after a load of BITS bits at A, OFF bytes from cell B's value"
               (declare (type u32 s b bits) (type u64 a off))
               (,clear s)
               (let ((bk (logbitp b ,kn)) (bv (aref ,kv b)) (bvp (logbitp b ,vp)) (bvf (aref ,vf b)) (bvv (aref ,vv b))
                     (bsl (logbitp b ,sl)) (ben (logbitp b ,en)) (bcs (logbitp b ,cs)) (bcv (aref ,cv b)) (m (ash 1 s)))
                 (declare (type u64 bv bvv bcv m) (type u8 bvf) (ignorable bsl ben))
                 ;; a word of read-only data at a known address: a constant
                 (when (and bk (= bits ,pbits) ,(funcall in-ro 'a))
                   (setf (aref ,kv s) (,(funcall rt "WORD") a))
                   (setq ,kn (logior ,kn m)))
                 (cond
                   ,@(when desc
                       ;; the code word of the descriptor a slot gives: the slot's entry
                       `(((and bsl (not ben) (= bits ,(* 8 (getf fp :word-bytes))) (= off ,(getf fp :entry)))
                          (setf (aref ,so s) (aref ,so b) (aref ,sf s) (aref ,sf b) (aref ,sv s) (aref ,sv b))
                          (setq ,sl (logior ,sl m) ,en (logior ,en m)))))
                   ((/= bits ,pbits) nil)
                   ;; the vptr: from the object's constructor store, or its word read now
                   ((and (= off ,vptr-off) (or bcs bk))
                    (let ((v (if bcs bcv (,(funcall rt "WORD") a))))
                      (unless (= (,(funcall rt "VTABLE-OF") v) #xFFFFFFFF)
                        (setf (aref ,vf s) (cond (bcs 1)
                                                 (,(funcall in-ro 'a) 1)
                                                 (t 2))
                              (aref ,vv s) v)
                        (setq ,vp (logior ,vp m)))))
                   ;; a slot: from a vptr, or from a known vtable's address
                   ((or bvp (and bk (/= (,(funcall rt "VTABLE-OF") bv) #xFFFFFFFF)))
                    (setf (aref ,so s) off (aref ,sf s) (if bvp bvf 1) (aref ,sv s) (if bvp bvv bv))
                    (setq ,sl (logior ,sl m)))
                   ;; a vptr through an object whose vptr is not known: the slot's vptr unknown
                   ((= off ,vptr-off)
                    (setf (aref ,vf s) 0 (aref ,vv s) 0)
                    (setq ,vp (logior ,vp m)))))
               nil)
             (defun ,store (b bits off vk v tri)
               "a store of V (VK 1: known) of BITS bits at OFF bytes from cell B's value where TRI is 1 (2: may be): a
                constructor's where it stores a vtable's address at the :vptr offset; through another cell it may be
                to the object, and over the vptr's bytes it is"
               (declare (type u32 b bits) (type u64 off v) (type u8 vk tri))
               (unless (= tri 0)
                 (let ((own (and (logbitp b ,cs)
                                 (>= (wrap 64 (- off ,vptr-off)) ,pbytes)
                                 (>= (wrap 64 (- ,vptr-off off)) (floor bits 8)))))
                   (setq ,cs (if own (logand ,cs (ash 1 b)) 0))
                   (when (and (= tri 1) (= bits ,pbits) (= off ,vptr-off) (= vk 1)
                              (/= (,(funcall rt "VTABLE-OF") v) #xFFFFFFFF))
                     (setf (aref ,cv b) v)
                     (setq ,cs (logior ,cs (ash 1 b))))))
               nil)
             (defun ,refuse (why g a)
               "a decision refused: WHY (*DV-REFUSALS*), the value G given and A the one it should have been -> 0"
               (declare (type u8 why) (type u64 g a))
               (setq ,refused why ,given g ,active a)
               0)
             ,@(when mb
                 `((defun ,raw (c)
                     "the word slot cell C holds where the decision's target is taken: the slot's word in the vtable
                      the decision names, else in every vtable that has the slot (a refusal where they differ)"
                     (declare (type u32 c))
                     (let ((i (floor (- (aref ,so c) ,slot0) ,sb)))
                       (declare (type u32 i))
                       (cond ((> (aref ,sf c) 0) (,(funcall rt "SLOT-RAW") (aref ,sv c) i))
                             ((/= ,(funcall rt "GUARD") 0) (,(funcall rt "SLOT-RAW") ,(funcall rt "GUARD") i))
                             (t (let ((w 0) (seen 0))
                                  (declare (type u64 w) (type u8 seen))
                                  (dotimes (u ,(funcall rt "NVT"))
                                    (when (> (aref ,(funcall rt "VT-NSLOTS") u) i)
                                      (let ((r (,(funcall rt "SLOT-RAW") (aref ,(funcall rt "VT-AP") u) i)))
                                        (cond ((= seen 0) (setq w r seen 1))
                                              ((and (/= r w) (= ,refused 0)) (,refuse 3 w r))))))
                                  w)))))))
             (defun ,decide (c)
               "the decision at an indirect branch through cell C -> RT-DEVIRT's (and the word C holds where its target
                is taken in CVAL), a refusal's 0, or 255 where C holds no slot"
               (declare (type u32 c))
               (setq ,refused 0 ,given 0 ,active 0 ,cval 0 ,mode 0)
               (cond ((logbitp c ,(if desc en sl))
                      (let ((k (,(funcall rt "DEVIRT") (aref ,sf c) (aref ,sv c) (aref ,so c))))
                        ,(if mb
                             ;; the slot's word, its mode bit with the code
                             `(when (> k 0)
                                (setq ,cval (,raw c))
                                (when (> ,refused 0) (setq k 0)))
                             `(setq ,cval ,(funcall rt "TARGET")))
                        k))
                     ,@(when desc
                         ;; a branch through the slot's word: a descriptor's address, no code
                         `(((logbitp c ,sl)
                            (let ((k (,(funcall rt "DEVIRT") (aref ,sf c) (aref ,sv c) (aref ,so c))))
                              (,refuse 2
                                       (if (and (> (aref ,sf c) 0) (>= (aref ,so c) ,slot0))
                                           (,(funcall rt "SLOT-RAW") (aref ,sv c) (floor (- (aref ,so c) ,slot0) ,sb))
                                           0)
                                       (if (= k 0) 0 ,(funcall rt "TARGET")))))))
                     (t 255)))
             (defun ,count (k)
               (declare (type u8 k))
               (setf (aref ,counts 0) (+ (aref ,counts 0) 1)
                     (aref ,counts (+ k 1)) (+ (aref ,counts (+ k 1)) 1))
               (when (> ,refused 0) (setf (aref ,counts 5) (+ (aref ,counts 5) 1)))
               nil)
             ,@(loop for (c name args tree) in (reverse helpers)
                     collect `(defun ,name ,args
                                ,(format nil "1 where ~S holds, 0 where not, 2 where its word does not tell" c)
                                (declare (type u32 ,@args) (ignorable ,@args))
                                ,tree))
             (defun ,(funcall n "BEGIN") () (,all))
             (defun ,(funcall n "STEP") (insn pc)
               "the fold after INSN at PC (header) -> the decision at an indirect branch through a slot, 0 none"
               (declare (type u32 insn) (type u64 pc) (ignorable pc))
               (let ((result 0))
                 (declare (type u8 result))
                 (setq ,refused 0)
                 (case (,decode insn)
                   ,@(sort cases #'< :key #'car)
                   (t (,all)))
                 result))))))))
