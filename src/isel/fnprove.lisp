;;;; fnprove.lisp - a guest's leaf function as one unit: its effect from the description, proved equal to a meaning.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A function found in guest code (by its words, src/core/sigmatch.lisp, or
;;;; by its symbol) can be replaced as a whole when its effect is known and
;;;; equal to a declared meaning (docs/plan.md, Track 1: proved macro
;;;; rewrites). This file does leaf functions: their forward branches as
;;;; paths, and one loop by induction on its passes. Nothing here names an
;;;; ISA or an ABI: what an instruction does is its description's
;;;; (GUEST-WRITES under the state view, *SX-STATE-VIEW*, as src/rec/devirt.lisp
;;;; and the A64 control goals read it), and which registers are arguments,
;;;; results, the link and the callee-saved ones is the ABI's
;;;; (src/core/abi.lisp).
;;;;
;;;; Running. FN-WALK runs the words from the function's entry at ORG (DECODE,
;;;; the ISA's DEFINE-DECODER, a word -> its instruction's index), each
;;;; register an expression of the registers' values at the entry, (:reg n),
;;;; and of memory. Each instruction's writes are its GUEST-WRITES with the
;;;; word's field values (FN-STEP), each register or other place it reads the
;;;; value the instructions before it left there, the pc the word's address,
;;;; the field arithmetic computed (FN-FOLD), the GPR file's :zero register
;;;; read as 0. Its next pc gives the control: the next word; a jump forward;
;;;; a conditional branch forward, whose two targets are two paths, each with
;;;; its condition; or an address the function does not give (a return
;;;; through a register), which ends the path. DEFCONTROL's places say the
;;;; rest (MIPS): a branch that writes the delayed next pc (:nnpc) takes
;;;; effect after its delay slot, the next word, which runs first; a load
;;;; that writes :load-delay's register and value lands after the next
;;;; instruction, which reads the register as it was; the :taken and
;;;; :delay-state places are the interpreter's and are skipped. An
;;;; instruction whose writes the state view cannot describe (a raise, an
;;;; unaligned store) is taken again with its trap conditions split off
;;;; (GUEST-WRITES :traps): its writes are those when none holds, and each
;;;; condition is a row "does not raise", proved false.
;;;;
;;;; Memory. The stores are kept in order. A read of memory is resolved
;;;; against them, the newest first (FN-RESOLVE): a store of the same form
;;;; (WMEM-WRITE for WMEM-READ, MEM-WRITE for MEM-READ, the same byte order),
;;;; the same width and the same address (PROVE-SAME) gives the value read; a
;;;; store proved apart (the distance between the two addresses, modulo their
;;;; views' width, FN-ADDR-VIEW: A64 el0's 39 bits, at least the store's bytes
;;;; and at most the room left by the read's; an access past the view's top
;;;; wraps onto its bottom; views of two widths are not compared) is passed
;;;; over; past them all the read is of the
;;;; memory as it was at the entry. A store that is neither (an address it
;;;; may or may not share, a narrower read inside a wider store) refuses the
;;;; read, and so does a loop's stores (their passes are not kept apart). Refused, naming the word: a word no instruction decodes; a write
;;;; the description does not give (:unknown) or that may raise; an effect
;;;; other than a store; a read of memory that a store before it may or may
;;;; not overlap (below); a call (a jump that writes the link register); a branch
;;;; back but the one loop's; a branch in a delay slot, or one that may
;;;; raise; a write to a register a load still loads (its delay slot), a load
;;;; in flight at the return or at the loop's branch back; field arithmetic whose result could be wider than 1023
;;;; bits (FN-FOLD names the shift count or width: ctil's integers at
;;;; transpile time are 1024 bits); more than 16 paths or 256 steps.
;;;;
;;;; The loop. A branch back to an earlier word H, from the word B, with no
;;;; other branch in H .. B, is a loop; the meaning declares it:
;;;;
;;;;   :loop (:pass K :at ((REG E) ...) :stores ((BITS A V) ...) :exit X [:passes N])
;;;;
;;;; REG an ABI register name, E its value at H after K passes (K a variable),
;;;; the stores one pass makes, and X: the pass K is the last when X holds.
;;;; Proved by induction, each row under the path's conditions: at the first
;;;; arrival at H each REG is E with K = 0 (loop entry); one pass from H with
;;;; each REG at E(K), for every K, gives E(K + 1), the declared stores, and
;;;; goes back exactly when X(K) does not hold (loop step, stores, goes on).
;;;; Any other place a pass writes is a leaf of its own at H, which no pass
;;;; may read before it writes it (else refused: the place carries a value
;;;; from pass to pass, and :at must name it). After the loop the path goes on
;;;; from B's next word with each REG at E(K + 1), K now the last pass, X(K)
;;;; one of its conditions; the meaning's results may name K. A loop that
;;;; both reads and stores memory must give :passes N: each read of a pass
;;;; (of the memory as the loop found it, past its own pass's stores, which
;;;; FN-RESOLVE took) is proved apart from each store of every earlier pass,
;;;; a second pass variable K' with K' < K < N (rows "loop read I apart from
;;;; an earlier pass's store J"). A copy's meaning then assumes its two
;;;; ranges apart in the address view (:assume).
;;;;
;;;; Termination. These rows prove partial correctness: where the loop ends,
;;;; it ends as the meaning says, but a loop that never ends is not refuted
;;;; (it would hang where a replacement returns). A counted loop declares
;;;; :passes N, an expression over the arguments alone (one that names K is
;;;; refused), and three rows prove that
;;;; it ends after exactly N passes: N is not 0, X(N - 1) holds, and no X(K)
;;;; holds for K below N - 1. A loop whose end depends on memory (a string's
;;;; length) has no such N: its meaning names the same end (the first K with
;;;; X(K)), and its proof stays partial.
;;;;
;;;;   (fn-prove ISA ABI WORDS MEANING :decode DECODE [:org ORG])
;;;;     -> (values VERDICT ROWS)
;;;;
;;;; MEANING is (:args (NAME ...) :results (E ...) [:stores ((BITS A V) ...)]
;;;; [:loop ...] [:assume (TEST ...)] [:frame N]): each NAME the ABI's next integer
;;;; argument register's value at the entry, each TEST of :assume a
;;;; precondition over them (every row is proved where they hold: an aligned
;;;; pointer, for a load that raises on an unaligned one), N the bytes below
;;;; the entry's stack pointer that are the function's own frame (a store
;;;; proved to lie there, in its address's view, is a row "in the frame" and
;;;; is not compared: the memory below the stack pointer is no place the
;;;; caller has; register saves), each E the value of the ABI's next integer result register,
;;;; written in core's vocabulary (memory read in the guest's own form, its
;;;; address as the description computes it). ROWS are (WHAT RESULT) for each
;;;; check, by PROVE-SAME (prove.lisp), on each path under its conditions
;;;; ("path N: " before each when there are several): the loop's rows; each
;;;; word's trap conditions false ("does not raise"); the
;;;; next pc is the link register's value at the entry (the function returns);
;;;; each result is its meaning; the stack pointer and every callee-saved
;;;; register written hold their entry value; the stores outside the loop are
;;;; the meaning's, one for one, but for the function's own frame; a flag or a register of another file written
;;;; is the caller's to keep (as a scratch register is) unless the ABI's
;;;; :callee-saved-bits names it, whose bits then hold their entry value; no
;;;; other place is written. VERDICT is :proved when every row is, else the
;;;; first row's verdict that is not (:refuted, with its counterexample,
;;;; :unknown or :unsupported), or :refused with FN-WALK's reason.
;;;;
;;;;   (fn-effect ISA ABI WORDS :decode DECODE [:org ORG])
;;;;     -> (values (:regs ... :others ... :stores ... :next E) nil) or (values nil why)
;;;;
;;;; is the one path of a function with no branch.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(fn-effect fn-prove))

  (defun fn-mem-read-p (x)
    "is X a read of guest memory, (WMEM-READ n a) or (MEM-READ n a)?"
    (and (consp x) (symbolp (car x)) (member (symbol-name (car x)) '("WMEM-READ" "MEM-READ") :test #'string=)))

  (defun fn-reads-memory-p (x)
    (cond ((atom x) nil) ((fn-mem-read-p x) t) (t (or (fn-reads-memory-p (car x)) (fn-reads-memory-p (cdr x))))))

  (defun fn-store-p (key)
    "is the write KEY a store, (:effect WMEM-WRITE) or (:effect MEM-WRITE)?"
    (and (consp key) (eq (car key) :effect) (symbolp (second key))
         (member (symbol-name (second key)) '("WMEM-WRITE" "MEM-WRITE") :test #'string=)))

  (defvar *fn-zero* nil "the register FN-STEP's ISA reads as 0 (its GPR file's :zero, MIPS's r0), or nil")

  (defun fn-subst (x fields pc bytes regs others &optional nnpc)
    "X, an expression of one instruction's symexec under the state view (*SX-STATE-VIEW*), with its FIELDS'
     values, the pc (the symbol PC) the word's address PC, the next pc ((:slot npc)) the next word's and the
     delayed one (NNPC, DEFCONTROL :nnpc's slot) the word's after, each register (:reg n) the value REGS gives
     it (*FN-ZERO* 0) and each other place the value OTHERS gives it"
    (cond ((and (symbolp x) (assoc x fields)) (cdr (assoc x fields)))
          ((eq x 'pc) pc)
          ((atom x) x)
          ((eq (car x) 'quote) x)
          ((equal x '(:slot npc)) (+ pc bytes))
          ((and nnpc (equal x nnpc)) (+ pc bytes bytes))
          ((eq (car x) :reg)
           (let ((n (fn-subst (second x) fields pc bytes regs others nnpc)))
             (cond ((and (integerp n) (eql n *fn-zero*)) 0)
                   ((integerp n) (let ((v (assoc n regs))) (if v (cdr v) (list :reg n))))
                   (t (list :reg n)))))
          ((assoc x others :test #'equal) (cdr (assoc x others :test #'equal)))
          (t (cons (fn-subst (car x) fields pc bytes regs others nnpc)
                   (fn-subst (cdr x) fields pc bytes regs others nnpc)))))

  ;; the operations FN-FOLD computes when every operand is an integer: core's integer vocabulary
  (defparameter *fn-fold-ops*
    '("+" "-" "*" "LOGAND" "LOGIOR" "LOGXOR" "LOGNOT" "ASH" "INTEGER-LENGTH" "FLOOR" "CEILING" "MOD" "REM"
      "ONES" "WRAP" "SEXT" "ROTL" "ROTR" "MIN" "MAX" "ABS" "LOGCOUNT" "LDB" "LOGBITP" "BSWAP" "CLZ"))

  (defconstant +fn-fold-bits+ 1023
    "the widest integer FN-FOLD computes: ctil's at transpile time are 1024-bit two's complement
     (tools/btil/src/lisp.h), an operation past that an error (builtin.c, CHK-OVF)")

  (defconstant +fn-fold-mask-bits+ 510
    "the widest mask ctil makes at transpile time (builtin.c's LOW-MASK: a byte size past 510 is an error), so
     the widest WRAP, SEXT, LDB, ROTL, ROTR, BSWAP and CLZ that FN-FOLD computes")

  (defvar *fn-fold-refused* nil "why FN-FOLD left an operation of integers uncomputed, or nil")

  (defun fn-fold-past (y)
    "why computing Y, an operation of integers, could stop ctil (a result wider than +FN-FOLD-BITS+, a mask
     wider than +FN-FOLD-MASK-BITS+, a division by zero), its shift count or width named; or nil"
    (let ((name (symbol-name (car y))) (args (cdr y)))
      (flet ((len (v) (if (integerp v) (integer-length v) 0))
             (past (n what) (and (> n +fn-fold-bits+)
                                 (format nil "(~(~A~) ...) ~A: up to ~D bits, past the ~D that are computed"
                                         (car y) what n +fn-fold-bits+)))
             (wide (n what) (and (integerp n) (> n +fn-fold-mask-bits+)
                                 (format nil "(~(~A~) ...) ~A: a mask past the ~D bits that are made"
                                         (car y) what +fn-fold-mask-bits+))))
        (cond ((string= name "ASH")
               (and (integerp (second args)) (> (second args) 0)
                    (past (+ (len (first args)) (second args)) (format nil "by ~D" (second args)))))
              ((string= name "ONES")
               (past (+ (or (first args) 0) (or (second args) 0)) (format nil "of ~D bits" (first args))))
              ((string= name "LDB")
               (or (wide (second (first args)) (format nil "of ~D bits" (second (first args))))
                   (past (third (first args)) (format nil "at ~D" (third (first args))))))
              ((member name '("WRAP" "SEXT" "ROTL" "ROTR" "BSWAP" "CLZ") :test #'string=)
               (wide (first args) (format nil "of width ~D" (first args))))
              ;; the bounds below are ucas's exact ranges over operands of integer-length a, b, ... (x in -2^a ..
              ;; 2^a - 1, every point; PR #2157): a product of any number of factors, the sum of their lengths
              ;; plus one ((-2^a)(-2^b) is 2^(a + b)); a sum or a difference of n operands, the longest plus
              ;; integer-length (n - 1), at least one (a negation's too); a magnitude or a quotient, the
              ;; dividend's plus one (-2^a's magnitude, and its quotient by -1, is 2^a)
              ((string= name "*")
               (past (+ (reduce #'+ (mapcar #'len args)) 1) "of a product"))
              ((member name '("+" "-") :test #'string=)
               (past (+ (reduce #'max (mapcar #'len args) :initial-value 0) (max 1 (integer-length (- (length args) 1))))
                     "of a sum"))
              ((string= name "ABS") (past (+ (len (first args)) 1) "of a magnitude"))
              ((member name '("FLOOR" "CEILING" "MOD" "REM") :test #'string=)
               (if (eql (second args) 0)
                   (format nil "(~(~A~) ...) by zero" (car y))
                   (past (+ (len (first args)) 1) "of a quotient")))
              ((string= name "LOGBITP")
               (and (integerp (first args)) (or (< (first args) 0) (> (first args) +fn-fold-bits+))
                    (format nil "(logbitp ~D ...): no bit of the ~D that are computed" (first args) +fn-fold-bits+)))
              (t nil)))))

  (defun fn-fold (x)
    "X with each operation of *FN-FOLD-OPS* whose operands are integers (LDB's byte specifier of integers)
     computed: the fields' values make most of a description's field arithmetic constant. An operation that
     could stop ctil (FN-FOLD-PAST) is not computed: *FN-FOLD-REFUSED* says which. ONES is computed as
     (ash (lognot (ash -1 n)) pos), whose steps are no wider than its result, and a right shift by more
     than +FN-FOLD-BITS+ as the sign it leaves (ctil's ASH takes no count past 32 bits)"
    (if (or (atom x) (eq (car x) 'quote))
        x
        (let ((y (cons (car x) (mapcar #'fn-fold (cdr x)))))
          (if (and (symbolp (car y)) (member (symbol-name (car y)) *fn-fold-ops* :test #'string=)
                   (every (lambda (a) (or (integerp a)
                                          (and (consp a) (eq (car a) 'byte) (every #'integerp (cdr a)))))
                          (cdr y)))
              (let ((past (fn-fold-past y)) (name (symbol-name (car y))))
                (cond (past (setq *fn-fold-refused* past) y)
                      ((and (string= name "ONES") (<= 1 (length (cdr y)) 2) (>= (second y) 0)
                            (or (null (cddr y)) (>= (third y) 0)))
                       (ash (lognot (ash -1 (second y))) (or (third y) 0)))
                      ((and (string= name "ASH") (< (third y) (- +fn-fold-bits+)))
                       (if (< (second y) 0) -1 0))
                      (t (let ((v (eval y))) (if (integerp v) v y)))))
              y))))

  (defun fn-place-slot (isa place)
    "PLACE, a DEFCONTROL place (accessor cpu), as the state view names it, (:slot s); nil when it is none"
    (and (consp place) (let ((e (assoc (car place) (state-fields isa)))) (and e (list :slot (second e))))))

  (defun fn-control (isa)
    "ISA's control places in the state view: (values nnpc ldr ldv skip): the delayed next pc (DEFCONTROL
     :nnpc), the register and the value of a load in flight (:load-delay), and SKIP, the places a step keeps
     for the next one that this file reads from those three alone (:taken, :delay-state's flag and taken bit,
     the load's :copy). :delay-state's :kind and :target are not skipped: a branch that writes them (a slot of
     another kind) is a place the meaning does not declare"
    (let* ((c (find-control isa nil)) (ld (getf c :load-delay)) (ds (getf c :delay-state)))
      (values (fn-place-slot isa (getf c :nnpc))
              (fn-place-slot isa (getf ld :reg))
              (fn-place-slot isa (getf ld :value))
              (remove nil (mapcar (lambda (p) (fn-place-slot isa p))
                                  (list (getf c :taken) (getf ds :flag) (getf ds :taken) (getf ld :copy)))))))

  (defun fn-addr-view (addr bits)
    "ADDR, an address the description computed, as (values width sum): its view's low WIDTH bits (an outer
     (ldb (byte w 0) sum) or (wrap w sum)) and the sum inside; else BITS, the memory form's, and ADDR"
    (cond ((and (consp addr) (symbolp (car addr)) (string= (symbol-name (car addr)) "LDB")
                (consp (second addr)) (eq (car (second addr)) 'byte) (integerp (second (second addr)))
                (eql (third (second addr)) 0))
           (values (second (second addr)) (third addr)))
          ((and (consp addr) (eq (car addr) 'wrap) (integerp (second addr)))
           (values (second addr) (third addr)))
          (t (values bits addr))))

  (defun fn-apart-test (a an wa b bn wb)
    "the test that the AN bytes at A and the BN bytes at B are apart, or nil when their address views' widths
     WA and WB (FN-ADDR-VIEW: A64 el0's 39 bits, MIPS's 32, else the memory form's) differ: the distance from
     B to A, modulo the views' width, at least BN and at most 2^width - AN. In the view's width an access past
     its top wraps onto its bottom, so one that would not overlap in a wider space is taken as overlapping"
    (and (eql wa wb)
         (let ((d (list 'wrap wa (list '- a b))))
           (list 'and (list '>= d bn) (list '<= d (- (ash 1 wa) an))))))

  (defun fn-apart (a an wa b bn wb isa width &optional assume)
    "are the AN bytes at A and the BN bytes at B apart (FN-APART-TEST) for every value where the tests ASSUME
     hold (PROVE-SAME)?"
    (let ((test (fn-apart-test a an wa b bn wb)))
      (and test
           (eq (first (prove-same (list 'b2i test) 1 :reg-width width :isa isa :assume (and assume (cons 'and assume))
                                  :slots (fn-slots isa a b assume)))
               :proved))))

  (defun fn-resolve (x stores isa width &optional assume)
    "X, before its field arithmetic is computed (so each address keeps its view, FN-ADDR-VIEW), with each read
     of memory resolved against the STORES before it (oldest first; :LOOP a loop's stores; each store with its
     address's view width):
     the newest store of the same form, width and address (proved where the tests ASSUME hold: the path's
     conditions, the meaning's :assume) gives the value read; one proved apart
     is passed over; a read reaches the memory as it was at the entry past them all -> (values x why), WHY
     when a store is neither (or a loop's)"
    (labels ((walk (x)
               (if (or (atom x) (eq (car x) 'quote))
                   x
                   (let ((y (cons (car x) (mapcar #'walk (cdr x)))))
                     (if (fn-mem-read-p y) (read y) y))))
             (read (r)
               (let* ((rname (symbol-name (car r))) (n (second r)) (a (third r)) (order (fourth r))
                      (wname (if (string= rname "WMEM-READ") "WMEM-WRITE" "MEM-WRITE"))
                      (bits (if (string= rname "WMEM-READ") 64 32)))
                 (dolist (s (reverse stores) r)
                   (when (eq s :loop)
                     (return-from fn-resolve
                       (values nil (format nil "a read of ~D bits at ~S after a loop that stores (memory order across passes is not modelled yet)" n (simp a)))))
                   (destructuring-bind (sb sa sv sname sorder sview) s
                     (cond ((and (string= sname wname) (equal sorder order) (eql sb n) (integerp n)
                                 (eq (first (prove-same a sa :reg-width width :isa isa :assume (and assume (cons 'and assume))
                                                        :slots (fn-slots isa a sa assume)))
                                     :proved))
                            (return-from read sv))
                           ((and (integerp n) (integerp sb)
                                 (fn-apart a (floor n 8) (fn-addr-view a bits) sa (floor sb 8) sview isa width assume)))
                           (t (return-from fn-resolve
                                (values nil (format nil "a read of ~D bits at ~S after a store of ~D bits at ~S, neither the same place nor apart (proved): not yet"
                                                    n (simp a) sb sa))))))))))
      (values (walk x) nil)))

  (defun fn-step (isa w pc regs others stores &key decode (width 64) assume)
    "the instruction W at PC of ISA run on REGS and OTHERS (alists: register number or place -> value), after the
     STORES so far -> (values regs others new-stores next why nnext load traps): NEXT the next pc it writes (nil:
     none), WHY a refusal naming the word, NNEXT the delayed next pc (a branch with a delay slot), LOAD
     (register . value) a load whose value lands after the next instruction, TRAPS the conditions under which
     it raises (GUEST-WRITES with :traps: the writes are those when none holds). Each read of memory is
     resolved against STORES (FN-RESOLVE), WIDTH the registers' for its proofs, where the tests ASSUME hold"
    (let* ((control (find-control isa nil))
           (bytes (or (getf control :insn-bytes) 4))
           (gpr (find :gpr (core::find-regs isa nil) :key #'core::rf-role))
           (zero (and gpr (core::rf-zero gpr)))
           (insn (find (funcall decode w) (isa-insns (find-isa isa)) :key #'insn-index)))
      (unless insn
        (return-from fn-step (values nil nil nil nil (format nil "~8,'0X at ~X: no instruction" w pc))))
      (multiple-value-bind (nnpc ldr ldv skip) (fn-control isa)
        (let ((fields (mapcar (lambda (f) (cons (first f) (ldb (byte (third f) (second f)) w))) (insn-fields insn))))
        ;; the writes in the state view; an instruction with a write that view cannot describe (a raise, or a
        ;; store only an aligned address makes) is taken again with its trap conditions split off (GUEST-WRITES
        ;; :traps): its writes when none holds. Not a branch: under :traps, a branch writing a control slot on
        ;; one side only (MIPS's nnpc) is read as a rare path, a trap (SX-LONE-SLOT-WRITES)
        (multiple-value-bind (ws traps)
            (let* ((*sx-state-view* t) (plain (guest-writes insn fields)))
              (cond ((notany (lambda (x) (eq (cdr x) :unknown)) plain) (values plain nil))
                    ;; a branch with a write it cannot describe (a branch-likely's nullified slot, (:effect
                    ;; nullify)) stays as it is: the write is refused by its name below
                    ((some (lambda (x) (or (equal (car x) '(:place (:slot npc))) (and nnpc (equal (car x) (list :place nnpc)))))
                           plain)
                     (values plain nil))
                    (t (guest-writes insn fields :traps t))))
          (let ((seen nil) (new-regs nil) (new-others nil) (new-stores nil) (next nil) (nnext nil)
                (load-reg nil) (load-val nil))
            (flet ((why (text)
                     (return-from fn-step
                       (values nil nil nil nil (format nil "~8,'0X at ~X (~(~A~)): ~A" w pc (insn-name insn) text))))
                   (sub (e) (let ((*fn-fold-refused* nil) (*fn-zero* zero))
                              (multiple-value-bind (r why) (fn-resolve (fn-subst e fields pc bytes regs others nnpc)
                                                                       stores isa width assume)
                                (when why
                                  (return-from fn-step
                                    (values nil nil nil nil (format nil "~8,'0X at ~X (~(~A~)): ~A" w pc (insn-name insn) why))))
                                (let ((v (fn-fold r)))
                                  (when *fn-fold-refused*
                                    (return-from fn-step
                                      (values nil nil nil nil
                                              (format nil "~8,'0X at ~X (~(~A~)): ~A" w pc (insn-name insn) *fn-fold-refused*))))
                                  (simp v))))))
              (dolist (x ws)
                (when (eq (cdr x) :unknown)
                  (why (format nil "its write of ~S is not described" (car x))))
                )
              ;; latest first: a place written twice keeps its latest write; the stores in order
              (dolist (x ws)
                (let ((key (car x)))
                  (cond ((fn-store-p key)
                         (let ((s (cdr x)))
                           (push (list (second s) (sub (third s)) (sub (fourth s)) (symbol-name (first s)) (fifth s)
                                       (fn-addr-view (third s) (if (string= (symbol-name (first s)) "WMEM-WRITE") 64 32)))
                                 new-stores)))
                        ((and (consp key) (eq (car key) :effect))
                         (why (format nil "an effect, ~(~A~), other than a store: a call no DEFCALL declares the effects of"
                                      (second key))))
                        ((member key seen :test #'equal))
                        (t
                         (push key seen)
                         (cond ((eq (car key) :reg)
                                (let ((n (sub (second key))))
                                  (unless (integerp n) (why (format nil "a register write to ~S" key)))
                                  (unless (eql n zero) (push (cons n (sub (cdr x))) new-regs))))
                               ((equal key '(:place (:slot npc))) (setq next (sub (cdr x))))
                               ((and nnpc (equal key (list :place nnpc))) (setq nnext (sub (cdr x))))
                               ((and ldr (equal key (list :place ldr))) (setq load-reg (sub (cdr x))))
                               ((and ldv (equal key (list :place ldv))) (setq load-val (sub (cdr x))))
                               ((and (eq (car key) :place) (member (second key) skip :test #'equal)))
                               ((eq (car key) :place) (push (cons (second key) (sub (cdr x))) new-others))
                               (t (push (cons (sub key) (sub (cdr x))) new-others)))))))
              (when (and next nnext)
                (why "it writes the next pc and the delayed one (a slot run on one path only): not yet"))
              (when (and load-reg (not (integerp load-reg)))
                (why (format nil "a load into ~S, no register" load-reg)))
              ;; the instruction's writes all read the state before it
              (dolist (r new-regs) (setq regs (cons r (remove (car r) regs :key #'car))))
              (dolist (o new-others) (setq others (cons o (remove (car o) others :key #'car :test #'equal))))
              (values regs others new-stores next nil nnext
                      (and load-reg (not (eql load-reg zero)) (cons load-reg load-val))
                      (mapcar #'sub traps)))))))))

  (defun fn-target (next pc bytes &optional (fall (+ pc bytes)))
    "NEXT, an instruction's next pc at PC (FALL: the address that goes on in order), as control: (:fall),
     (:jump target), (:cond test taken not-taken), or (:leave next) (an address the function does not give: a
     return, through a register)"
    (cond ((null next) (list :fall))
          ((integerp next) (if (= next fall) (list :fall) (list :jump next)))
          ((and (consp next) (eq (car next) 'if) (= (length next) 4) (integerp (third next)) (integerp (fourth next)))
           (list :cond (second next) (third next) (fourth next)))
          (t (list :leave next))))

  (defun fn-control-of (next nnext pc bytes)
    "the control of an instruction at PC: its next pc's (FN-TARGET), or its delayed one's, which takes effect
     after the delay slot (the word after the slot going on in order) -> (values control delayed)"
    (if nnext
        (values (fn-target nnext pc bytes (+ pc bytes bytes)) t)
        (values (fn-target next pc bytes) nil)))

  (defun fn-loop-of (isa abi-name words org decode)
    "the one loop of WORDS: (values header back-edge delayed) as word indices (DELAYED: its branch back has a
     delay slot, the word after it, which each pass runs), (values nil nil nil) when there is none, or (values
     nil nil nil why): a call (a jump that writes ABI-NAME's link register), or a branch back whose loop is not
     one straight run of words"
    (let* ((bytes (or (getf (find-control isa nil) :insn-bytes) 4)) (back nil) (delayed nil) (n (length words))
           (lr (abi-reg-number abi-name (abi abi-name :link))))
      (loop for w in words for k from 0 for pc = (+ org (* k bytes))
            do (multiple-value-bind (r o st next why nnext) (fn-step isa w pc nil nil nil :decode decode)
                 (declare (ignore o st))
                 (when why (return-from fn-loop-of (values nil nil nil why)))
                 (multiple-value-bind (c d) (fn-control-of next nnext pc bytes)
                   (when (and (eq (first c) :jump) (assoc lr r))
                     (return-from fn-loop-of
                       (values nil nil nil (format nil "~8,'0X at ~X: a call to ~X (it writes the link register): not a leaf"
                                                   w pc (second c)))))
                   (dolist (to (case (first c) (:jump (list (second c))) (:cond (cddr c))))
                     (when (<= to pc)
                       (when back
                         (return-from fn-loop-of (values nil nil nil (format nil "a second branch back, at ~X: not yet" pc))))
                       (unless (and (>= to org) (zerop (mod (- to org) bytes)))
                         (return-from fn-loop-of (values nil nil nil (format nil "a branch back to ~X, no word's start" to))))
                       (setq back (cons (floor (- to org) bytes) k) delayed d))))))
      (when back
        (when (>= (+ (cdr back) (if delayed 1 0)) n)
          (return-from fn-loop-of (values nil nil nil (format nil "the loop's branch back at ~X has no delay slot word"
                                                             (+ org (* bytes (cdr back)))))))
        ;; the loop's words run straight: no other branch in them, nor in the branch back's delay slot
        (loop for k from (car back) to (+ (cdr back) (if delayed 1 0)) for pc = (+ org (* k bytes))
              unless (= k (cdr back))
                do (multiple-value-bind (r o st next why nnext) (fn-step isa (nth k words) pc nil nil nil :decode decode)
                     (declare (ignore r o st why))
                     (unless (eq (first (fn-control-of next nnext pc bytes)) :fall)
                       (return-from fn-loop-of
                         (values nil nil nil (format nil "a branch at ~X inside the loop of ~X to ~X: not yet"
                                                     pc (+ org (* bytes (car back))) (+ org (* bytes (cdr back))))))))))
      (if back (values (car back) (cdr back) delayed) (values nil nil nil))))

  (defun fn-reads (x)
    "the reads of memory in X, each once"
    (let ((out nil))
      (labels ((walk (x) (cond ((atom x))
                               ((eq (car x) 'quote))
                               ((fn-mem-read-p x) (pushnew x out :test #'equal) (walk (cdr x)))
                               (t (walk (car x)) (walk (cdr x))))))
        (walk x))
      (reverse out)))

  (defun fn-tree-has (x leaf)
    (cond ((equal x leaf) t) ((atom x) nil) (t (or (fn-tree-has (car x) leaf) (fn-tree-has (cdr x) leaf)))))

  (defun fn-slots (isa &rest xs)
    "the (:slot name) leaves of XS with their widths: the ISA's state fields' (STATE-FIELDS: (accessor slot .
     bits)), 64 for the ones this file makes"
    (let ((names nil) (fields (mapcar (lambda (f) (cons (second f) (cddr f))) (state-fields isa))))
      (labels ((walk (x) (cond ((atom x))
                               ((and (eq (car x) :slot) (symbolp (second x))) (pushnew (second x) names))
                               (t (walk (car x)) (walk (cdr x))))))
        (dolist (x xs) (walk x)))
      (mapcar (lambda (n) (cons n (let ((f (assoc n fields))) (if (and f (integerp (cdr f))) (cdr f) 64)))) names)))

  (defun fn-walk (isa abi-name words meaning &key decode (org 0) (max 256) (paths-max 16))
    "the paths of the leaf function WORDS from its entry (the header): (values paths why), each path a plist
     (:conds (test ...) :regs alist :others alist :stores list :next e :rows loop-rows :traps ((pc test) ...))"
    (let* ((bytes (or (getf (find-control isa nil) :insn-bytes) 4))
           (n (length words)) (done nil)
           (lr (abi-reg-number abi-name (abi abi-name :link)))
           (env (loop for a in (getf meaning :args) for r in (abi-args abi-name :int)
                      collect (cons a (list :reg (abi-reg-number abi-name r)))))
           (assume (mapcar (lambda (a) (sublis env a)) (getf meaning :assume)))
           (loop-spec (getf meaning :loop))
           (pass (list :slot 'fn-pass))
           (width (or (abi abi-name :word-bits) 64)))
      (multiple-value-bind (head back delayed why) (fn-loop-of isa abi-name words org decode)
        (when why (return-from fn-walk (values nil why)))
        (when (and head (null loop-spec))
          (return-from fn-walk (values nil (format nil "a loop from ~X to ~X, and the meaning declares none"
                                                   (+ org (* bytes head)) (+ org (* bytes back))))))
        (labels ((at-k (e k) (sublis (cons (cons (getf loop-spec :pass) k) env) e))
                 (prove (a b conds)
                   (let ((all (append conds assume)))
                     (prove-same a b :reg-width width :isa isa :assume (and all (cons 'and all))
                                     :slots (fn-slots isa a b all))))
                 (exec (k regs others stores pl conds)
                   ;; the word K, then the value of the load in flight PL (register . value), which the word read
                   ;; as it was -> (values regs others new-stores next nnext load traps called)
                   (let ((pc (+ org (* k bytes))))
                     (multiple-value-bind (r o st next why nnext load traps) (fn-step isa (nth k words) pc regs others stores
                                                                                      :decode decode :width width
                                                                                      :assume (append conds assume))
                       (when why (return-from fn-walk (values nil why)))
                       (let ((called (not (eq (assoc lr r) (assoc lr regs)))))
                         (when pl
                           (unless (eq (assoc (car pl) r) (assoc (car pl) regs))
                             (return-from fn-walk
                               (values nil (format nil "~8,'0X at ~X writes R~D, which the load before it still loads (its delay slot): not yet"
                                                   (nth k words) pc (car pl)))))
                           (setq r (cons (cons (car pl) (cdr pl)) (remove (car pl) r :key #'car))))
                         (values r o st next nnext load (mapcar (lambda (c) (list pc c)) traps) called)))))
                 (run-body (regs others stores conds)
                   ;; the loop's words once, from the header: (values regs others stores continue traps)
                   (let ((st nil) (cont nil) (pl nil) (pb nil) (tr nil)
                         (last (+ back (if delayed 1 0))) (hpc (+ org (* bytes head))))
                     (loop for k from head to last
                           do (multiple-value-bind (r o s next nnext load traps) (exec k regs others (append stores st) pl conds)
                                (setq regs r others o st (append st s) pl load tr (append tr traps))
                                (cond ((= k back)
                                       (let ((c (fn-control-of next nnext (+ org (* k bytes)) bytes)))
                                         (unless (eq (first c) :cond)
                                           (return-from fn-walk
                                             (values nil (format nil "the loop's branch back at ~X is not conditional"
                                                                 (+ org (* k bytes))))))
                                         (setq pb c)))
                                      ((and (= k last) delayed)))
                                (when (and (= k last) pb)
                                  (setq cont (cond ((eql (third pb) hpc) (second pb))
                                                   ((eql (fourth pb) hpc) (list 'not (second pb)))
                                                   (t (return-from fn-walk
                                                        (values nil (format nil "the loop's branch back does not go to ~X" hpc)))))))))
                     (when pl
                       (return-from fn-walk (values nil "a load in flight at the loop's branch back: not yet")))
                     (values regs others st cont tr)))
                 (run-loop (regs others stores conds)
                   ;; the loop by induction on the passes done, K (the header)
                   (let* ((at (mapcar (lambda (x) (cons (abi-reg-number abi-name (first x)) (second x)))
                                      (getf loop-spec :at)))
                          (names (mapcar (lambda (x) (cons (abi-reg-number abi-name (first x)) (first x)))
                                         (getf loop-spec :at)))
                          (k1 (list 'wrap width (list '+ pass 1)))
                          (rows nil) (carry nil))
                     (dolist (a at)
                       (push (list (format nil "loop entry ~(~A~)" (cdr (assoc (car a) names)))
                                   (prove (or (cdr (assoc (car a) regs)) (list :reg (car a))) (at-k (cdr a) 0) conds))
                             rows))
                     ;; the header after K passes: the :at registers their meaning, every other place the body
                     ;; writes a leaf of its own, which no pass may read before writing it
                     (multiple-value-bind (r1 o1) (run-body regs others stores conds)
                       (dolist (x r1)
                         (unless (or (assoc (car x) at) (equal (cdr x) (cdr (assoc (car x) regs))))
                           (push (cons (car x) (list :slot (intern (format nil "FN-CARRY-R~D" (car x)) :isel))) carry)))
                       (loop for x in o1 for i from 0
                             unless (equal (cdr x) (cdr (assoc (car x) others :test #'equal)))
                               do (push (cons (car x) (list :slot (intern (format nil "FN-CARRY-P~D" i) :isel))) carry)))
                     (let ((hregs (append (mapcar (lambda (a) (cons (car a) (at-k (cdr a) pass))) at)
                                          (remove-if-not #'integerp carry :key #'car)
                                          (remove-if (lambda (x) (or (assoc (car x) at) (assoc (car x) carry))) regs)))
                           (hothers (append (remove-if #'integerp carry :key #'car)
                                            (remove-if (lambda (x) (assoc (car x) carry :test #'equal)) others))))
                       (multiple-value-bind (r2 o2 st2 cont traps) (run-body hregs hothers stores conds)
                         (let ((outs (append (mapcar (lambda (a) (cdr (assoc (car a) r2))) at) st2 (list cont)
                                             (mapcar #'second traps))))
                           (dolist (c carry)
                             (when (fn-tree-has outs (cdr c))
                               (return-from fn-walk
                                 (values nil (format nil "~S carries a value from one pass to the next; the loop's :at does not name it"
                                                     (if (integerp (car c)) (list :reg (car c)) (car c))))))))
                         ;; a loop that reads and stores: each pass's reads (of the memory as the loop found it, those
                         ;; its own pass did not store) apart from every earlier pass's stores, K' < K < N
                         (let ((reads (fn-reads (append (mapcar #'cdr r2) (mapcar #'cdr o2) st2 (list cont)
                                                        (mapcar #'second traps)))))
                           (when (and st2 reads)
                             (let ((nn (getf loop-spec :passes)) (pass2 (list :slot 'fn-pass2)))
                               (when (or (null nn) (fn-tree-has nn (getf loop-spec :pass)))
                                 (return-from fn-walk
                                   (values nil "a loop that reads and stores memory needs :passes N over the arguments (each pass's reads kept apart from the earlier passes' stores, K' < K < N)")))
                               (setq nn (sublis env nn))
                               (loop for r in reads for i from 0
                                     do (loop for st in st2 for j from 0
                                              do (let* ((bits (if (string= (symbol-name (car r)) "WMEM-READ") 64 32))
                                                        (test (fn-apart-test (third r) (floor (second r) 8)
                                                                             (fn-addr-view (third r) bits)
                                                                             (subst pass2 pass (second st) :test #'equal)
                                                                             (floor (first st) 8) (sixth st))))
                                                   (push (list (format nil "loop read ~D apart from an earlier pass's store ~D" i j)
                                                               (if test
                                                                   (prove (list 'b2i test) 1
                                                                          (append conds (list (list '< pass2 pass) (list '< pass nn))))
                                                                   (list :refuted "the read's and the store's address views differ")))
                                                         rows)))))))
                         (dolist (a at)
                           (push (list (format nil "loop step ~(~A~)" (cdr (assoc (car a) names)))
                                       (prove (or (cdr (assoc (car a) r2)) (list :reg (car a))) (at-k (cdr a) k1) conds))
                                 rows))
                         (let ((want (getf loop-spec :stores)))
                           (if (/= (length st2) (length want))
                               (push (list "loop stores" (list :refuted (format nil "~D stores a pass, the meaning has ~D"
                                                                                (length st2) (length want))))
                                     rows)
                               (loop for g in st2 for m in want for i from 0
                                     do (if (/= (first g) (first m))
                                            (push (list (format nil "loop store ~D" i)
                                                        (list :refuted (format nil "~D bits, the meaning's ~D" (first g) (first m))))
                                                  rows)
                                            (progn (push (list (format nil "loop store ~D's address" i)
                                                               (prove (second g) (at-k (second m) pass) conds)) rows)
                                                   (push (list (format nil "loop store ~D's value" i)
                                                               (prove (third g) (at-k (third m) pass) conds)) rows))))))
                         (dolist (tp traps)
                           (push (list (format nil "loop: ~X does not raise" (first tp))
                                       (prove (list 'b2i (second tp)) 0 conds))
                                 rows))
                         (push (list "loop goes on unless its exit holds"
                                     (prove (list 'b2i cont) (list 'b2i (list 'not (at-k (getf loop-spec :exit) pass))) conds))
                               rows)
                         ;; termination: the loop runs N passes, its exit at N - 1 and at none before
                         (let ((nn (getf loop-spec :passes)))
                           (when nn
                             (when (fn-tree-has nn (getf loop-spec :pass))
                               (return-from fn-walk
                                 (values nil (format nil "the loop's :passes ~S names its pass variable ~(~A~): N depends on the arguments alone"
                                                     nn (getf loop-spec :pass)))))
                             (let* ((nn (sublis env nn)) (last (list 'wrap width (list '- nn 1)))
                                    (x (getf loop-spec :exit)))
                               (push (list "loop runs at least once" (prove (list 'b2i (list '/= nn 0)) 1 conds)) rows)
                               (push (list "loop ends at pass N - 1" (prove (list 'b2i (at-k x last)) 1 conds)) rows)
                               (push (list "loop ends at no pass before N - 1"
                                           (prove (list 'b2i (list 'or (list '>= pass last) (list 'not (at-k x pass)))) 1 conds))
                                     rows))))
                         ;; after the loop: the pass K the last, the :at registers at K + 1
                         (values (append (mapcar (lambda (a) (cons (car a) (at-k (cdr a) k1))) at)
                                         (remove-if (lambda (x) (assoc (car x) at)) r2))
                                 o2
                                 (append conds (list (at-k (getf loop-spec :exit) pass)))
                                 (reverse rows)
                                 st2))))))
          ;; a path: index, registers, other places, stores (in order, :LOOP where a loop stored), conditions, the
          ;; loop's rows, steps, PL (a load in flight), PB (a branch taking effect after this word, its delay
          ;; slot: (control . called)), TRAPS ((pc test) ...)
          (let ((todo (list (list :k 0 :regs nil :others nil :stores nil :conds nil :rows nil :steps 0
                                  :pl nil :pb nil :traps nil))))
            (loop while todo
                  do (let* ((p (pop todo))
                            (k (getf p :k)) (regs (getf p :regs)) (others (getf p :others)) (stores (getf p :stores))
                            (conds (getf p :conds)) (rows (getf p :rows)) (steps (getf p :steps))
                            (pl (getf p :pl)) (pb (getf p :pb)) (traps (getf p :traps)))
                       (loop
                         (when (>= steps max) (return-from fn-walk (values nil (format nil "no return in ~D steps" max))))
                         (when (or (< k 0) (>= k n))
                           (return-from fn-walk (values nil (format nil "a path runs to ~X, past the words" (+ org (* k bytes))))))
                         (if (and head (= k head))
                             (progn
                               (when (or pl pb)
                                 (return-from fn-walk (values nil "a load or a branch in flight at the loop's header: not yet")))
                               (multiple-value-bind (r o c lrows lst) (run-loop regs others stores conds)
                                 ;; the loop's stores, in their place: a read after them is refused
                                 (when lst (setq stores (append stores (list :loop))))
                                 (setq regs r others o conds c rows (append rows lrows)
                                       k (+ back (if delayed 2 1)) steps (+ steps 1))))
                             (let ((pc (+ org (* k bytes))))
                               (multiple-value-bind (r o st next nnext load tr called)
                                   (exec k regs others stores pl conds)
                                 (setq regs r others o stores (append stores st) steps (+ steps 1)
                                       pl load traps (append traps tr))
                                 (let ((c nil))
                                   (cond (pb
                                          (when (or next nnext)
                                            (return-from fn-walk
                                              (values nil (format nil "~8,'0X at ~X: a branch or a jump in a delay slot (undefined on MIPS)"
                                                                  (nth k words) pc))))
                                          (setq c (car pb) called (cdr pb) pb nil))
                                         (nnext (setq pb (cons (fn-control-of nil nnext pc bytes) called)))
                                         (t (setq c (fn-target next pc bytes))))
                                   (flet ((index (to)
                                            (unless (and (> to pc) (zerop (mod (- to org) bytes)))
                                              (return-from fn-walk (values nil (format nil "a branch at ~X to ~X: not a forward one to a word" pc to))))
                                            (floor (- to org) bytes)))
                                     (if (null c)
                                         (setq k (+ k 1))   ; the delay slot is next
                                         (ecase (first c)
                                           (:fall (setq k (+ k 1)))
                                           (:jump
                                            ;; a jump that writes the link register is a call
                                            (when called
                                              (return-from fn-walk
                                                (values nil (format nil "a call to ~X at ~X (it writes the link register): not a leaf"
                                                                    (second c) pc))))
                                            (setq k (index (second c))))
                                           (:cond
                                            (when (>= (+ (length done) (length todo)) paths-max)
                                              (return-from fn-walk (values nil (format nil "more than ~D paths" paths-max))))
                                            (push (list :k (index (fourth c)) :regs regs :others others :stores stores
                                                        :conds (append conds (list (list 'not (second c)))) :rows rows
                                                        :steps steps :pl pl :pb nil :traps traps)
                                                  todo)
                                            (setq conds (append conds (list (second c))) k (index (third c))))
                                           (:leave
                                            (when pl
                                              (return-from fn-walk
                                                (values nil (format nil "a load into R~D still in flight at the return at ~X: not yet"
                                                                    (car pl) pc))))
                                            (push (list :conds conds :regs regs :others others :stores stores :next (second c)
                                                        :rows rows :traps traps)
                                                  done)
                                            (return))))))))))))
            (values (reverse done) nil))))))

  (defun fn-kept (abi-name place)
    "what ABI ABI-NAME keeps of PLACE across a call: nil (the caller's to keep: a flag or a register of
     another file that :callee-saved-bits does not name), ((lsb width) ...) (the bits it names), or :none
     (PLACE is no flag or register: the ABI says nothing of it)"
    (let ((file (cond ((and (consp place) (eq (car place) :flag) (symbolp (second place))) (second place))
                      ((and (consp place) (eq (car place) :rf) (symbolp (second place))) (second place))))
          (n (and (consp place) (eq (car place) :rf) (third place))))
      (if (null file)
          :none
          (loop for (f first last lsb width) in (abi abi-name :callee-saved-bits)
                when (and (string= (symbol-name f) (symbol-name file))
                          (or (null n) (and (integerp n) (<= first n last))))
                  collect (list lsb width)))))

  (defun fn-effect (isa abi-name words &key decode (org 0) (max 256))
    "the effect of the straight-line leaf function WORDS of ISA under the ABI ABI-NAME from its entry at ORG
     (the header), or (values nil why)"
    (multiple-value-bind (paths why) (fn-walk isa abi-name words nil :decode decode :org org :max max)
      (cond (why (values nil why))
            ((cdr paths) (values nil (format nil "~D paths (it branches): FN-PROVE takes them" (length paths))))
            (t (let ((p (first paths)))
                 (values (list :regs (sort (copy-list (getf p :regs)) #'< :key #'car) :others (getf p :others)
                               :stores (remove :loop (getf p :stores)) :next (getf p :next))
                         nil))))))

  (defun fn-prove (isa abi-name words meaning &key decode (org 0))
    "(values verdict rows): is the leaf function WORDS of ISA under the ABI ABI-NAME equal to MEANING? (the header)"
    (let ((args (getf meaning :args)) (results (getf meaning :results)))
      (when (> (length args) (length (abi-args abi-name :int)))
        (return-from fn-prove
          (values (list :refused (format nil "~D arguments, the ABI ~(~A~) passes ~D in registers"
                                         (length args) abi-name (length (abi-args abi-name :int))))
                  nil)))
      (when (> (length results) (length (abi-results abi-name :int)))
        (return-from fn-prove
          (values (list :refused (format nil "~D results, the ABI ~(~A~) returns ~D in registers"
                                         (length results) abi-name (length (abi-results abi-name :int))))
                  nil)))
      (multiple-value-bind (paths why) (fn-walk isa abi-name words meaning :decode decode :org org)
        (unless paths
          (return-from fn-prove (values (list :refused why) nil)))
        (let* ((num (lambda (name) (abi-reg-number abi-name name)))
               ;; the arguments, and the loop's pass: after the loop, the last pass
               (env (append (loop for a in args for r in (abi-args abi-name :int)
                                  collect (cons a (list :reg (funcall num r))))
                            (let ((k (getf (getf meaning :loop) :pass))) (and k (list (cons k (list :slot 'fn-pass)))))))
               (width (or (abi abi-name :word-bits) 64))
               (rows nil))
          (loop for p in paths for i from 1
                do (let* ((conds (append (getf p :conds) (mapcar (lambda (a) (sublis env a)) (getf meaning :assume))))
                          (assume (and conds (cons 'and conds)))
                          (pre (if (cdr paths) (format nil "path ~D: " i) ""))
                          (regs (getf p :regs)))
                     (flet ((value (n) (let ((v (assoc n regs))) (if v (cdr v) (list :reg n))))
                            (row (what a b)
                              (push (list (concatenate 'string pre what)
                                          (prove-same a b :reg-width width :isa isa :assume assume
                                                          :slots (fn-slots isa a b assume)))
                                    rows))
                            (fail (what why) (push (list (concatenate 'string pre what) (list :refuted why)) rows)))
                       (dolist (r (getf p :rows)) (push (list (concatenate 'string pre (first r)) (second r)) rows))
                       ;; each word's trap conditions: the path's writes are those when none holds
                       (dolist (tp (getf p :traps))
                         (row (format nil "~X does not raise" (first tp)) (list 'b2i (second tp)) 0))
                       (row "returns" (getf p :next) (list :reg (funcall num (abi abi-name :link))))
                       (loop for e in results for r in (abi-results abi-name :int)
                             do (row (format nil "~(~A~)" r) (value (funcall num r)) (sublis env e)))
                       (dolist (r (cons (abi abi-name :sp) (abi abi-name :callee-saved)))
                         (let ((n (funcall num r)))
                           (when (assoc n regs)
                             (row (format nil "~(~A~) kept" r) (value n) (list :reg n)))))
                       ;; the function's own frame (:frame N): a store whose bytes lie in the N below the entry's stack
                       ;; pointer, in its address's view (FN-ADDR-VIEW), is no place the caller has
                       (let ((got nil) (want (getf meaning :stores)) (frame (getf meaning :frame))
                             (sp (list :reg (funcall num (abi abi-name :sp)))))
                         (loop for g in (remove :loop (getf p :stores)) for j from 0
                               do (if (and frame (integerp (first g)))
                                      (multiple-value-bind (w e) (fn-addr-view (second g) (if (string= (fourth g) "WMEM-WRITE") 64 32))
                                        (let* ((d (list 'wrap w (list '- sp e)))
                                               (in (list 'b2i (list 'and (list '>= d (floor (first g) 8)) (list '<= d frame))))
                                               (r (prove-same in 1 :reg-width width :isa isa :assume assume
                                                                   :slots (fn-slots isa in assume))))
                                          ;; in the frame: a row, and not compared; else a store the caller sees
                                          (if (eq (first r) :proved)
                                              (push (list (format nil "~Astore ~D in the frame" pre j) r) rows)
                                              (push (cons j g) got))))
                                      (push (cons j g) got)))
                         (setq got (reverse got))
                         (if (/= (length got) (length want))
                             (fail "stores" (format nil "~D stores, the meaning has ~D" (length got) (length want)))
                             (loop for (j . g) in got for m in want
                                   do (if (/= (first g) (first m))
                                          (fail (format nil "store ~D" j) (format nil "~D bits, the meaning's ~D" (first g) (first m)))
                                          (progn (row (format nil "store ~D's address" j) (second g) (sublis env (second m)))
                                                 (row (format nil "store ~D's value" j) (third g) (sublis env (third m))))))))
                       ;; the other places: a flag or a register of another file is the caller's to keep unless the
                       ;; ABI's :callee-saved-bits names it (as a scratch register is); anything else, no meaning declares
                       (dolist (o (getf p :others))
                         (let ((kept (fn-kept abi-name (car o))))
                           (cond ((null kept))
                                 ((eq kept :none) (fail (format nil "~S" (car o)) "a place the meaning does not declare"))
                                 (t (dolist (b kept)
                                      (row (format nil "~S kept" (car o))
                                           (list 'ldb (list 'byte (second b) (first b)) (cdr o))
                                           (list 'ldb (list 'byte (second b) (first b)) (car o)))))))))))
          (setq rows (reverse rows))
          (let ((bad (find-if-not (lambda (r) (eq (first (second r)) :proved)) rows)))
            (values (if bad (cons (first (second bad)) (cons (first bad) (rest (second bad)))) (list :proved))
                    rows)))))))
