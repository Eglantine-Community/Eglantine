;;;; liveness.lisp - universal block-level flag and register liveness analysis for any guest ISA.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Derived strictly from an ISA's DEFREGS and DEFINSN declarations (no per-ISA
;;;; tables or hardcoded flag names). Given a guest basic block:
;;;;
;;;;   - ISA-FLAG-BITS extracts the individual flag bits/fields of every :role :flags
;;;;     register (and any single register with declared :fields, such as PPC CR/XER),
;;;;     canonicalizing overlapping aliases by bit position;
;;;;   - INSN-LIVENESS-INFO runs SYMEXEC (GUEST-WRITES, before MERGE-FIELD-WRITES) on
;;;;     any DEFINSN instruction to obtain exact per-flag-bit and per-register READS,
;;;;     WRITES and unconditional CLOBBERS (kills); whole-register flag reads expand to
;;;;     all bits of that register, whole-register flag writes dissect DPB chains so
;;;;     untouched bits are neither falsely read nor falsely killed, and conditional
;;;;     writes that may preserve the old value are conservatively excluded from kills;
;;;;   - BLOCK-LIVENESS runs standard backward dataflow liveness
;;;;       live-in(i) = reads(i) U (live-out(i) \ clobbers(i))
;;;;     across any sequence of DEFINSN instructions, (insn . assume) pairs, or
;;;;     explicit (:reads ... :writes ... :clobbers ...) descriptors (supporting both
;;;;     DEFINSN ISAs like 6502/A64/A32/m68k/x86/PPC and non-DEFINSN ISAs like Z80);
;;;;   - PRUNE-DEAD-WRITES drops dead flag/register writes before covering or code
;;;;     emission so dead flag materialisation emits zero host instructions.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(isa-flag-registers isa-flag-bits isa-flag-bit-map
            insn-liveness-info block-liveness block-dead-flag-writes
            prune-dead-writes block-liveness-summary)))

(eval-when (:compile-toplevel :load-toplevel :execute)

  ;; ---- ISA flag-bit introspection from DEFREGS -------------------------------------

  (defun liveness-sym (s)
    "canonical symbol in :isel for register/field name S"
    (if (and (symbolp s) (eq (symbol-package s) (find-package :isel)))
        s
        (intern (symbol-name s) :isel)))

  (defun isa-flag-registers (isa &key include-fielded)
    "DEFREGS single-register files of ISA that hold flags: all non-scratch :role :flags
     files, plus (when INCLUDE-FIELDED is true) any non-scratch single register with
     declared :fields (e.g. PowerPC CR and XER)"
    (loop for f in (core::find-regs isa nil)
          when (and (null (core::rf-count f))
                    (not (core::rf-scratch f))
                    (or (eq (core::rf-role f) :flags)
                        (and include-fielded (core::rf-fields f))))
            collect f))

  (defun expand-reg-field-atoms (reg-sym spec)
    "expand a parsed DEFREGS field SPEC (name lsb width count stride) of REG-SYM into
     ((atom lsb width) ...) in bit order; arrayed fields become (:flag reg name idx)"
    (destructuring-bind (name lsb width count stride) spec
      (let ((fsym (liveness-sym name)))
        (if count
            (loop for i below count
                  collect (list (list :flag reg-sym fsym i) (+ lsb (* i stride)) width))
            (list (list (list :flag reg-sym fsym) lsb width))))))

  (defun isa-flag-bit-map (isa &key (include-fielded t))
    "alist (reg-sym . ((atom lsb width) ...)) for each flag/fielded register of ISA:
     canonical bit atoms deduplicated by (lsb width) so model-specific aliases on the
     same bit (e.g. 65C816 XW/MW vs 6502 B/U) share one canonical atom; for registers
     with both multi-bit and 1-bit arrayed fields (e.g. PPC CR's crf vs crb), prefers
     1-bit atoms so every bit is tracked independently"
    (loop for f in (isa-flag-registers isa :include-fielded include-fielded)
          for rsym = (liveness-sym (core::rf-name f))
          for fields = (core::rf-fields f)
          collect
          (cons rsym
                (if (null fields)
                    ;; flag register with no declared sub-fields (e.g. s390 CC): track whole slot
                    (let* ((core::*isa-context* isa)
                           (w (or (core::static-value (core::rf-width f) nil) 1)))
                      (list (list (list :slot rsym) 0 w)))
                    (let* ((all (loop for sp in fields append (expand-reg-field-atoms rsym sp)))
                           ;; prefer 1-bit fields when covering individual bits; keep wider fields
                           ;; only for bit positions not already covered by a 1-bit field
                           (ones (remove-if-not (lambda (e) (= (third e) 1)) all))
                           (wide (remove-if (lambda (e) (= (third e) 1)) all))
                           (covered (make-hash-table :test 'eql))
                           (out nil))
                      (dolist (e ones)
                        (unless (gethash (second e) covered)
                          (setf (gethash (second e) covered) (first e))
                          (push e out)))
                      (dolist (e wide)
                        (let ((lsb (second e)) (w (third e)) (any-new nil))
                          (dotimes (k w)
                            (unless (gethash (+ lsb k) covered) (setq any-new t)))
                          (when any-new
                            (dotimes (k w)
                              (unless (gethash (+ lsb k) covered)
                                (setf (gethash (+ lsb k) covered) (first e))))
                            (push e out))))
                      (nreverse out))))))

  (defun isa-flag-bits (isa &key reg (include-fielded t))
    "list of canonical flag bit/field atoms (:flag R f [i]) (or (:slot R) when no
     sub-fields are declared) for ISA, optionally filtered to register REG"
    (let ((bmap (isa-flag-bit-map isa :include-fielded include-fielded)))
      (if reg
          (let ((rsym (liveness-sym reg)))
            (mapcar #'first (cdr (assoc rsym bmap))))
          (loop for entry in bmap
                append (mapcar #'first (cdr entry))))))

  (defun atoms-for-bit-range (reg-sym lsb width bmap)
    "all canonical flag atoms of REG-SYM in BMAP overlapping bits [LSB, LSB+WIDTH)"
    (let ((entries (cdr (assoc reg-sym bmap)))
          (hi (+ lsb width))
          (out nil))
      (dolist (e entries (nreverse out))
        (let* ((elsb (second e)) (ehi (+ elsb (third e))))
          (when (and (< elsb hi) (< lsb ehi))
            (pushnew (first e) out :test #'equal))))))

  (defun canonicalize-flag-place (isa place bmap)
    "expand a (:flag R f [i]) place of ISA into its canonical flag atom(s) in BMAP"
    (let ((rsym (liveness-sym (second place))))
      (multiple-value-bind (width pos) (field-position isa place)
        (cond ((and (integerp width) (integerp pos))
               (or (atoms-for-bit-range rsym pos width bmap)
                   (list (if (fourth place)
                             (list :flag rsym (liveness-sym (third place)) (fourth place))
                             (list :flag rsym (liveness-sym (third place)))))))
              ;; dynamic index into an arrayed field (e.g. PPC crb bi): conservatively all bits of R
              (t (mapcar #'first (cdr (assoc rsym bmap))))))))

  (defun canonicalize-place (isa place bmap)
    "canonicalize a write or read PLACE into a list of liveness atoms:
       (:reg n)          -> ((:reg n))
       (:rf F n)         -> ((:rf F n))
       (:rf F)           -> all flag bits of F if F is in BMAP, else ((:slot F))
       (:slot s [w])     -> all flag bits of s if s is in BMAP, else ((:slot s))
       (:flag F f [i])   -> canonical bit atom(s) in BMAP
       (:gpr f)          -> ((:reg f))
       (accessor cpu)    -> state slot/flag atoms when matching a non-scratch DEFREGS file"
    (cond ((atom place) nil)
          ((eq (car place) :place) (canonicalize-place isa (second place) bmap))
          ((member (car place) '(:reg :gpr)) (list (list :reg (second place))))
          ((eq (car place) :flag) (canonicalize-flag-place isa place bmap))
          ((and (eq (car place) :rf) (cddr place))
           (list (list :rf (liveness-sym (second place)) (third place))))
          ((eq (car place) :rf)
           (let ((rsym (liveness-sym (second place))))
             (or (mapcar #'first (cdr (assoc rsym bmap)))
                 (list (list :slot rsym)))))
          ((eq (car place) :slot)
           (let ((rsym (liveness-sym (second place))))
             (or (mapcar #'first (cdr (assoc rsym bmap)))
                 (list (list :slot rsym)))))
          ((and (symbolp (car place)) (= (length place) 2)
                (symbolp (second place)) (string= (symbol-name (second place)) "CPU"))
           (let ((f (find (car place) (core::find-regs isa nil) :key #'core::rf-slot)))
             (when (and f (null (core::rf-count f)) (not (core::rf-scratch f)))
               (let ((rsym (liveness-sym (core::rf-name f))))
                 (or (mapcar #'first (cdr (assoc rsym bmap)))
                     (list (list :slot rsym)))))))
          (t nil)))

  ;; ---- expression read / DPB analysis ----------------------------------------------

  (defun place-expr-match-p (expr reg-sym isa)
    "does EXPR directly read single register REG-SYM of ISA?"
    (and (consp expr)
         (or (and (eq (car expr) :rf) (null (cddr expr)) (eq (liveness-sym (second expr)) reg-sym))
             (and (eq (car expr) :slot) (eq (liveness-sym (second expr)) reg-sym))
             (and (symbolp (car expr)) (= (length expr) 2)
                  (symbolp (second expr)) (string= (symbol-name (second expr)) "CPU")
                  (let ((f (find (car expr) (core::find-regs isa nil) :key #'core::rf-slot)))
                    (and f (null (core::rf-count f)) (eq (liveness-sym (core::rf-name f)) reg-sym)))))))

  (defun collect-expr-reads (isa expr bmap scratch)
    "collect all canonical liveness atoms read anywhere in EXPR (skipping SCRATCH files);
     (bit-at R pos) and (bit-field R pos w) on a flag register R read only the addressed
     bits rather than the entire register"
    (let ((reads nil)
          (seen (make-hash-table :test 'eq)))
      (labels ((add (atoms)
                 (dolist (a atoms) (pushnew a reads :test #'equal)))
               (scratch-p (name)
                 (member name scratch :test #'core::same-name-p))
               (walk (x)
                 (when (and (consp x) (not (eq (car x) 'quote)) (not (gethash x seen)))
                   (setf (gethash x seen) t)
                   (cond
                     ;; (bit-at flag-reg pos) -> only that bit
                     ((and (eq (car x) 'bit-at) (= (length x) 3) (integerp (third x))
                           (let ((base (second x)))
                             (loop for entry in bmap
                                   for rsym = (car entry)
                                   when (place-expr-match-p base rsym isa)
                                     return (progn (add (atoms-for-bit-range rsym (third x) 1 bmap)) t)))))
                     ;; (bit-field flag-reg pos width) -> only [pos, pos+width)
                     ((and (eq (car x) 'bit-field) (= (length x) 4)
                           (integerp (third x)) (integerp (fourth x))
                           (let ((base (second x)))
                             (loop for entry in bmap
                                   for rsym = (car entry)
                                   when (place-expr-match-p base rsym isa)
                                     return (progn (add (atoms-for-bit-range rsym (third x) (fourth x) bmap)) t)))))
                     ;; (ldb (byte width pos) flag-reg) -> only [pos, pos+width)
                     ((and (eq (car x) 'ldb) (= (length x) 3)
                           (consp (second x)) (eq (car (second x)) 'byte)
                           (integerp (second (second x))) (integerp (third (second x)))
                           (let ((base (third x)))
                             (loop for entry in bmap
                                   for rsym = (car entry)
                                   when (place-expr-match-p base rsym isa)
                                     return (progn
                                              (add (atoms-for-bit-range rsym (third (second x))
                                                                        (second (second x)) bmap))
                                              t)))))
                     ((eq (car x) :reg)
                      (add (list (list :reg (second x))))
                      (walk (second x)))
                     ((eq (car x) :flag)
                      (unless (scratch-p (second x))
                        (add (canonicalize-flag-place isa x bmap)))
                      (when (fourth x) (walk (fourth x))))
                     ((eq (car x) :rf)
                      (unless (scratch-p (second x))
                        (if (cddr x)
                            (progn (add (list (list :rf (liveness-sym (second x)) (third x))))
                                   (walk (third x)))
                            (add (canonicalize-place isa x bmap)))))
                     ((eq (car x) :slot)
                      (unless (scratch-p (second x))
                        (add (canonicalize-place isa x bmap))))
                     ;; (accessor cpu) reading a state register
                     ((and (symbolp (car x)) (= (length x) 2)
                           (symbolp (second x)) (string= (symbol-name (second x)) "CPU"))
                      (let ((f (find (car x) (core::find-regs isa nil) :key #'core::rf-slot)))
                        (when (and f (null (core::rf-count f)) (not (core::rf-scratch f)))
                          (add (canonicalize-place isa x bmap)))))
                     (t
                      (dolist (sub (cdr x)) (walk sub)))))))
        (walk expr)
        (nreverse reads))))

  (defun dissect-flag-dpb (isa reg-sym expr bmap)
    "when EXPR is a chain of (dpb val (byte width pos) base) rooted at REG-SYM itself,
     return (values t written-atoms val-exprs): the exact flag bits overwritten by the
     DPB chain and the value expressions evaluated (without counting the preserved base
     register as read). Returns (values nil nil nil) otherwise"
    (let ((written nil) (vals nil) (cur expr) (any nil))
      (loop while (and (consp cur) (eq (car cur) 'dpb) (= (length cur) 4)
                       (consp (third cur)) (eq (car (third cur)) 'byte)
                       (integerp (second (third cur))) (integerp (third (third cur))))
            do (let ((v (second cur))
                     (w (second (third cur)))
                     (pos (third (third cur))))
                 (setq any t)
                 (push v vals)
                 (dolist (a (atoms-for-bit-range reg-sym pos w bmap))
                   (pushnew a written :test #'equal))
                 (setq cur (fourth cur))))
      (if (and any (place-expr-match-p cur reg-sym isa))
          (values t (nreverse written) (nreverse vals))
          (values nil nil nil))))

  (defun expr-preserves-place-p (isa expr target bmap)
    "true when EXPR might preserve TARGET's old value along some branch (e.g. a
     conditional (if c new-val old-val)): in that case the write is NOT an unconditional
     kill of TARGET"
    (cond ((and (consp expr) (eq (car expr) 'if) (= (length expr) 4))
           (or (expr-preserves-place-p isa (third expr) target bmap)
               (expr-preserves-place-p isa (fourth expr) target bmap)))
          (t (member target (canonicalize-place isa expr bmap) :test #'equal))))

  (defun liveness-scratch-names (isa)
    (mapcar #'core::rf-name (remove-if-not #'core::rf-scratch (core::find-regs isa nil))))

  (defun liveness-control-places (isa)
    "DEFCONTROL :pc and :npc places of ISA, which are control flow rather than data places"
    (let ((ctrl (find-control isa nil)))
      (when ctrl (remove nil (list (getf ctrl :pc) (getf ctrl :npc))))))

  (defun fold-static-flags (isa expr static-flags bmap)
    "replace static flag atoms in EXPR according to STATIC-FLAGS alist ((place . value) ...)
     (matching canonicalized flag atoms across packages) and simplify"
    (if (null static-flags)
        expr
        (let ((norm (mapcar (lambda (kv)
                              (let ((atoms (canonicalize-place isa (car kv) bmap)))
                                (cons (if (= (length atoms) 1) (first atoms) (car kv)) (cdr kv))))
                            static-flags)))
          (labels ((walk (x)
                     (let* ((atoms (and (consp x) (eq (car x) :flag)
                                        (canonicalize-place isa x bmap)))
                            (key (if (and atoms (= (length atoms) 1)) (first atoms) x))
                            (hit (assoc key norm :test #'equal)))
                       (cond (hit (cdr hit))
                             ((atom x) x)
                             ((eq (car x) 'quote) x)
                             (t (cons (walk (car x)) (mapcar #'walk (cdr x))))))))
            (simp (walk expr))))))

  (defun insn-liveness-info (isa insn &key assume static-flags extra-readers (include-fielded t))
    "-> (values reads writes clobbers) of canonical liveness atoms for DEFINSN
     instruction INSN of ISA under ASSUME (default GUEST-ASSUMPTIONS):
       READS    - registers and individual flag bits read by INSN;
       WRITES   - registers and individual flag bits written by INSN;
       CLOBBERS - subset of WRITES that INSN unconditionally overwrites (kills).
     STATIC-FLAGS: optional alist (((:flag F f) . val) ...) for static mode flags
     (such as 6502 D=0 binary mode), folded before read/write extraction."
    (let* ((bmap (isa-flag-bit-map isa :include-fielded include-fielded))
           (scratch (liveness-scratch-names isa))
           (ctrl-places (liveness-control-places isa))
           (asm (or assume (guest-assumptions insn)))
           (rfields (guest-register-fields insn))
           (field-subs (remove-if (lambda (a) (or (member (car a) rfields) (not (integerp (cdr a))))) asm))
           (pure (guest-readers isa :extra extra-readers))
           (w0 (let ((*pure-fns* pure))
                 (latest-writes (guest-writes insn asm :static-pc t))))
           (reads nil) (writes nil) (clobbers nil)
           (unknown nil))
      (flet ((add-read (a) (pushnew a reads :test #'equal))
             (add-write (a) (pushnew a writes :test #'equal))
             (add-clobber (a) (pushnew a clobbers :test #'equal)))
        (dolist (p w0)
          (let* ((raw-place (car p))
                 (raw-val (cdr p))
                 (place (if (and (consp raw-place) (eq (car raw-place) :place))
                            (second raw-place)
                            raw-place)))
            (cond
              ((eq raw-place :unsupported) (setq unknown t))
              ;; ignore scratch register writes (CYC, IPOLL, FPX...)
              ((and (consp place) (member (car place) '(:rf :flag))
                    (member (second place) scratch :test #'core::same-name-p)))
              ;; ignore pure state-reader side-effects that symexec tagged before *pure-fns*
              ((and (consp raw-place) (eq (car raw-place) :effect)
                    (not (member (second raw-place) '(mem-write wmem-write smem-write)))))
              (t
               (let* ((sub-val (if field-subs (sublis field-subs raw-val) raw-val))
                      (val (fold-static-flags isa (simp sub-val) static-flags bmap)))
                 (when (or (eq val :unknown) (mentions-p val '(:unknown)))
                   (setq unknown t))
                 ;; control write (NPC) or memory store: contributes READS only (never killed as a flag/reg)
                 (if (or (and (consp raw-place) (eq (car raw-place) :effect))
                         (member place ctrl-places :test #'equal)
                         (and (consp place) (eq (car place) :slot) (eq (liveness-sym (second place)) 'npc)))
                     (dolist (a (collect-expr-reads isa val bmap scratch)) (add-read a))
                     ;; data or flag write
                     (let* ((rsym (and (consp place) (eq (car place) :rf) (null (cddr place))
                                       (liveness-sym (second place))))
                            (is-flag-reg (and rsym (assoc rsym bmap))))
                       (if is-flag-reg
                           ;; whole flag register write: check for DPB chain touching a subset of bits
                           (multiple-value-bind (dpb-p wbits vexprs)
                               (dissect-flag-dpb isa rsym val bmap)
                             (if dpb-p
                                 (progn
                                   (dolist (ve vexprs)
                                     (dolist (a (collect-expr-reads isa ve bmap scratch)) (add-read a)))
                                   (dolist (wb wbits)
                                     (add-write wb)
                                     (add-clobber wb)))
                                 ;; full whole-register write (e.g. PLP, RTI, A64 ADDS):
                                 (let ((atoms (mapcar #'first (cdr is-flag-reg))))
                                   (dolist (a (collect-expr-reads isa val bmap scratch)) (add-read a))
                                   (dolist (a atoms)
                                     (add-write a)
                                     (unless (expr-preserves-place-p isa val a bmap)
                                       (add-clobber a))))))
                           ;; individual flag bit or register write
                           (let ((atoms (canonicalize-place isa raw-place bmap)))
                             (dolist (a (collect-expr-reads isa val bmap scratch)) (add-read a))
                             (dolist (a atoms)
                               (add-write a)
                               (unless (expr-preserves-place-p isa val a bmap)
                                 (add-clobber a))))))))))))
        (when unknown
          ;; conservative fallback: unknown body may read all flags and clobbers nothing
          (dolist (f (isa-flag-bits isa :include-fielded include-fielded)) (add-read f))
          (setq clobbers nil))
        (values (nreverse reads) (nreverse writes) (nreverse clobbers)))))

  ;; ---- backward block-level liveness -----------------------------------------------

  (defun flag-atom-p (atom)
    "true when ATOM represents a flag bit/field (:flag ...)"
    (and (consp atom) (eq (car atom) :flag)))

  (defun resolve-block-step (isa step &key static-flags extra-readers (include-fielded t))
    "normalize one block step into (values label reads writes clobbers).
     STEP may be:
       - an INSN-INFO struct (DEFINSN);
       - an instruction name symbol in ISA;
       - (insn-or-name . assume-alist) with decoded field/register assumptions;
       - a plist (:op label :reads (...) :writes (...) [:clobbers (...)]) for
         abstract IR or non-DEFINSN ISAs (e.g. Z80)"
    (cond ((and (consp step) (keywordp (car step)))
           (let ((r (getf step :reads))
                 (w (getf step :writes))
                 (c (if (member :clobbers step) (getf step :clobbers) (getf step :writes))))
             (values (getf step :op) r w c)))
          ((and (consp step) (not (keywordp (car step))))
           (let* ((head (car step))
                  (insn (if (symbolp head) (find-insn isa head) head)))
             (multiple-value-bind (r w c)
                 (insn-liveness-info isa insn :assume (cdr step)
                                     :static-flags static-flags :extra-readers extra-readers
                                     :include-fielded include-fielded)
               (values (insn-name insn) r w c))))
          (t
           (let ((insn (if (symbolp step) (find-insn isa step) step)))
             (multiple-value-bind (r w c)
                 (insn-liveness-info isa insn
                                     :static-flags static-flags :extra-readers extra-readers
                                     :include-fielded include-fielded)
               (values (insn-name insn) r w c))))))

  (defun set-union-eq (a b)
    "ordered union of lists A and B under EQUAL"
    (let ((out (copy-list a)))
      (dolist (x b out)
        (unless (member x out :test #'equal)
          (setq out (append out (list x)))))))

  (defun set-diff-eq (a b)
    "elements of A not in B under EQUAL, preserving A's order"
    (remove-if (lambda (x) (member x b :test #'equal)) a))

  (defun block-liveness (isa steps &key (exit-live :all) static-flags extra-readers (include-fielded t))
    "backward liveness over guest basic block STEPS (list of INSN-INFOs, names,
     (insn . assume) pairs, or (:op ... :reads ... :writes ... :clobbers ...) plists).
     EXIT-LIVE:
       :all  - all declared flag bits of ISA are live at block exit (conservative default);
       nil   - no flags/registers assumed live at block exit;
       list  - exact list of live-out atoms at block exit.
     Returns a list of per-instruction plists in program order:
       (:op :reads :writes :clobbers :live-in :live-out
        :live-flags-in :live-flags-out :live-writes :dead-writes :dead-flag-writes)."
    (let* ((step-infos
             (mapcar (lambda (st)
                       (multiple-value-bind (op r w c)
                           (resolve-block-step isa st :static-flags static-flags
                                               :extra-readers extra-readers
                                               :include-fielded include-fielded)
                         (list op r w c)))
                     steps))
           (live (cond ((eq exit-live :all)
                        (if isa (isa-flag-bits isa :include-fielded include-fielded) nil))
                       ((listp exit-live) (copy-list exit-live))
                       (t nil)))
           (out nil))
      (dolist (info (reverse step-infos) out)
        (destructuring-bind (op reads writes clobbers) info
          (let* ((live-out (copy-list live))
                 (live-in (set-union-eq reads (set-diff-eq live-out clobbers)))
                 (live-writes (remove-if-not (lambda (w) (member w live-out :test #'equal)) writes))
                 (dead-writes (remove-if (lambda (w) (member w live-out :test #'equal)) writes))
                 (dead-flag-writes (remove-if-not #'flag-atom-p dead-writes)))
            (push (list :op op
                        :reads reads
                        :writes writes
                        :clobbers clobbers
                        :live-in live-in
                        :live-out live-out
                        :live-flags-in (remove-if-not #'flag-atom-p live-in)
                        :live-flags-out (remove-if-not #'flag-atom-p live-out)
                        :live-writes live-writes
                        :dead-writes dead-writes
                        :dead-flag-writes dead-flag-writes)
                  out)
            (setq live live-in))))))

  (defun block-dead-flag-writes (isa steps &key (exit-live :all) static-flags extra-readers (include-fielded t))
    "per-instruction list of dead flag writes for basic block STEPS"
    (mapcar (lambda (entry) (getf entry :dead-flag-writes))
            (block-liveness isa steps :exit-live exit-live :static-flags static-flags
                            :extra-readers extra-readers :include-fielded include-fielded)))

  (defun target-liveness-atom (target)
    "map an isel write TARGET ((:flag R f [i]), (:gpr r), (:reg r), (:rf F n), (:slot s [w]))
     to its canonical liveness atom, or nil for non-eliminable effects (:store, :trap, :call)"
    (when (consp target)
      (case (car target)
        (:flag (if (fourth target)
                   (list :flag (liveness-sym (second target)) (liveness-sym (third target)) (fourth target))
                   (list :flag (liveness-sym (second target)) (liveness-sym (third target)))))
        ((:gpr :reg) (list :reg (second target)))
        (:rf (if (cddr target)
                 (list :rf (liveness-sym (second target)) (third target))
                 (list :slot (liveness-sym (second target)))))
        (:slot (list :slot (liveness-sym (second target))))
        (t nil))))

  (defun prune-dead-writes (writes live-out &key (flags-only nil) (keep-effects t))
    "filter WRITES (((target . expr-or-plan) ...)) using LIVE-OUT from BLOCK-LIVENESS,
     dropping every write whose target is dead (not in LIVE-OUT).
     When FLAGS-ONLY is true, only drops dead :flag writes (keeping all register writes).
     When KEEP-EFFECTS is true (default), memory stores/calls/traps are always kept."
    (remove-if (lambda (w)
                 (let ((atom (target-liveness-atom (car w))))
                   (and atom
                        (or (not flags-only) (flag-atom-p atom))
                        (not (and keep-effects (null atom)))
                        (not (member atom live-out :test #'equal)))))
               writes))

  (defun block-liveness-summary (analysis)
    "-> (values total-flag-writes live-flag-writes dead-flag-writes) across ANALYSIS
     (the result of BLOCK-LIVENESS)"
    (let ((total 0) (dead 0))
      (dolist (entry analysis (values total (- total dead) dead))
        (incf total (count-if #'flag-atom-p (getf entry :writes)))
        (incf dead (length (getf entry :dead-flag-writes)))))))
