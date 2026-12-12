;;;; glue.lisp - the recompiler's glue as goals in the core vocabulary, covered and proved on a host's own tiles.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A recompiler's host layer (src/rec/emitx86.lisp, emita64.lisp) writes, besides the plans of guest
;;;; instructions, a small set of operations of its own: a state word loaded from or stored to the context
;;;; plus a displacement, a constant put in a register, an immediate added, a comparison as 0 or 1, a 128-bit
;;;; value loaded, stored or moved between register files, and the control flow of a block (a jump, a call, a
;;;; return, a register saved and restored). Each is written here once, for every host, as a goal: what it
;;;; computes in the core vocabulary, over the free operands a goal names. GLUE-COVER covers a goal on a host
;;;; table's own tiles (tile.lisp, COVER), as a guest instruction is covered, and GLUE-PROVE proves the plan
;;;; equal to the goal (prove.lisp, PROVE-SAME, PROVE-STORE-SAME). The result is a table per host: the plan of
;;;; each goal, or why there is none. The A64 emitter takes proved scalar forms
;;;; from its description (docs/rec.md, "The host layer").
;;;;
;;;; A goal is (NAME KIND EXPR FIELDS DOC):
;;;;   KIND    the cover's kind of the result: :i64 a general register, :v128 a 128-bit register, :effect a
;;;;           store; :control the block's control flow, which no tile has a kind for (below)
;;;;   EXPR    a function of the host's word width W -> the goal's expression. Its free operands are general
;;;;           registers (:reg a) (a value the emitter keeps in a host register) and FIELDS
;;;;   FIELDS  a function of W -> ((symbol . width) ...): the immediates, known when the code is written. A
;;;;           context displacement D is an offset into the state, below 2^31 (emitx86.lisp's disp32 holds it
;;;;           as a positive signed value)
;;;; Memory is the host's own, little-endian (MEM-READ, MEM-WRITE). Where the host table declares :memory,
;;;; HOST-MEMORY-MODEL writes it as the table's accesses: in its wide space when it has one and its words
;;;; are wider than its flat memory's addresses (x86-64's [base + disp32]), else its flat memory (IA-32's,
;;;; whose addresses wrap at 32 bits as the host's do). A DEFINSN host's tiles read memory as its ISA does,
;;;; the goal's own spelling.
;;;;
;;;; :control goals are listed and refused with their reason: a tile's result is a value or a store
;;;; (tile.lisp), and a jump, a call or a return is neither. Their place is the host's DEFCONTROL and ABI,
;;;; not the cover (the next step of the series).

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(*glue-goals* glue-cover glue-prove glue-table proved-glue-plan proved-glue-form))

  (defparameter *glue-goals*
    (list
     (list :load :i64 (lambda (w) `(mem-read ,w (+ (:reg base) d) :le))
           (lambda (w) (declare (ignore w)) '((d . 31)))
           "a state word at context + d into a register")
     (list :load32 :i64 (lambda (w) (declare (ignore w)) `(mem-read 32 (+ (:reg base) d) :le))
           (lambda (w) (declare (ignore w)) '((d . 31)))
           "a 32-bit state field at context + d, zero-extended")
     (list :store :effect (lambda (w) `(mem-write ,w (+ (:reg base) d) (:reg v) :le))
           (lambda (w) (declare (ignore w)) '((d . 31)))
           "a register into the state word at context + d")
     (list :store32 :effect (lambda (w) (declare (ignore w)) `(mem-write 32 (+ (:reg base) d) (wrap 32 (:reg v)) :le))
           (lambda (w) (declare (ignore w)) '((d . 31)))
           "a register's low 32 bits into the state field at context + d")
     (list :const :i64 (lambda (w) (declare (ignore w)) 'imm)
           (lambda (w) (list (cons 'imm w)))
           "a word constant into a register")
     (list :add-imm :i64 (lambda (w) `(wrap ,w (+ (:reg a) (sext 32 imm))))
           (lambda (w) (declare (ignore w)) '((imm . 32)))
           "a 32-bit signed immediate added to a register")
     (list :move :i64 (lambda (w) (declare (ignore w)) '(:reg a))
           (lambda (w) (declare (ignore w)) nil)
           "a register copied (the allocator's: a leaf)")
     (list :eq :i64 (lambda (w) (declare (ignore w)) '(b2i (= (:reg a) (:reg b))))
           (lambda (w) (declare (ignore w)) nil)
           "1 when two registers are equal, else 0 (a flag into a register)")
     (list :ltu :i64 (lambda (w) (declare (ignore w)) '(b2i (< (:reg a) (:reg b))))
           (lambda (w) (declare (ignore w)) nil)
           "1 when a register is below another, unsigned")
     (list :lt :i64 (lambda (w) `(b2i (< (sext ,w (:reg a)) (sext ,w (:reg b)))))
           (lambda (w) (declare (ignore w)) nil)
           "1 when a register is less than another, signed")
     (list :v128-load :v128 (lambda (w) (declare (ignore w)) '(mem-read 128 (+ (:reg base) d) :le))
           (lambda (w) (declare (ignore w)) '((d . 31)))
           "a 128-bit state value at context + d into a vector register")
     (list :v128-store :effect (lambda (w) (declare (ignore w)) '(mem-write 128 (+ (:reg base) d) (:rf v128 v) :le))
           (lambda (w) (declare (ignore w)) '((d . 31)))
           "a vector register into the 128-bit state value at context + d")
     (list :gpr-to-v128 :v128 (lambda (w) (declare (ignore w)) '(:reg a))
           (lambda (w) (declare (ignore w)) nil)
           "a register into a vector register's low bits, the rest 0")
     (list :jump :control nil nil "a jump to a place in the block or another block (rel32)")
     (list :patchable-jump :control nil nil "a jump whose target is written again later (a link)")
     (list :compare-branch :control nil nil "a jump taken when two registers compare so")
     (list :call :control nil nil "a call of a runtime entry, by the ABI")
     (list :return :control nil nil "the block's return to its caller")
     (list :save-restore :control nil nil "a callee-saved register kept on the stack and taken back"))
    "the recompiler's glue as goals (header)")

  (defun glue-goal-expr (goal w host)
    "GOAL's expression on HOST (a table) whose word is W bits, its memory the table's"
    (let ((e (funcall (third goal) w)) (m (getf host :memory)))
      (cond ((null m) e)
            ;; the context is in the host's wide space where it has one and its words are wider than its flat
            ;; memory's addresses (x86-64: [base + disp32], 64-bit addresses); else in its flat memory, whose
            ;; addresses wrap as the host's own (IA-32: at 32 bits)
            ((and (getf m :space-read) (> w (or (getf m :address-width) 32)))
             (host-memory-model (sublis '((mem-read . wmem-read) (mem-write . wmem-write)) e) host))
            (t (host-memory-model e host)))))

  (defun glue-cover (goal w host)
    "-> cost and plan of GOAL on HOST (a table, its words W bits), or nil and the reason"
    (cond
      ((eq (second goal) :control)
       (values nil nil "control flow: a tile's result is a value or a store, not a jump"))
      ((and (glue-memory-p goal) (getf host :memory) (not (getf (getf host :memory) :space-read))
            (< (getf (getf host :memory) :address-width) w))
       (values nil nil (format nil "the table's memory is the guest's (~D-bit addresses), the context's has no model"
                               (getf (getf host :memory) :address-width))))
      (t
        (let ((e (glue-goal-expr goal w host))
              (fields (funcall (fourth goal) w)))
          (with-isel-host (host)
            (let ((*field-widths* fields)
                  (*uwidth-leaf* (lambda (x) (cond ((and (consp x) (eq (car x) :reg)) w)
                                                   ((symbolp x) (cdr (assoc x fields)))
                                                   (t nil)))))
              (multiple-value-bind (c p) (cover e (second goal) fields (make-hash-table :test 'equal))
                (if c (values c p nil) (values nil nil "no cover on the host's tiles")))))))))

  (defun glue-memory-p (goal)
    "does GOAL read or write memory"
    (mentions-p (funcall (third goal) 64) '(mem-read mem-write)))

  (defun glue-prove (goal w host plan)
    "the proof of PLAN against GOAL on HOST: (:proved) or why not"
    (let* ((e (glue-goal-expr goal w host))
           (fields (funcall (fourth goal) w))
           (tiles (funcall (host-entry host :tiles)))
           (b (plan-expr plan (append tiles (funcall (host-entry host :search-tiles (lambda () nil))))
                         (host-entry host :operand (lambda (k x) (declare (ignore k)) x)))))
      (if (eq (second goal) :effect)
          (prove-store-same e b :fields fields :reg-width w :isa nil)
          (prove-same e b :fields fields :reg-width w :isa nil))))

  (defun glue-goal-at (name w width &optional bindings fields)
    "glue goal NAME for WIDTH-bit values in W-bit registers, as a goal (header): BINDINGS substituted in its
     expression, FIELDS in place of its own"
    (let* ((base (or (assoc name *glue-goals*) (error "unknown glue goal ~S" name)))
           (expr (sublis bindings (funcall (third base) width)))
           (args (or fields (funcall (fourth base) width))))
      ;; Word comparisons on a wider host ignore the high bits of both operands; a store narrower than the
      ;; word writes the low bits of its register.
      (when (and (< width w) (member name '(:eq :ltu)))
        (dolist (r '((:reg a) (:reg b)))
          (setq expr (subst `(wrap ,width ,r) r expr :test #'equal))))
      (when (and (< width w) (eq name :store))
        (setq expr (subst `(wrap ,width (:reg v)) '(:reg v) expr :test #'equal)))
      (list name (second base) (lambda (bits) (declare (ignore bits)) expr)
            (lambda (bits) (declare (ignore bits)) args))))

  (defun proved-glue-plan (name host w &key (width w) fields operands kinds body bindings)
    "cover NAME for WIDTH-bit values in W-bit registers. With OPERANDS already placed, match one form
     with those operand kinds and BODY. In both cases prove the plan against the goal before use."
    (let* ((goal (glue-goal-at name w width bindings fields))
           (plan
             (if operands
                 (let ((tile (find-if
                              (lambda (tl)
                                (and (eq (getf tl :rkind) (second goal))
                                     (equal kinds (getf tl :okinds))
                                     (equal body (sublis (mapcar #'cons (getf tl :params) operands) (getf tl :body)))))
                              (funcall (host-entry host :tiles)))))
                   (unless tile (error "no glue form for ~S with ~S" body kinds))
                   `(:op ,(getf tile :op) ,(second goal) ,kinds ,@(mapcar (lambda (x) (list :leaf x)) operands)))
                 (multiple-value-bind (cost p why) (glue-cover goal w host)
                   (declare (ignore cost))
                   (or p (error "glue ~S: ~A" name why))))))
      (let ((proof (glue-prove goal w host plan)))
        (unless (eq (first proof) :proved) (error "glue ~S: ~S for ~S" name proof plan)))
      plan))

  (defun glue-tile-match (pattern e params binds)
    "BINDS extended so that PATTERN, a tile's body whose PARAMS are its variables, is E; :fail where it is not"
    (cond ((eq binds :fail) :fail)
          ((and (symbolp pattern) (member pattern params))
           (let ((b (assoc pattern binds)))
             (cond ((null b) (acons pattern e binds))
                   ((equal (cdr b) e) binds)
                   (t :fail))))
          ((atom pattern) (if (equal pattern e) binds :fail))
          ((or (atom e) (/= (length pattern) (length e))) :fail)
          (t (let ((b binds))
               (loop for p in pattern for x in e do (setq b (glue-tile-match p x params b)))
               b))))

  (defun glue-placed-plan (goal w host)
    "the plan of one tile of HOST whose body is GOAL's expression with each of its operands one of the goal's
     own (a register, an immediate, an address the emitter places in the form's memory operand): the
     first such tile, in the table's order; nil when none"
    (let ((e (glue-goal-expr goal w host)))
      (dolist (tl (funcall (host-entry host :tiles)) nil)
        (when (eq (getf tl :rkind) (second goal))
          (let ((b (glue-tile-match (getf tl :body) e (getf tl :params) nil)))
            ;; an operand the emitter places is a register, an immediate or an address: never an access itself
            (unless (or (eq b :fail) (/= (length b) (length (getf tl :params)))
                        (some (lambda (x) (mentions-p (cdr x) '(le-mem le-store x86-smem x86-sstore wmem-read wmem-write
                                                                mem-read mem-write)))
                              b))
              (return `(:op ,(getf tl :op) ,(second goal) ,(getf tl :okinds)
                            ,@(mapcar (lambda (p) (list :leaf (cdr (assoc p b)))) (getf tl :params))))))))))

  (defun proved-glue-form (name host w &key (width w))
    "the one form that does glue goal NAME for WIDTH-bit values on HOST (its words W bits): the plan of its cover
     when that is one form over the goal's own operands, else the one tile whose body is the goal with operands
     the emitter places (GLUE-PLACED-PLAN); proved against the goal (GLUE-PROVE) -> the plan"
    (let* ((goal (glue-goal-at name w width))
           (cover (multiple-value-bind (c p) (glue-cover goal w host) (declare (ignore c)) p))
           (plan (if (and (consp cover) (eq (car cover) :op) (every (lambda (c) (eq (car c) :leaf)) (cddddr cover)))
                     cover
                     (glue-placed-plan goal w host))))
      (unless plan (error "glue ~S at ~D bits: no form of the host is the goal" name width))
      (let ((proof (glue-prove goal w host plan)))
        (unless (eq (first proof) :proved) (error "glue ~S: ~S for ~S" name proof plan)))
      plan))

  (defun glue-table (title host w)
    "print HOST's glue table (a table, its words W bits): each goal's plan and proof, or why it has none"
    (let ((*print-pretty* nil) (covered 0) (proved 0))
      (format t "~A: the glue on ~D-bit words~%" title w)
      (dolist (g *glue-goals*)
        (multiple-value-bind (c p why) (glue-cover g w host)
          (if p
              (let ((r (glue-prove g w host p)))
                (incf covered)
                (when (eq (car r) :proved) (incf proved))
                (format t "  ~(~A~) cost ~D ~(~A~) ~S~%" (first g) c (car r) p))
              (format t "  ~(~A~) none: ~A~%" (first g) why))))
      (format t "~A: ~D of ~D goals covered, ~D proved~%" title covered (length *glue-goals*) proved))))
