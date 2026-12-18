;;;; spvxlf.lisp - the generated translator's control flow on SPIR-V: the structure and its fallback, over the walk of gpuxlf.lisp.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Step 9's gaps G5 and G6 in the run-time translator (spvxl.lisp). At
;;;; build time, each instruction of the translator's names gets its control
;;;; summary (front.lisp, GUEST-FLOW): an instruction that only falls
;;;; through is data, and goes through its variants as before; one that
;;;; branches, pushes or pops a token of the control stack (core/flow.lisp,
;;;; DEFSTACK) or ends the lane is flow. For a flow instruction the macro
;;;; makes, from the summary and no table that a person writes (steps 1
;;;; to 3 and these functions are gpuxlf.lisp's, which the ROCm host's
;;;; translator shares; 4 and 5 are this file's):
;;;;
;;;;   NAME-INFO          its effects' conditions as the fields decide them
;;;;                      (1, 0, -1 read at run time, -2 no plan), the
;;;;                      kinds and targets of its push and pop, the
;;;;                      register its branch target reads, its traps
;;;;   NAME-TARGET        its branch target for a register value
;;;;   NAME-COND-EMIT     an effect's condition read at run time, written
;;;;                      (the cover's plan, as a variant's writes are)
;;;;   NAME-TARGET-EMIT   its branch target read at run time, written
;;;;
;;;; and for each data instruction NAME-GPR-WRITE: the value it writes to a
;;;; register when the fields decide it.
;;;;
;;;; At translation time (NAME-TRANSLATE):
;;;;
;;;; 1. The walk (NAME-DISCOVER) follows the summaries from the entry with
;;;;    the control stack as a value: a node of a tree of tokens (its
;;;;    parent, kind and target), one for each instruction. A pop goes to
;;;;    the nearest token of its kind, as a plain edge. An instruction that
;;;;    two paths reach with two stacks, or a push under a condition read at
;;;;    run time, makes the stack dynamic: the walk is made again with the
;;;;    stack at run time (below). A push past the stack's size or a pop
;;;;    with no token of its kind is refused (+SPVXL-WHY-CRS+), as the
;;;;    interpreter raises there.
;;;; 2. BRX (Q8 (b)): the register that the target reads is followed back
;;;;    in its block to the writes that the fields decide; a write under a
;;;;    guard read at run time adds its value and the walk goes on; one
;;;;    that always runs ends it. The targets are those values', and the
;;;;    branch is a switch over them. A value read at run time, the start of
;;;;    the program, or another entry into the block between the write and
;;;;    the BRX refuses the program (+SPVXL-WHY-BRX+).
;;;; 3. The blocks (NAME-BLOCKS): a block starts at the entry, at a target
;;;;    and after an instruction that branches; it ends at such an
;;;;    instruction or before a block. One more block, with no code, ends
;;;;    the program (the target of an EXIT under a condition).
;;;; 4. The structure (struct.lisp, Ramsey's placement): its tokens are
;;;;    written as SPIR-V constructs (NAME-STRUCT-EMIT, ScarletNX's
;;;;    shader_structure_step): each scope is a loop construct with a
;;;;    header, a body, a continue target and a merge; an IF is a selection
;;;;    on the condition of the branch that ends the block before; a switch
;;;;    is an OpSwitch on the BRX's target, a literal for each value; the
;;;;    pending exit is a Private variable.
;;;; 5. The fallback (NAME-FALLBACK-EMIT), for a graph that the structurizer
;;;;    refuses or a dynamic stack: a loop around an OpSwitch on a Private
;;;;    block number; each case is a block's code, then the number of the
;;;;    next. With a dynamic stack each token's kind and target (a block
;;;;    number) are Private variables, SIZE of each, and the depth: a push
;;;;    stores at the depth, a pop finds the nearest token of its kind by an
;;;;    unrolled search (ScarletNX's shader_dynamic_pop). A push past SIZE is
;;;;    dropped and a pop with no token ends the lane, where the interpreter
;;;;    raises :crs. NAME-FALLBACK says why (the structurizer's reason, or
;;;;    +XLF-DYNAMIC+); NAME-NFALLBACK counts the fallbacks.
;;;;
;;;; Reconvergence (step 9's plan, section 3.3): a SPIR-V invocation is one
;;;; lane, so its own semantics need none. Each SYNC target is the merge of
;;;; the construct that the SSY opened. With NAME-RECONVERGE 1 (a build whose
;;;; Vulkan device has VK_KHR_shader_maximal_reconvergence) the module
;;;; declares MaximallyReconvergesKHR (SPV_KHR_maximal_reconvergence), so
;;;; that the lanes meet at each merge as they do at a SYNC.
(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun spvxl-flow-slots (code-words stack)
    "the translator's slots for the flow (CODE-WORDS words, STACK the control stack's plist or nil): the walk's
     and the blocks' (GPUXLF-SLOTS), then the structure's and the fallback's"
    (let ((size (if stack (eval (getf stack :size)) 1))
          (scopes (+ (* 2 +scfg-blocks+) 2)))
      `((g (make-scfg) :type scfg)
        ,@(gpuxlf-slots code-words)
        (fallback 0 :type u8) (nfallback 0 :type u32) (reconverge 0 :type u1)
        ;; the functions of a program's parts (NAME-WALK)
        ,(gpuxl-arr-slot 'part-fn :u32 4)
        ;; the emission: the last block's condition and switch selector, the last body, the variables
        (cnd 0 :type u32) (sel 0 :type u32) (lastb 0 :type u32) (flag 0 :type u32) (blk 0 :type u32)
        (depth 0 :type u32) ,(gpuxl-arr-slot 'dkind :u32 size) ,(gpuxl-arr-slot 'dtarget :u32 size)
        ;; the scopes' labels (header, body, continue, merge) and breaks; the selections open
        ,(gpuxl-arr-slot 'lab :u32 (* 4 scopes)) ,(gpuxl-arr-slot 'used :u8 scopes)
        ,(gpuxl-arr-slot 's-merge :u32 +scfg-nesting+) ,(gpuxl-arr-slot 's-alt :u32 +scfg-nesting+)
        ,(gpuxl-arr-slot 's-used :u8 +scfg-nesting+) ,(gpuxl-arr-slot 's-case :u32 +scfg-nesting+)
        ,(gpuxl-arr-slot 's-tok :u32 +scfg-nesting+) ,(gpuxl-arr-slot 's-ntok :u32 +scfg-nesting+)
        (nsel 0 :type u32))))

  (defun spvxl-flow-forms (name isa host tilings arrays skip decode bytes gzero)
    "-> (values forms flow): the flow functions of the translator NAME (the walk's and the blocks', GPUXLF-FORMS;
     then the structure's and the fallback's), and the indexes of its flow instructions (see the header)"
    (let* ((stack (core::find-stack isa nil))
           (size (if stack (eval (getf stack :size)) 0))
           (disc (gpuxl-discard-slot isa))
           (disc-k (and disc (gpuxl-slot-index name disc))))
      (multiple-value-bind (shared flow) (gpuxlf-forms name isa host tilings arrays skip decode bytes gzero)
        (values
         (append
          shared
          (xlf-rename
           name
           `((defun xl-blocks (x n entry)
            "the blocks of the words seen, numbered from ENTRY's (XL-NUMBER-BLOCKS), into the graph (see the header)"
            (declare (type xl-xl x) (type u32 n entry))
            (xl-number-blocks x n entry)
            (when (= (xl-why x) 0)
              (let ((nb (xl-exitb x)) (g (xl-g x)))
                (declare (type u32 nb) (type scfg g))
                (scfg-begin g (+ nb 1))
                (dotimes (b nb)
                  (let* ((e (aref (xl-b-end x) b)) (tm (aref (xl-i-term x) e))
                         (next (if (< (+ e 1) n) (aref (xl-i-block x) (+ e 1)) 0)))
                    (declare (type u32 e next) (type u8 tm))
                    (cond ((= tm ,+xlt-none+) (scfg-block g b +scfg-fall+ next 0))
                          ((= tm ,+xlt-goto+) (scfg-block g b +scfg-goto+ (aref (xl-i-block x) (aref (xl-i-a x) e)) 0))
                          ((= tm ,+xlt-cond+)
                           (scfg-block g b +scfg-cond+ (aref (xl-i-block x) (aref (xl-i-a x) e)) next))
                          ((= tm ,+xlt-cexit+) (scfg-block g b +scfg-cond+ nb next))
                          ((= tm ,+xlt-switch+)
                           (scfg-block g b +scfg-switch+ 0 0)
                           (let ((first (aref (xl-i-vals x) e)))
                             (declare (type u32 first))
                             (dotimes (k (aref (xl-i-nvals x) e))
                               (scfg-case g b (aref (xl-i-block x) (xl-index (aref (xl-vals x) (+ first k)) n)))))
                           (unless (= (aref (xl-i-c x) e) 1) (scfg-case g b next)))
                          ;; a pop at run time: the graph is not structured (dynamic stack)
                          ((= tm ,+xlt-pop+) (scfg-block g b +scfg-exit+ 0 0))
                          (t (scfg-block g b +scfg-exit+ 0 0)))))
                (scfg-block g nb +scfg-exit+ 0 0)))
            nil)

          ;; ---- a block's code ----

          (defun xl-bool (x u)
            "the bool of the uint id U, not 0"
            (declare (type xl-xl x) (type u32 u))
            (let ((sh (xl-sh x)))
              (isa.spirv:spv-op (isa.spirv::sps-m sh) OpINotEqual (isa.spirv::sps-t-bool sh) :new u (isa.spirv::sps-u32 sh 0))))

          (defun xl-cond-id (x index word pc eff c)
            "the id of the bool: INDEX's guard and its condition of EFF (C its static value)"
            (declare (type xl-xl x) (type s32 index) (type (unsigned-byte ,(* 8 bytes)) word) (type u64 pc)
                     (type u8 eff) (type s64 c))
            (let* ((sh (xl-sh x)) (m (isa.spirv::sps-m sh))
                   (gb (if (= (xl-guard-static word) -1) (xl-bool x (xl-guard-emit x word)) 0))
                   (cb (if (= c -1) (xl-bool x (xl-cond-emit x index word pc eff)) 0)))
              (declare (type u32 gb cb))
              (cond ((and (/= gb 0) (/= cb 0)) (isa.spirv:spv-op m OpLogicalAnd (isa.spirv::sps-t-bool sh) :new gb cb))
                    ((/= gb 0) gb)
                    ((/= cb 0) cb)
                    (t (isa.spirv::sps-const sh 4 1)))))

          ,(gpuxlf-discard-form bytes disc-k '(isa.spirv::sps-harness (xl-sh x)) '(isa.spirv::sps-u32 (xl-sh x) 1))

          (defun xl-select (x c a b)
            "the uint id C ? A : B"
            (declare (type xl-xl x) (type u32 c a b))
            (let ((sh (xl-sh x)))
              (isa.spirv:spv-op (isa.spirv::sps-m sh) OpSelect (isa.spirv::sps-t-u32 sh) :new c a b)))

          (defun xl-dvar (x k kind)
            "the Private variable of the dynamic stack's token K: KIND 0 its kind, 1 its target"
            (declare (type xl-xl x) (type u32 k) (type u1 kind))
            (if (= kind 0)
                (progn (when (= (aref (xl-dkind x) k) 0) (setf (aref (xl-dkind x) k) (xl-var x)))
                       (aref (xl-dkind x) k))
                (progn (when (= (aref (xl-dtarget x) k) 0) (setf (aref (xl-dtarget x) k) (xl-var x)))
                       (aref (xl-dtarget x) k))))

          (defun xl-load (x var)
            (declare (type xl-xl x) (type u32 var))
            (let ((sh (xl-sh x)))
              (isa.spirv:spv-op (isa.spirv::sps-m sh) OpLoad (isa.spirv::sps-t-u32 sh) :new var)))

          (defun xl-store (x var v)
            (declare (type xl-xl x) (type u32 var v))
            (isa.spirv:spv-op (isa.spirv::sps-m (xl-sh x)) OpStore var v)
            nil)

          ,@(gpuxlf-dyn-stack-forms
             size :bindings '((sh (xl-sh x)) (m (isa.spirv::sps-m sh)) (tb (isa.spirv::sps-t-bool sh)))
             :dvar (lambda (k w) `(xl-dvar x ,k ,w))
             :ld (lambda (p) `(xl-load x ,p))
             :st (lambda (p v) `(xl-store x ,p ,v))
             :c32 (lambda (v) `(isa.spirv::sps-u32 sh ,v))
             :c1 (lambda (v) `(isa.spirv::sps-const sh 4 ,v))
             :cmp-eq (lambda (a b) `(isa.spirv:spv-op m OpIEqual tb :new ,a ,b))
             :cmp-ult (lambda (a b) `(isa.spirv:spv-op m OpULessThan tb :new ,a ,b))
             :band (lambda (a b) `(isa.spirv:spv-op m OpLogicalAnd tb :new ,a ,b))
             :bor (lambda (a b) `(isa.spirv:spv-op m OpLogicalOr tb :new ,a ,b))
             :add1 (lambda (a) `(isa.spirv:spv-op m OpIAdd (isa.spirv::sps-t-u32 sh) :new ,a (isa.spirv::sps-u32 sh 1)))
             :sel (lambda (c a b) `(xl-select x ,c ,a ,b)))

          (defun xl-return (x)
            "the lane ends: the body function returns (main then calls fini)"
            (declare (type xl-xl x))
            (let ((sh (xl-sh x)))
              (isa.spirv:spv-op (isa.spirv::sps-m sh) OpReturn)
              (setf (isa.spirv::sps-closed sh) 1)
              nil))

          (defun xl-emit-block (x b n)
            "block B's code, then the ids of its condition (XL-CND) or switch selector (XL-SEL); an exit returns"
            (declare (type xl-xl x) (type u32 b n))
            (if (= b (xl-exitb x))
                (xl-return x)
                (let ((e (aref (xl-b-end x) b)))
                  (declare (type u32 e))
                  ,@(gpuxlf-block-body-forms bytes skip '(isa.spirv::sps-u32 (xl-sh x) (xl-other x e))
                                             :on-exit '(xl-return x)))))

          ;; ---- the structured emission (ScarletNX's shader_structure_step) ----

          (defun xl-ensure-open (x)
            "a block for code that nothing reaches, where the last one ended"
            (declare (type xl-xl x))
            (let ((sh (xl-sh x)))
              (when (= (isa.spirv::sps-closed sh) 1)
                (isa.spirv::sps-label sh (isa.spirv::spv-id (isa.spirv::sps-m sh))))
              nil))

          (defun xl-break (x s)
            "to scope S's merge"
            (declare (type xl-xl x) (type u32 s))
            (setf (aref (xl-used x) s) 1)
            (isa.spirv::sps-branch (xl-sh x) (aref (xl-lab x) (+ (* 4 s) 3)))
            nil)

          (defun xl-unreachable (x)
            (declare (type xl-xl x))
            (let ((sh (xl-sh x)))
              (isa.spirv:spv-op (isa.spirv::sps-m sh) OpUnreachable)
              (setf (isa.spirv::sps-closed sh) 1)
              nil))

          (defun xl-pending (x s)
            "at scope S's merge: a pending exit goes on to the parent scope (left by
             its merge, or repeated when it is the exit's loop); else the code after"
            (declare (type xl-xl x) (type u32 s))
            (let* ((g (xl-g x)) (sh (xl-sh x)) (m (isa.spirv::sps-m sh)) (tb (isa.spirv::sps-t-bool sh))
                   (parent (- (aref (scfg-sc-parent g) s) 1))
                   (arrive (aref (scfg-sc-arrive g) s)) (beyond (aref (scfg-sc-beyond g) s))
                   (tv (xl-load x (xl-flag x)))
                   (go (isa.spirv::spv-id m)) (pending (isa.spirv::spv-id m))
                   (here (isa.spirv::sps-u32 sh (+ parent 1)))
                   (zero (isa.spirv::sps-u32 sh 0)))
              (declare (type u32 parent tv go pending here zero) (type u8 arrive beyond))
              (isa.spirv::sps-if sh (isa.spirv:spv-op m OpINotEqual tb :new tv zero) pending go go)
              (isa.spirv::sps-label sh pending)
              (cond ((= (aref (scfg-sc-loop g) parent) 0)
                     (cond ((and (= arrive 1) (= beyond 1))
                            (xl-store x (xl-flag x)
                                      (xl-select x (isa.spirv:spv-op m OpIEqual tb :new tv here) zero tv)))
                           ((= arrive 1) (xl-store x (xl-flag x) zero)))
                     (xl-break x parent))
                    ((and (= arrive 1) (= beyond 1))
                     (let ((again (isa.spirv::spv-id m)) (out (isa.spirv::spv-id m)) (merge (isa.spirv::spv-id m)))
                       (isa.spirv::sps-if sh (isa.spirv:spv-op m OpIEqual tb :new tv here) again out merge)
                       (isa.spirv::sps-label sh again)
                       (xl-store x (xl-flag x) zero)
                       (isa.spirv::sps-branch sh (aref (xl-lab x) (+ (* 4 parent) 2)))
                       (isa.spirv::sps-label sh out)
                       (xl-break x parent)
                       (isa.spirv::sps-label sh merge)
                       (xl-unreachable x)))
                    ((= arrive 1)
                     (xl-store x (xl-flag x) zero)
                     (isa.spirv::sps-branch sh (aref (xl-lab x) (+ (* 4 parent) 2))))
                    (t (xl-break x parent)))
              (isa.spirv::sps-label sh go)
              nil))

          (defun xl-sel-close (x)
            "the open selection's end: to its merge from an arm still open"
            (declare (type xl-xl x))
            (let ((top (- (xl-nsel x) 1)) (sh (xl-sh x)))
              (declare (type u32 top))
              (when (= (isa.spirv::sps-closed sh) 0)
                (setf (aref (xl-s-used x) top) 1)
                (isa.spirv::sps-branch sh (aref (xl-s-merge x) top)))
              nil))

          (defun xl-switch (x n)
            "the OpSwitch on XL-SEL for the switch token before, a literal for each
             target of the BRX that ends the last body, its case's label"
            (declare (type xl-xl x) (type u32 n))
            (let* ((g (xl-g x)) (sh (xl-sh x)) (m (isa.spirv::sps-m sh)) (top (- (xl-nsel x) 1))
                   (e (aref (xl-b-end x) (xl-lastb x))) (first (aref (xl-i-vals x) e))
                   (at (isa.spirv::spv-open m :code OpSwitch)))
              (declare (type u32 top e first at))
              (isa.spirv::spv-put m :code (xl-sel x))
              (isa.spirv::spv-put m :code (aref (xl-s-alt x) top))
              (dotimes (k (+ (aref (xl-i-nvals x) e) (if (= (aref (xl-i-c x) e) 1) 0 1)))
                (let* ((in (< k (aref (xl-i-nvals x) e)))
                       (addr (if in (aref (xl-vals x) (+ first k)) (wrap 32 (* (+ e 1) ,bytes))))
                       (rv (if in (aref (xl-rvals x) (+ first k)) (xl-other x e)))
                       (b (aref (xl-i-block x) (xl-index addr n)))
                       (label 0))
                  (declare (type u32 addr rv b label))
                  ;; the case of B: its token, among this switch's
                  (dotimes (j (aref (xl-s-ntok x) top))
                    (let ((tk (+ (aref (xl-s-tok x) top) j)))
                      (declare (type u32 tk))
                      (when (and (= (aref (scfg-tok-kind g) tk) +sct-case+) (= (aref (scfg-tok-b g) tk) b)
                                 (= label 0))
                        (setq label (+ (aref (xl-s-case x) top) (aref (scfg-tok-a g) tk))))))
                  (when (= label 0) (xl-fail x ,+spvxl-why-flow+))
                  (isa.spirv::spv-put m :code rv)
                  (isa.spirv::spv-put m :code label)))
              (isa.spirv::spv-close m :code at)
              (setf (isa.spirv::sps-closed sh) 1)
              nil))

          (defun xl-struct-emit (x n)
            "the graph's tokens as SPIR-V constructs (see the header)"
            (declare (type xl-xl x) (type u32 n))
            (let* ((g (xl-g x)) (sh (xl-sh x)) (m (isa.spirv::sps-m sh)) (k 0) (nt (scfg-ntokens g)))
              (declare (type u32 k nt))
              (setf (xl-nsel x) 0)
              (when (= (scfg-uses-flag g) 1) (setf (xl-flag x) (xl-var x)))
              (loop
                (when (or (>= k nt) (/= (xl-why x) 0)) (return))
                (let ((kind (aref (scfg-tok-kind g) k)) (a (aref (scfg-tok-a g) k)) (b (aref (scfg-tok-b g) k)))
                  (declare (type u8 kind) (type u32 a b))
                  (setq k (+ k 1))
                  (cond
                    ((= kind +sct-body+) (xl-ensure-open x) (setf (xl-lastb x) a) (xl-emit-block x a n))
                    ((= kind +sct-returned+) nil)
                    ((= kind +sct-end+) (xl-ensure-open x) (xl-return x))
                    ((or (= kind +sct-open-block+) (= kind +sct-open-loop+))
                     (dotimes (j 4) (setf (aref (xl-lab x) (+ (* 4 a) j)) (isa.spirv::spv-id m)))
                     (setf (aref (xl-used x) a) 0)
                     (when (= (isa.spirv::sps-closed sh) 0) (isa.spirv::sps-branch sh (aref (xl-lab x) (* 4 a))))
                     (isa.spirv::sps-label sh (aref (xl-lab x) (* 4 a)))
                     (isa.spirv:spv-op m OpLoopMerge (aref (xl-lab x) (+ (* 4 a) 3)) (aref (xl-lab x) (+ (* 4 a) 2)) 'None)
                     (isa.spirv::sps-branch sh (aref (xl-lab x) (+ (* 4 a) 1)))
                     (isa.spirv::sps-label sh (aref (xl-lab x) (+ (* 4 a) 1))))
                    ((= kind +sct-close+)
                     (when (= (isa.spirv::sps-closed sh) 0) (xl-break x a))
                     ;; a block scope's continue target is never reached: the loop it would repeat runs once
                     (isa.spirv::sps-label sh (aref (xl-lab x) (+ (* 4 a) 2)))
                     (isa.spirv::sps-branch sh (aref (xl-lab x) (* 4 a)))
                     (isa.spirv::sps-label sh (aref (xl-lab x) (+ (* 4 a) 3)))
                     (cond ((= (aref (xl-used x) a) 0) (xl-unreachable x))
                           ((= (aref (scfg-sc-check g) a) 1) (xl-pending x a))
                           (t nil)))
                    ((or (= kind +sct-if+) (= kind +sct-switch+))
                     (xl-ensure-open x)
                     (when (>= (xl-nsel x) +scfg-nesting+) (xl-fail x ,+spvxl-why-room+))
                     (when (= (xl-why x) 0)
                       (let ((top (xl-nsel x)))
                         (declare (type u32 top))
                         (setf (xl-nsel x) (+ top 1)
                               (aref (xl-s-merge x) top) (isa.spirv::spv-id m)
                               (aref (xl-s-alt x) top) (isa.spirv::spv-id m)
                               (aref (xl-s-used x) top) 0)
                         (if (= kind +sct-if+)
                             (let ((then (isa.spirv::spv-id m)))
                               (isa.spirv::sps-if sh (xl-cnd x) then (aref (xl-s-alt x) top) (aref (xl-s-merge x) top))
                               (isa.spirv::sps-label sh then))
                             ;; the cases' labels from the next id; the tokens up to the switch's end
                             (let ((depth 0) (j k) (stop 0))
                               (declare (type u32 depth j) (type u1 stop))
                               (setf (aref (xl-s-case x) top) (isa.spirv::spv-id m))
                               (loop for c from 1 below a do (isa.spirv::spv-id m))
                               (loop
                                 (when (or (= stop 1) (>= j nt)) (return))
                                 (let ((kd (aref (scfg-tok-kind g) j)))
                                   (cond ((= kd +sct-switch+) (setq depth (+ depth 1)))
                                         ((and (= kd +sct-endswitch+) (= depth 0)) (setq stop 1))
                                         ((= kd +sct-endswitch+) (setq depth (- depth 1)))
                                         (t nil)))
                                 (when (= stop 0) (setq j (+ j 1))))
                               (setf (aref (xl-s-tok x) top) k (aref (xl-s-ntok x) top) (- j k))
                               (isa.spirv:spv-op m OpSelectionMerge (aref (xl-s-merge x) top) 'None)
                               (xl-switch x n))))))
                    ((or (= kind +sct-else+) (= kind +sct-case+) (= kind +sct-default+))
                     (let ((top (- (xl-nsel x) 1)))
                       (declare (type u32 top))
                       (xl-sel-close x)
                       (isa.spirv::sps-label sh (if (= kind +sct-case+)
                                                    (+ (aref (xl-s-case x) top) a)
                                                    (aref (xl-s-alt x) top)))))
                    ((or (= kind +sct-endif+) (= kind +sct-endswitch+))
                     (let ((top (- (xl-nsel x) 1)))
                       (declare (type u32 top))
                       (xl-sel-close x)
                       (isa.spirv::sps-label sh (aref (xl-s-merge x) top))
                       (when (= (aref (xl-s-used x) top) 0) (xl-unreachable x))
                       (setf (xl-nsel x) top)))
                    ((= kind +sct-break+)
                     (xl-ensure-open x)
                     (unless (= b 0) (xl-store x (xl-flag x) (isa.spirv::sps-u32 sh b)))
                     (xl-break x a))
                    ((= kind +sct-continue+)
                     (xl-ensure-open x)
                     (isa.spirv::sps-branch sh (aref (xl-lab x) (+ (* 4 a) 2))))
                    (t nil))))
              nil))

          ;; ---- the fallback: a loop around a switch on the block's number ----

          (defun xl-fallback-next (x b n)
            "the id of the number of the block after B (its code written)"
            (declare (type xl-xl x) (type u32 b n))
            (let* ((sh (xl-sh x)) (m (isa.spirv::sps-m sh)) (e (aref (xl-b-end x) b)) (tm (aref (xl-i-term x) e))
                   (next (if (< (+ e 1) n) (aref (xl-i-block x) (+ e 1)) 0)))
              (declare (type u32 e next) (type u8 tm))
              (cond ((= tm ,+xlt-none+) (isa.spirv::sps-u32 sh next))
                    ((= tm ,+xlt-goto+) (isa.spirv::sps-u32 sh (aref (xl-i-block x) (aref (xl-i-a x) e))))
                    ((= tm ,+xlt-cond+)
                     (xl-select x (xl-cnd x) (isa.spirv::sps-u32 sh (aref (xl-i-block x) (aref (xl-i-a x) e)))
                                (isa.spirv::sps-u32 sh next)))
                    ((= tm ,+xlt-cexit+)
                     (xl-select x (xl-cnd x) (isa.spirv::sps-u32 sh (xl-exitb x)) (isa.spirv::sps-u32 sh next)))
                    ((= tm ,+xlt-pop+)
                     (xl-dyn-pop x (if (= (aref (xl-i-c x) e) 1) 0 (xl-cnd x)) (aref (xl-i-a x) e) next))
                    ((= tm ,+xlt-switch+)
                     ;; the block of the value that the selector equals; the last, where none does
                     (let ((first (aref (xl-i-vals x) e)) (out (isa.spirv::sps-u32 sh next)))
                       (declare (type u32 first out))
                       (dotimes (k (aref (xl-i-nvals x) e))
                         (let ((addr (aref (xl-vals x) (+ first k))) (rv (aref (xl-rvals x) (+ first k))))
                           (declare (type u32 addr rv))
                           (setq out (xl-select x (isa.spirv:spv-op m OpIEqual (isa.spirv::sps-t-bool sh) :new (xl-sel x)
                                                                    (isa.spirv::sps-u32 sh rv))
                                                (isa.spirv::sps-u32 sh (aref (xl-i-block x) (xl-index addr n)))
                                                out))))
                       out))
                    (t (isa.spirv::sps-u32 sh (xl-exitb x))))))

          (defun xl-fallback-emit (x n)
            "the blocks as cases of a switch on a Private block number, in a loop (see the header)"
            (declare (type xl-xl x) (type u32 n))
            (let* ((sh (xl-sh x)) (m (isa.spirv::sps-m sh))
                   (header (isa.spirv::spv-id m)) (body (isa.spirv::spv-id m)) (cont (isa.spirv::spv-id m))
                   (merge (isa.spirv::spv-id m)) (smerge (isa.spirv::spv-id m)) (base (isa.spirv::spv-id m)))
              (declare (type u32 header body cont merge smerge base))
              (dotimes (b (- (xl-nblocks x) 1)) (isa.spirv::spv-id m))
              (setf (xl-blk x) (xl-var x))
              (when (= (xl-dynamic x) 1) (setf (xl-depth x) (xl-var x)))
              (isa.spirv::sps-branch sh header)
              (isa.spirv::sps-label sh header)
              (isa.spirv:spv-op m OpLoopMerge merge cont 'None)
              (isa.spirv::sps-branch sh body)
              (isa.spirv::sps-label sh body)
              (let ((v (xl-load x (xl-blk x))))
                (isa.spirv:spv-op m OpSelectionMerge smerge 'None)
                (let ((at (isa.spirv::spv-open m :code OpSwitch)))
                  (isa.spirv::spv-put m :code v)
                  (isa.spirv::spv-put m :code smerge)
                  (dotimes (b (xl-nblocks x))
                    (isa.spirv::spv-put m :code b)
                    (isa.spirv::spv-put m :code (+ base b)))
                  (isa.spirv::spv-close m :code at)))
              (dotimes (b (xl-nblocks x))
                (when (= (xl-why x) 0)
                  (isa.spirv::sps-label sh (+ base b))
                  (xl-emit-block x b n)
                  (when (= (isa.spirv::sps-closed sh) 0)
                    (xl-store x (xl-blk x) (xl-fallback-next x b n))
                    (isa.spirv::sps-branch sh smerge))))
              (isa.spirv::sps-label sh smerge)
              (isa.spirv::sps-branch sh cont)
              (isa.spirv::sps-label sh cont)
              (isa.spirv::sps-branch sh header)
              (isa.spirv::sps-label sh merge)
              (xl-unreachable x)
              nil))

          (defun xl-flow (x n entry)
            "words ENTRY .. N - 1 into the body function: the walk, the blocks, then
             the structure or the fallback (see the header)"
            (declare (type xl-xl x) (type u32 n entry))
            (setf (xl-dynamic x) 0 (xl-fallback x) 0 (xl-flag x) 0 (xl-blk x) 0 (xl-depth x) 0 (xl-cnd x) 0 (xl-sel x) 0)
            (dotimes (k ,(max size 1)) (setf (aref (xl-dkind x) k) 0 (aref (xl-dtarget x) k) 0))
            (xl-discover x n entry)
            (when (and (= (xl-why x) 0) (= (xl-restart x) 1))
              (setf (xl-dynamic x) 1)
              (xl-discover x n entry))
            (when (= (xl-why x) 0) (xl-blocks x n entry))
            (when (= (xl-why x) 0)
              (if (and (= (xl-dynamic x) 0) (= (scfg-structure (xl-g x)) 1))
                  (xl-struct-emit x n)
                  (progn (setf (xl-fallback x) (if (= (xl-dynamic x) 1) ,+xlf-dynamic+ (scfg-why (xl-g x)))
                               (xl-nfallback x) (+ (xl-nfallback x) 1))
                         (xl-fallback-emit x n))))
            nil))))
         flow)))))
