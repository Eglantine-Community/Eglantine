;;;; i386.lisp - the IA-32 host layer: the build model's i386 forms as tiles, priced by its cost model, for every guest.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The tiles of src/isa/i386, made as x86.lisp makes x86-64's (its header:
;;;; :op, :rkind, :params, :okinds, :body; the memory variant (:mem name),
;;;; the flags pair (:cc producer consumer)), with what host-x86.lisp shares
;;;; between the two. What is IA-32's own:
;;;;
;;;;  - the forms are the build model's (XSPE_I386_MODELS): a form the model
;;;;    has not (CMOVcc on the i486, src/isa/i386/model.lisp) is no tile, so
;;;;    no plan names it; and the price of a form is the build's cost model's
;;;;    (src/isa/i386/cost: intel486, p5 or p6, *COST-CPU*), so each model's
;;;;    plans are the cheapest on that CPU;
;;;;  - a register is 32 bits, a write of 32 bits the whole register: a
;;;;    register operand is (wrap 32 x), a result (wrap 32 v). The GPR kind
;;;;    keeps the matcher's name, :i64 (tile.lisp: "a GPR");
;;;;  - a shift by CL names its count register: the tile's :fixed is ((param
;;;;    . register number)), the register the emitter must put it in (1, ECX);
;;;;  - memory: little-endian, (le-mem w off) and (le-store w off v) at
;;;;    membase + off (host.lisp), where OFF is the 32-bit offset of the
;;;;    core's host map (src/core/mem.lisp, HOST-EA). The map is in the
;;;;    guest's semantics already: a build with (:xor k) reads (mem-read n
;;;;    (logxor a k)), and the cover finds the XOR before the access like any
;;;;    other operation; :flat and :r4o28 are (wrap 32 a) for a 32-bit guest.
;;;;    A guest's declared secondary space (the SPU's local store) is
;;;;    (x86-smem w a space) and (x86-sstore w a v space), the :smem tiles
;;;;    (host-x86.lisp, X86-SMEM-TILE), as on x86-64.
;;;;
;;;;  - a result in an implicit register: MUL's and IMUL's (r/m32) EDX, the
;;;;    high half of the product, as x86.lisp's (:out form result);
;;;;
;;;;  - MMX (a model with :mmx): an mm operand is of the kind :mm64, 64 bits
;;;;    in a register that is the low half of an x87 register (the
;;;;    description's view MM of ST: I386-KIND-STORAGE gives each kind's
;;;;    storage, so the x87's and MMX's values are known to be one place).
;;;;    The MMX forms' tiles are search tiles (:search-tiles, I386-ALL-TILES):
;;;;    the recompiler emits no MMX yet, so no plan it takes holds one. An MMX
;;;;    form's own effects on the x87's state (#MF when an exception is
;;;;    pending, TOP 0 and every tag valid: src/isa/i386/mmx.lisp) are the
;;;;    switch to MMX of that one storage, not its result: the tile is its
;;;;    result, and :storage (st) says what it holds.
;;;;
;;;;  - carry pairs and double-width shifts: derived generically from DEFX86
;;;;    semantics in carrysh.lisp ((:cf ...), (:cfout ...), (:ofout ...),
;;;;    (:cfout1 ...), (:ofout1 ...), SHLD/SHRD) and exposed via :search-tiles
;;;;    (I386-SEARCH-TILES).

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(i386-tiles i386-all-tiles i386-search-tiles i386-tile-of i386-plan-forms i386-cost i386-plan-cost i386-plan-mca
            i386-model-mca *i386-mca-enabled* i386-kind-storage i386-plan-storage))

  (defparameter *i386-implicit-gprs* '("EAX" "ECX" "EDX" "EBX" "ESP" "EBP" "ESI" "EDI")
    "the registers a form may read or write without naming them as operands")

  (defun i386-implicit-gpr-p (x)
    (and (symbolp x) (member (symbol-name x) *i386-implicit-gprs* :test #'string=)))

  (defun i386-operand-kind (o)
    "o = (name role class width access . options): :i64 for a register (an
     8- or 16-bit one reads the low bits of its 32-bit register; a :fixed
     one, CL, too), :mm64 for an MMX register, (:imm width :sext/:zext) for
     an immediate, nil for anything else"
    (destructuring-bind (name role class width access &rest opts) o
      (declare (ignore name access))
      (cond ((and (eq class 'isa.x86::gpr) (member width '(8 16 32)) (member role '(:reg :rm :opreg :fixed))) :i64)
            ((and (eq class 'isa.x86::mm) (eql width 64) (member role '(:reg :rm))) :mm64)
            ((and (eq class 'isa.x86::imm) (<= width 32))
             (list :imm width (if (member :sext opts) :sext :zext)))
            (t nil))))

  (defun i386-form-usable-p (f)
    "is form F one the build's model runs and its cost model prices?"
    (and (isa.i386::i386-form-in-model-p f) (isa.i386::i386-form-class f) t))

  (defparameter *i386-kind-files* '((:i64 . "GPR") (:mm64 . "MM"))
    "the register file of src/isa/i386's state (DEFREGS) a value of each register kind is held in")

  (defun i386-kind-storage (kind)
    "the names of the register files with storage that a value of KIND is held in: a view's
     are the files it names (CORE:RF-STORAGE-BITS), so :mm64's is the x87's ST"
    (let ((name (cdr (assoc kind *i386-kind-files*))))
      (unless name (error "~S is no register kind of the IA-32 host (~S)" kind (mapcar #'car *i386-kind-files*)))
      (let ((f (regs-file 'isa.i386::i386 (intern name :isa.i386))))
        (remove-duplicates (mapcar (lambda (b) (rf-name (first b))) (rf-storage-bits 'isa.i386::i386 f))))))

  (defun i386-plan-storage (plan)
    "the register files with storage PLAN's values are held in (I386-KIND-STORAGE of each
     form's result and operand kinds)"
    (let ((out nil))
      (labels ((walk (p kind)
                 (when (and p (assoc kind *i386-kind-files*))
                   (dolist (n (i386-kind-storage kind)) (pushnew n out)))
                 (cond ((or (null p) (eq (car p) :leaf)))
                       ((eq (car p) :static) (walk (third p) kind) (walk (fourth p) kind))
                       (t (loop for c in (cddddr p) for k in (fourth p) do (walk c k))))))
        (walk plan (if (eq (car plan) :op) (third plan) :i64)))
      (sort out #'string< :key #'symbol-name)))

  (defun i386-form-body (f)
    "form F's semantics as isel reads them (CANON, src/isa/i386 in scope): the description's own macros
     expanded (the MMX forms' MMX-LANES, MMX-ENTER), the core vocabulary kept"
    (let ((*isa-context* 'isa.i386::i386)) (mapcar #'canon (isa.x86:x86f-body f))))

  (defun i386-tile-variant (f mem)
    "the tile of form F, its operand MEM (or nil) being memory (x86.lisp's
     X86-TILE-VARIANT, at 32 bits)"
    (let* ((ops (isa.x86:x86f-operands f))
           (outs (remove-if-not (lambda (o) (member (fifth o) '(:w :rw))) ops))
           (dest (car outs))
           (store (and mem (eq mem dest)))
           (regs (remove mem ops)))
      (when (and (null (isa.x86:x86f-unread f)) (not (isa.x86:x86f-float f))
                 (isa.x86:x86f-body f) (= (length outs) 1) (not (x86-weakly-ordered-p f))
                 (i386-form-usable-p f)
                 (if store
                     (eq (fifth dest) :w)
                     (or (and (eq (i386-operand-kind dest) :i64) (eql (fourth dest) 32) (not (eq (second dest) :fixed)))
                         (eq (i386-operand-kind dest) :mm64)))
                 (every #'i386-operand-kind regs)
                 (or mem (notany (lambda (o) (eq (third o) 'isa.x86::mem)) ops)))
        (multiple-value-bind (w env)
            (symexec (i386-form-body f)
                     (append
                      (mapcar (lambda (o)
                                (cons (first o)
                                      (if (and (eq o mem) (not store)) `(le-mem ,(x86-mem-width o) addr) (first o))))
                              ops)
                      (and mem (list (cons (isa.x86::x86-ea-name mem) 'addr)))))
          (let ((e (second (assoc (first dest) env))))
            ;; a destination the body leaves as it was is not a result, and a
            ;; form that writes a register it does not name would clobber it
            (when (or (eq e (first dest)) (some (lambda (p) (i386-implicit-gpr-p (car p))) w))
              (setq e nil))
            (when (and e (not (eq e :unknown)))
              ;; a narrower operand reads the low bits of its register
              (setq e (sublis (loop for o in regs
                                    when (and (eq (third o) 'isa.x86::gpr) (member (fourth o) '(8 16))
                                              (not (eq o dest)))
                                      collect (cons (first o) `(wrap ,(fourth o) ,(first o))))
                              e))
              (let ((*uwidth-leaf* (lambda (x)
                                     (let ((o (and (symbolp x) (find x ops :key #'first))))
                                       (and o (case (i386-operand-kind o) (:i64 32) (:mm64 64)))))))
                (setq e (if store
                            (let ((width (x86-mem-width mem)))
                              `(le-store ,width addr ,(simp `(wrap ,width ,e))))
                            (simp `(wrap ,(if (eq (i386-operand-kind dest) :mm64) 64 32) ,e))))
                (setq e (simp (narrow-masks (strip-operand-wraps e (mapcar #'first ops)))))))
            (when (and e (not (eq e :unknown)) (not (mentions-p e '(:unknown)))
                       (not (free-flags-p e))
                       (not (and store (mentions-p e (list (first mem))))))
              (let ((params (remove-if-not (lambda (o) (mentions-p e (list (first o)))) regs)))
                (list :op (if mem (list :mem (isa.x86:x86f-name f)) (isa.x86:x86f-name f))
                      :rkind (if store :effect (i386-operand-kind dest))
                      :params (append (mapcar #'first params) (and mem '(addr)))
                      :okinds (append (mapcar #'i386-operand-kind params) (and mem '(:i64)))
                      :fixed (loop for o in params
                                   when (eq (second o) :fixed) collect (cons (first o) (getf (nthcdr 5 o) :fixed)))
                      :mem (and mem (first mem))
                      :body e))))))))

  (defun i386-tile (f)
    "the tiles of form F: with registers, with its flat memory operand, and
     with a declared secondary space's (host-x86.lisp, X86-SMEM-TILE)"
    (let* ((m (find-if #'x86-mem-operand-p (isa.x86:x86f-operands f)))
           (mt (and m (i386-tile-variant f m))))
      (remove nil (list (i386-tile-variant f nil) mt (x86-smem-tile mt)))))

  ;; ---- flags as tile operands (x86.lisp's header) ----------------------------------

  (defun i386-only-flags-p (f)
    "does form F only set flags, from two register or immediate operands?"
    (and (null (isa.x86:x86f-unread f)) (isa.x86:x86f-body f) (not (isa.x86:x86f-float f))
         (notany (lambda (o) (member (fifth o) '(:w :rw))) (isa.x86:x86f-operands f))
         (= (length (isa.x86:x86f-operands f)) 2)
         (every (lambda (o) (and (i386-operand-kind o) (not (eq (second o) :fixed)))) (isa.x86:x86f-operands f))
         (i386-form-usable-p f)))

  (defun i386-cc-condition (f)
    "the condition (over flag symbols) under which consumer F (SETcc r/m8,
     CMOVcc r32, r/m32) sets 1 or moves; nil for other forms"
    (let* ((ops (isa.x86:x86f-operands f)) (dest (first ops)))
      (when (and (null (isa.x86:x86f-unread f)) (isa.x86:x86f-body f) (i386-form-usable-p f))
        (let ((class (isa.i386::i386-form-class f)))
          (when (or (and (eq class :setcc) (= (length ops) 1) (eql (fourth dest) 8))
                    (and (eq class :cmov) (= (length ops) 2) (eql (fourth dest) 32)))
            (multiple-value-bind (w env)
                (symexec (isa.x86:x86f-body f) (mapcar (lambda (o) (cons (first o) (first o))) ops))
              (declare (ignore w))
              (let ((v (second (assoc (first dest) env))))
                (and (consp v) (eq (car v) 'if) (= (length v) 4) (second v)))))))))

  (defun i386-cc-tiles ()
    "the producer/consumer tiles: SETcc's (b2i condition), then MOVZX r32,
     r/m8; CMOVcc's (if condition src dest)"
    (let ((producers (remove-if-not #'i386-only-flags-p (isa.i386::i386-form-list)))
          (consumers (loop for f in (isa.i386::i386-form-list)
                           for c = (i386-cc-condition f)
                           when c collect (cons f c)))
          (out nil))
      (dolist (p producers (nreverse out))
        (let* ((ops (isa.x86:x86f-operands p))
               (rename (list (cons (first (first ops)) 'pa) (cons (first (second ops)) 'pb))))
          (dolist (c consumers)
            (let ((canon (let ((*seed* (x86-cc-seed p (car c)))) (x86-cc-canon p (cdr c)))))
              (when canon
                (let* ((cond (sublis rename canon))
                       (setcc (= (length (isa.x86:x86f-operands (car c))) 1))
                       (*uwidth-leaf* (lambda (v) (and (member v '(pa pb src dest)) 32)))
                       (body (simp (if setcc `(b2i ,cond) `(wrap 32 (if ,cond src dest)))))
                       (pkinds (mapcar #'i386-operand-kind ops)))
                  (unless (find-if (lambda (tl) (and (eq (second (getf tl :op)) (isa.x86:x86f-name p))
                                                     (equal (getf tl :body) body)))
                                   out)
                    (push (list :op (list :cc (isa.x86:x86f-name p) (isa.x86:x86f-name (car c)))
                                :rkind :i64
                                :params (if setcc '(pa pb) '(pa pb src dest))
                                :okinds (if setcc pkinds (append pkinds '(:i64 :i64)))
                                :body body)
                          out))))))))))

  ;; ---- a result in an implicit register (x86.lisp's (:out form result)) --------------

  (defun i386-out-tiles ()
    "(:out form EDX) tiles: the high half of a one-operand MUL's or IMUL's
     product (EDX:EAX <- EAX * r/m32), its operands the register operand and
     EAX, from the form's body; the recompiler emits them (gen.lisp's
     GEN-STEPS)"
    (let ((out nil))
      (dolist (f (isa.i386::i386-form-list) (nreverse out))
        (let ((ops (isa.x86:x86f-operands f)))
          (when (and (null (isa.x86:x86f-unread f)) (isa.x86:x86f-body f) (not (isa.x86:x86f-float f))
                     (i386-form-usable-p f)
                     (member (symbol-name (isa.x86:x86f-name f)) '("MUL.R/M32" "IMUL.R/M32") :test #'string=)
                     (= (length ops) 1) (eq (i386-operand-kind (first ops)) :i64) (eql (fourth (first ops)) 32))
            (let* ((syms (let ((acc nil))
                           (labels ((walk (y) (cond ((symbolp y) (pushnew y acc)) ((consp y) (walk (car y)) (walk (cdr y))))))
                             (walk (isa.x86:x86f-body f)))
                           acc))
                   (eax (find "EAX" syms :key #'symbol-name :test #'string=))
                   (edx (find "EDX" syms :key #'symbol-name :test #'string=)))
              (when (and eax edx)
                (multiple-value-bind (w env)
                    (symexec (isa.x86:x86f-body f) (list (cons (first (first ops)) (first (first ops))) (cons eax eax)))
                  (declare (ignore env))
                  ;; an implicit register is among the body's writes
                  (let ((e (cdr (assoc edx w))))
                    (when (and e (not (eq e :unknown)) (not (mentions-p e '(:unknown))) (not (free-flags-p e)))
                      (let ((*uwidth-leaf* (lambda (x) (and (member x (list eax (first (first ops)))) 32))))
                        (push (list :op (list :out (isa.x86:x86f-name f) edx)
                                    :rkind :i64
                                    :params (list (first (first ops)) eax)
                                    :okinds '(:i64 :i64)
                                    :body (simp `(wrap 32 ,e)))
                              out))))))))))))

  (defvar *i386-all-tiles* nil "every tile of the build's model (recompiler + MMX), made once per process")
  (defvar *i386-search-tiles* nil "every tile of the build's model including derived carry/double-shift tiles")
  (defvar *i386-tiles* nil "the tiles of the build's model the recompiler emits")

  (defun i386-tile-kinds (tl) (cons (getf tl :rkind) (getf tl :okinds)))

  (defun i386-all-tiles ()
    "every tile of the build's model (recompiler + MMX)"
    (or *i386-all-tiles*
        (setq *i386-all-tiles* (append (mapcan #'i386-tile (isa.i386::i386-form-list)) (i386-cc-tiles)
                                       (i386-out-tiles)))))

  (defun i386-search-tiles ()
    "every tile of the build's model plus derived carry and double-shift tiles (:search-tiles)"
    (or *i386-search-tiles*
        (setq *i386-search-tiles* (append (i386-all-tiles) (x86-mode-carry-tiles :i386)
                                          (x86-dshift-tiles :i386)))))

  (defun i386-tiles ()
    "the tiles the recompiler emits: those with no MMX operand or result"
    (or *i386-tiles*
        (setq *i386-tiles* (remove-if (lambda (tl) (member :mm64 (i386-tile-kinds tl))) (i386-all-tiles)))))

  (defun i386-tile-of (op)
    "the tile named OP (a form name, (:mem name), (:cc producer consumer), ...), of every tile"
    (or (find op (i386-all-tiles) :key (lambda (x) (getf x :op)) :test #'equal)
        (find op (i386-search-tiles) :key (lambda (x) (getf x :op)) :test #'equal)))

  (defun i386-plan-forms (plan &optional (kind :i64))
    "the names of the forms PLAN's code holds (a value of KIND): a SETcc's
     MOVZX included, and a constant's MOV r32, imm32 (I386-LEAF-COST)"
    (cond ((null plan) nil)
          ((eq (car plan) :leaf)
           (and (eq kind :i64) (not (and (consp (second plan)) (eq (car (second plan)) :reg)))
                (list 'isa.i386::mov.r32.imm32)))
          ((eq (car plan) :static) (append (i386-plan-forms (third plan) kind) (i386-plan-forms (fourth plan) kind)))
          (t (let ((op (second plan)))
               (append (cond ((and (consp op) (eq (car op) :cc))
                              (append (list (second op) (third op))
                                      (and (eq (isa.i386::i386-form-class (isa.i386::i386-form (third op))) :setcc)
                                           (list 'isa.i386::movzx.r32.r/m8))))
                             ((and (consp op) (member (car op) '(:cf :cfout :ofout)))
                              (append (list (second op) (third op))
                                      (case (car op)
                                        (:cfout '(isa.i386::setb.r/m8 isa.i386::movzx.r32.r/m8))
                                        (:ofout '(isa.i386::seto.r/m8 isa.i386::movzx.r32.r/m8)))))
                             ((and (consp op) (member (car op) '(:cfout1 :ofout1)))
                              (list (second op)
                                    (if (eq (car op) :cfout1) 'isa.i386::setb.r/m8 'isa.i386::seto.r/m8)
                                    'isa.i386::movzx.r32.r/m8))
                             ((consp op) (list (second op)))
                             (t (list op)))
                       (loop for c in (cddddr plan) for k in (fourth plan)
                             append (i386-plan-forms c k)))))))

  ;; ---- operands ------------------------------------------------------------------

  (defun i386-operand-value (kind x)
    "operand X as an IA-32 form sees it: a register its 32 bits, an MMX
     register its 64, an immediate of w bits its low w bits, sign-extended
     for a :sext operand"
    (cond ((eq kind :i64) `(wrap 32 ,x))
          ((eq kind :mm64) `(wrap 64 ,x))
          ;; a declared space's operand: its name, as x86.lisp's
          ((eq kind :space) x)
          ((and (consp kind) (eq (car kind) :imm))
           (if (eq (third kind) :sext)
               `(sext ,(second kind) (wrap ,(second kind) ,x))
               `(wrap ,(second kind) ,x)))
          (t x)))

  (defun i386-leaf-p (expr kind leaves)
    "a register operand: a guest register or a word of the guest's state (a
     slot, its 32 bits the pair's view: ppci386.lisp; a file's register at a
     fixed index of 32 bits or less), or a constant (loaded:
     MOV r32, imm32); an immediate: a constant that fits it"
    (declare (ignore leaves))
    (cond ((eq kind :space) (or (eq expr :wide) (integerp expr)))
          ;; an MMX operand: a slot of the guest's state of 64 bits or less (MOVQ mm, m64)
          ((eq kind :mm64)
           (and (consp expr) (eq (car expr) :slot) (let ((w (uwidth expr))) (and w (<= w 64)))))
          ((eq kind :i64)
           (or (and (consp expr) (member (car expr) '(:reg :slot)))
               ;; a register of a file at a fixed index, no wider than a host register (the VR4300's COP0
               ;; Status in a guard): a word of the state as a slot is (the recompiler's REC-FILE-OFF)
               (and (consp expr) (eq (car expr) :rf) (cddr expr) (integerp (third expr))
                    (let ((w (uwidth expr))) (and w (<= w 32))))
               (and (static-p expr)
                    (multiple-value-bind (lo hi) (const-range expr)
                      (and lo (>= lo (- (ash 1 31))) (< hi (ash 1 32)))))))
          ((consp kind)
           (and (static-p expr)
                (multiple-value-bind (lo hi) (const-range expr)
                  (and lo
                       (if (eq (third kind) :sext)
                           (and (>= lo (- (ash 1 (1- (second kind))))) (< hi (ash 1 (1- (second kind)))))
                           (and (>= lo 0) (< hi (ash 1 (second kind)))))))))
          (t nil)))

  (defun i386-bind-target (tile var kind sub)
    "a 32-bit register operand holds (wrap 32 SUB): sound when SUB is a
     32-bit value or the tile uses the operand only modulo 2^32 or as a
     signed 32-bit value (x86.lisp's X86-BIND-TARGET at 32 bits)"
    (cond ((eq kind :space) sub)
          ((eq kind :mm64)
           (cond ((let ((w (uwidth sub))) (and w (<= w 64))) sub)
                 ((let ((m (modular-width var (getf tile :body)))) (and m (<= m 64))) (simp `(wrap 64 ,sub)))
                 (t :reject)))
          ((consp kind)
           (let ((m (modular-width var (getf tile :body))) (w (second kind)))
             (cond ((and m (<= m w) (not (i386-leaf-p sub kind nil)))
                    (simp (if (eq (third kind) :sext) `(sext ,m (wrap ,m ,sub)) `(wrap ,m ,sub))))
                   ((and (eq (third kind) :zext) (signed-only-p var w (getf tile :body))
                         (static-p sub) (not (i386-leaf-p sub kind nil))
                         (multiple-value-bind (lo hi) (const-range sub)
                           (and lo (>= lo (- (ash 1 (1- w)))) (< hi (ash 1 (1- w))))))
                    `(wrap ,w ,sub))
                   (t sub))))
          ((not (eq kind :i64)) sub)
          ((let ((w (uwidth sub))) (and w (<= w 32))) sub)
          ((let ((m (modular-width var (getf tile :body)))) (and m (<= m 32))) (simp `(wrap 32 ,sub)))
          ((and (signed-only-p var 32 (getf tile :body))
                (or (not (static-p sub))
                    (multiple-value-bind (lo hi) (const-range sub)
                      (and lo (>= lo (- (ash 1 31))) (< hi (ash 1 31))))))
           (simp `(wrap 32 ,sub)))
          (t :reject)))

  ;; ---- prices ----------------------------------------------------------------------

  (defun i386-class-units (class)
    "the price of an operation of CLASS in the build's cost model"
    (cost-units (or (cost-class-entry *cost-cpu* class :x) (cost-class-entry *cost-cpu* :libm :x))))

  (defun i386-form-units (name mem)
    "form NAME's price: with its r/m a register (a MOV is then :alu), or
     memory (MEM: a MOV is a :load or a :store, another form costs a :load
     more)"
    (let* ((f (isa.i386::i386-form name)) (class (isa.i386::i386-form-class f)))
      (cond ((member class '(:load :store)) (i386-class-units (if mem class :alu)))
            (mem (+ (i386-class-units class)
                    (if (some (lambda (o) (eq (third o) 'isa.x86::mem)) (isa.x86:x86f-operands f))
                        0
                        (i386-class-units :load))))
            (t (i386-class-units class)))))

  (defun i386-cost (op kind)
    "OP's price in the build's cost model: a form, its memory variant, a
     flags pair (both forms, and a SETcc's MOVZX)"
    (declare (ignore kind))
    (cond ((and (consp op) (eq (car op) :cc))
           (+ (i386-form-units (second op) nil) (i386-form-units (third op) nil)
              (if (eq (isa.i386::i386-form-class (isa.i386::i386-form (third op))) :setcc)
                  (i386-form-units 'isa.i386::movzx.r32.r/m8 nil)
                  0)))
          ((and (consp op) (member (car op) '(:cf :cfout :ofout)))
           (+ (i386-form-units (second op) nil) (i386-form-units (third op) nil)
              (case (car op)
                (:cf 0)
                (:cfout (+ (i386-form-units 'isa.i386::setb.r/m8 nil) (i386-form-units 'isa.i386::movzx.r32.r/m8 nil)))
                (:ofout (+ (i386-form-units 'isa.i386::seto.r/m8 nil) (i386-form-units 'isa.i386::movzx.r32.r/m8 nil))))))
          ((and (consp op) (member (car op) '(:cfout1 :ofout1)))
           (+ (i386-form-units (second op) nil)
              (i386-form-units (if (eq (car op) :cfout1) 'isa.i386::setb.r/m8 'isa.i386::seto.r/m8) nil)
              (i386-form-units 'isa.i386::movzx.r32.r/m8 nil)))
          ((consp op) (i386-form-units (second op) t))
          (t (i386-form-units op nil))))

  (defun i386-leaf-cost (expr kind)
    "a constant as a register operand is loaded first (MOV r32, imm32);
     guest registers and immediates are free"
    (cond ((eq kind :mm64) (i386-class-units :load))   ; MOVQ mm, m64 of the slot
          ((not (eq kind :i64)) 0)
          ((and (consp expr) (member (car expr) '(:reg :slot))) 0)
          (t (i386-class-units :alu))))

  ;; ---- a plan as a block of the model's machine ------------------------------------
  ;; A model whose props give its machine (:dispatch, :rob, :sched and its :ports: the P5's
  ;; U and V pipes and its x87 unit, the P6's five ports) prices a plan as the simulated
  ;; block of its forms (mca.lisp, as x86.lisp's X86-PLAN-COST): each form's latency,
  ;; throughput, uops and ports, and what it waits for. The x87 and the integer units are
  ;; then resources of their own, and a block that uses both overlaps them. A model with
  ;; none (the i486's) sums the forms' prices.

  (defvar *i386-mca-enabled* t "nil: every model sums the forms' prices (I386-PLAN-SCALAR-COST)")

  (defun i386-model-mca (&optional (model *cost-cpu*))
    "-> (width rob sched nport port-names) of MODEL's machine, or nil when its props give none"
    (let* ((props (costm-props (find-cost-model model)))
           (w (getf props :dispatch)) (rob (getf props :rob)) (sched (getf props :sched))
           (ports (getf props :ports)))
      (and *i386-mca-enabled* (integerp w) (> w 0) (integerp rob) (> rob 0) (integerp sched) (> sched 0)
           (consp ports) (<= (length ports) +mca-maxport+)
           (list w rob sched (length ports) ports))))

  (defun i386-mca-entry (class um)
    "the simulated block's (lat rtp uops port-mask) of an operation of CLASS, from the model's
     row (:libm's for a class it has not); an error naming a row with no port of the machine UM"
    (let* ((e (or (cost-class-entry *cost-cpu* class :x) (cost-class-entry *cost-cpu* :libm :x)))
           (mask (mca-ports-mask (cost-ports e) (fifth um))))
      (unless (and mask (numberp (cost-lat e)) (numberp (cost-rtp e)) (integerp (cost-uops e)))
        (error "the cost model ~A's row ~S (lat ~S rtp ~S uops ~S ports ~S) has no port of its machine ~S"
               *cost-cpu* class (cost-lat e) (cost-rtp e) (cost-uops e) (cost-ports e) (fifth um)))
      (list (cost-lat e) (cost-rtp e) (cost-uops e) mask)))

  (defun i386-plan-insns (plan kind um)
    "PLAN (of KIND) as the simulated block's instructions, in order: ((lat rtp uops mask d0 d1 d2) ...)"
    (let ((insns nil) (n 0))
      (labels ((emit (class deps)
                 (let ((e (i386-mca-entry class um)) (ds (remove-if-not (lambda (d) (and d (>= d 0))) deps)))
                   (when (> (length ds) 3) (setq ds (last ds 3)))
                   (push (append e (list (or (first ds) -1) (or (second ds) -1) (or (third ds) -1))) insns)
                   (prog1 n (incf n))))
               (form-class (name) (isa.i386::i386-form-class (isa.i386::i386-form name)))
               (lower (p k)
                 (cond ((null p) -1)
                       ((eq (car p) :leaf)
                        (cond ((eq k :mm64) (emit :load nil))    ; MOVQ mm, m64
                              ((and (eq k :i64) (not (and (consp (second p)) (member (car (second p)) '(:reg :slot)))))
                               (emit :alu nil))                  ; MOV r32, imm32
                              (t -1)))
                       ((eq (car p) :static)
                        ;; the dearer branch, as the cover prices a static choice
                        (let ((a (third p)) (b (fourth p)))
                          (cond ((null a) (lower b k)) ((null b) (lower a k))
                                ((>= (i386-plan-cost a k) (i386-plan-cost b k)) (lower a k))
                                (t (lower b k)))))
                       (t
                        (let* ((op (second p))
                               (deps (loop for c in (cddddr p) for ck in (fourth p) collect (lower c ck))))
                          (cond ((and (consp op) (eq (car op) :cc))
                                 (let* ((prod (emit (form-class (second op)) (list (first deps) (second deps))))
                                        (ci (emit (form-class (third op)) (cons prod (cddr deps)))))
                                   (if (eq (form-class (third op)) :setcc) (emit :alu (list ci)) ci)))
                                ((and (consp op) (member (car op) '(:cf :cfout :ofout)))
                                 (let* ((prod (emit (form-class (second op)) (list (first deps) (second deps))))
                                        (ci (emit (form-class (third op)) (cons prod (cddr deps)))))
                                   (case (car op)
                                     (:cf ci)
                                     (:cfout (emit :alu (list (emit :setcc (list ci)))))
                                     (:ofout (emit :alu (list (emit :setcc (list ci))))))))
                                ((and (consp op) (member (car op) '(:cfout1 :ofout1)))
                                 (let ((ci (emit (form-class (second op)) deps)))
                                   (emit :alu (list (emit :setcc (list ci))))))
                                ((and (consp op) (eq (car op) :out)) (emit (form-class (second op)) deps))
                                ((and (consp op) (member (car op) '(:mem :smem)))
                                 (let* ((name (second op)) (class (form-class name))
                                        (f (isa.i386::i386-form name))
                                        (memonly (some (lambda (o) (eq (third o) 'isa.x86::mem))
                                                       (isa.x86:x86f-operands f))))
                                   (cond ((member class '(:load :store)) (emit class deps))
                                         ((eq (third p) :effect) (emit :store deps))
                                         (memonly (emit class deps))
                                         ;; the r/m read first, then the form on it and the other operands
                                         (t (let ((ld (emit :load (last deps))))
                                              (emit class (append (butlast deps) (list ld))))))))
                                (t (emit (form-class op) deps))))))))
        (lower plan kind)
        (nreverse insns))))

  (defun i386-plan-scalar-cost (plan kind)
    "PLAN's price as the cover sums it: its forms' prices (I386-COST) and its leaves'
     (I386-LEAF-COST); a static choice its dearer branch"
    (cond ((null plan) 0)
          ((eq (car plan) :leaf) (i386-leaf-cost (second plan) kind))
          ((eq (car plan) :static) (max (i386-plan-scalar-cost (third plan) kind)
                                        (i386-plan-scalar-cost (fourth plan) kind)))
          (t (+ (i386-cost (second plan) kind)
                (loop for c in (cddddr plan) for ck in (fourth plan) sum (i386-plan-scalar-cost c ck))))))

  (defun i386-plan-cost (plan &optional (kind :i64))
    "PLAN's price on the build's model: the simulated block of its forms on a model with a
     machine (I386-MODEL-MCA), in matcher units (MCA-COST-UNITS); else the sum of their prices"
    (let ((um (i386-model-mca)))
      (if (null um)
          (i386-plan-scalar-cost plan kind)
          (let ((insns (i386-plan-insns plan kind um)))
            (if (null insns)
                (i386-plan-scalar-cost plan kind)
                (let ((r (mca-dag-cost (first um) (second um) (third um) (fourth um) insns)))
                  (mca-cost-units (first r) (second r) (fifth r))))))))

  (defun i386-plan-mca (plan &optional (kind :i64))
    "PLAN's simulated block on the build's model: (cycles lat port fe uops busiest limit
     pressure) of MCA-RUN and its instruction count, or nil on a model with no machine"
    (let ((um (i386-model-mca)))
      (when um
        (let ((insns (i386-plan-insns plan kind um)))
          (values (and insns (mca-run (first um) (second um) (third um) (fourth um) insns nil))
                  (length insns))))))

  ;; the host table (tile.lisp): what a pair onto IA-32 binds with
  ;; :gpr-width, its registers' bits: a guest's wider registers are host-word limbs in the generic front
  ;; (frontwide.lisp)
  (define-isel-host :i386
    :gpr-width 32
    :tiles i386-tiles :search-tiles i386-search-tiles :leaf-p i386-leaf-p :cost i386-cost :leaf-cost i386-leaf-cost :plan-cost i386-plan-cost
    :unify-hook x86-unify-hook :tile-local-choice x86-tile-local-choice :bind-target i386-bind-target
    :operand i386-operand-value
    :memory (:order :le :read le-mem :write le-store :address-width 32 :space-read x86-smem :space-write x86-sstore)))
