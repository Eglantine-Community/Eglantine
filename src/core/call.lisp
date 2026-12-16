;;;; call.lisp - declared call effects and their side-effect specifications.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A guest instruction that leaves pure register/memory semantics (SPU
;;;; channels, MFC commands) routes through a call effect declared with
;;;; DEFCALL. Every side effect of the call is explicitly declared so static
;;;; analysis (symexec, isel, SAT proof checks) and the recompiler derive
;;;; lowering from the declaration rather than special-casing instructions:
;;;;
;;;;   :memory    nil, or (:read spaces :write spaces [:space-hook bool])
;;;;   :channels  nil, or (:read slots :write slots)
;;;;   :blocking  nil, or (:stall bool :halt bool :yield bool :slots slots
;;;;                       [:running (slot mask) | :exit-mask (slot mask)])
;;;;   :registers nil, or (:read files :write files)
;;;;   :flags     nil, or (:read flags :write flags)
;;;;   :end-block t or nil (whether the instruction ends a translation block)
;;;;
;;;; Every parameter and return width is fixed (1..64 bits; nil return is
;;;; void). Errors name both the value given and the value in effect.
;;;;
;;;; The declaration is checked against the body (CHECK-CALL-WRITES, below):
;;;; a place the body may write that the declaration does not name fails
;;;; the DEFCALL, naming the call, the place and the declaration.

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defstruct (call-info (:conc-name call-))
    (name nil :type symbol)
    (c-name "" :type string)
    (state-var nil :type symbol)
    (state-type nil :type symbol)
    (params nil :type list)
    (result nil)
    (result-bits nil)
    (memory nil :type list)
    (channels nil :type list)
    (blocking nil :type list)
    (registers nil :type list)
    (flags nil :type list)
    (end-block-p nil)
    (doc nil)
    (body nil :type list))

  (defvar *calls* (make-hash-table :test 'eq)
    "call-effect symbol -> CALL-INFO")

  (defun all-call-names ()
    (let ((names nil))
      (maphash (lambda (k v) (declare (ignore v)) (push k names)) *calls*)
      (sort names #'string< :key #'symbol-name)))

  (defun all-calls ()
    (mapcar (lambda (n) (gethash n *calls*)) (all-call-names)))

  (defun find-call (name &optional (errorp nil))
    (or (and (symbolp name) (gethash name *calls*))
        (and errorp
             (error "unknown call effect ~S; declared call effects in effect: ~S"
                    name (all-call-names)))))

  (defun call-param-bits (info)
    (mapcar #'third (call-params info)))

  (defun call-reads-memory-p (info)
    (and (getf (call-memory info) :read) t))

  (defun call-writes-memory-p (info)
    (and (getf (call-memory info) :write) t))

  (defun call-space-hook-p (info)
    (and (getf (call-memory info) :space-hook) t))

  (defun call-stalls-p (info)
    (and (getf (call-blocking info) :stall) t))

  (defun call-halts-p (info)
    (and (getf (call-blocking info) :halt) t))

  (defun call-yields-p (info)
    (and (getf (call-blocking info) :yield) t))

  (defun call-blocks-p (info)
    (or (call-stalls-p info) (call-halts-p info) (call-yields-p info)))

  (defun call-blocking-slots (info)
    (getf (call-blocking info) :slots))

  (defun call-exit-mask (info)
    "-> (slot mask) under which a blocking call exited/left the block, or nil"
    (getf (call-blocking info) :exit-mask))

  (defun call-running-test (info)
    "-> (slot mask) under which the guest kept running, or nil"
    (getf (call-blocking info) :running))

  (defun call-reads-slots (info)
    (remove-duplicates (append (getf (call-channels info) :read)
                               (getf (call-flags info) :read))
                       :test #'same-name-p))

  (defun call-writes-slots (info)
    (remove-duplicates (append (getf (call-channels info) :write)
                               (getf (call-blocking info) :slots)
                               (getf (call-flags info) :write))
                       :test #'same-name-p))

  (defun call-reads-regs (info)
    (getf (call-registers info) :read))

  (defun call-writes-regs (info)
    (getf (call-registers info) :write))

  (defun call-reads-flags (info)
    (getf (call-flags info) :read))

  (defun call-writes-flags (info)
    (getf (call-flags info) :write))

  (defun call-side-effects-summary (info)
    (list :memory (call-memory info)
          :channels (call-channels info)
          :blocking (call-blocking info)
          :registers (call-registers info)
          :flags (call-flags info)
          :end-block (call-end-block-p info)))

  ;; ---- validation helpers --------------------------------------------------------

  (defun call-state-slots (state-type who)
    (unless (and (symbolp state-type) (not (keywordp state-type)))
      (error "~A: state type ~S is not a struct symbol" who state-type))
    (let ((ok #+ctil (get state-type '%struct-slots)
              #-ctil (find-class state-type nil)))
      (unless ok
        (error "~A: state type ~S has no struct definition in effect" who state-type))
      (mapcar #'first (struct-slot-specs state-type))))

  (defun call-type-bits (ty who &optional allow-nil)
    (when (and allow-nil (null ty))
      (return-from call-type-bits nil))
    (let ((w (cond ((eq ty 'bit) 1)
                   ((and (symbolp ty)
                         (let ((s (symbol-name ty)))
                           (and (>= (length s) 2)
                                (member (char s 0) '(#\U #\S))
                                (every #'digit-char-p (subseq s 1)))))
                    (parse-integer (subseq (symbol-name ty) 1)))
                   (t (int-type-bits ty)))))
      (unless (and (integerp w) (<= 1 w 64))
        (error "~A: type ~S is not a fixed 1..64-bit integer type~:[~; or nil~] (supported: u1..u64, s8..s64, (unsigned-byte N), (signed-byte N), bit)"
               who ty allow-nil))
      w))

  (defun call-check-plist (form keys who)
    (unless (and (listp form) (evenp (length form)))
      (error "~A: expected a keyword plist with keys among ~S, got ~S" who keys form))
    (loop for (k v) on form by #'cddr
          do (unless (member k keys)
               (error "~A: unknown key ~S in ~S; valid keys in effect: ~S" who k form keys))))

  (defun call-resolve-mask (expr who)
    (let ((v (cond ((integerp expr) expr)
                   ((and (symbolp expr) (not (keywordp expr)) (boundp expr) (constantp expr))
                    (symbol-value expr))
                   ((and (consp expr) (member (car expr) '(logior logand logxor + - ash)))
                    (eval expr))
                   (t nil))))
      (unless (and (integerp v) (> v 0))
        (error "~A: blocking mask ~S does not evaluate to a positive integer" who expr))
      v))

  (defun call-validate-slots (names valid who kind)
    (unless (listp names)
      (error "~A ~A: expected a list of state slots among ~S, got ~S" who kind valid names))
    (mapcar (lambda (s)
              (let ((hit (find s valid :test #'same-name-p)))
                (unless hit
                  (error "~A ~A: ~S is not a slot of state (slots in effect: ~S)" who kind s valid))
                hit))
            names))

  (defun call-validate-memory (mem state-type who)
    (when mem
      (call-check-plist mem '(:read :write :space-hook) (format nil "~A :memory" who))
      (unless (and (member :read mem) (member :write mem))
        (error "~A :memory: both :read and :write must be declared explicitly, got ~S" who mem))
      (let* ((m (find-mem state-type nil))
             (sp (and m (getf m :space)))
             (valid (remove nil (list :mem :ls :wide sp))))
        (dolist (dir '(:read :write))
          (let ((spaces (getf mem dir)))
            (unless (listp spaces)
              (error "~A :memory ~S: expected list of memory spaces among ~S, got ~S" who dir valid spaces))
            (dolist (x spaces)
              (unless (member x valid :test #'equal)
                (error "~A :memory ~S: unknown space ~S; spaces in effect for ~S: ~S"
                       who dir x state-type valid)))))
        (let ((hook (getf mem :space-hook)))
          (unless (member hook '(t nil))
            (error "~A :memory :space-hook: expected t or nil, got ~S" who hook))
          (when (and hook (not (and m (getf m :write-hook))))
            (error "~A :memory :space-hook is t, but ~S has no DEFMEM :write-hook in effect (~S)"
                   who state-type m)))
        (list :read (getf mem :read) :write (getf mem :write) :space-hook (and (getf mem :space-hook) t)))))

  (defun call-validate-channels (ch valid-slots who)
    (when ch
      (call-check-plist ch '(:read :write) (format nil "~A :channels" who))
      (unless (and (member :read ch) (member :write ch))
        (error "~A :channels: both :read and :write must be declared explicitly, got ~S" who ch))
      (list :read (call-validate-slots (getf ch :read) valid-slots who ":channels :read")
            :write (call-validate-slots (getf ch :write) valid-slots who ":channels :write"))))

  (defun call-validate-blocking (blk valid-slots who)
    (when blk
      (call-check-plist blk '(:stall :halt :yield :slots :running :exit-mask)
                        (format nil "~A :blocking" who))
      (dolist (req '(:stall :halt :yield :slots))
        (unless (member req blk)
          (error "~A :blocking: missing required key ~S in ~S (required: :stall :halt :yield :slots)"
                 who req blk)))
      (dolist (flag '(:stall :halt :yield))
        (unless (member (getf blk flag) '(t nil))
          (error "~A :blocking ~S: expected t or nil, got ~S" who flag (getf blk flag))))
      (let* ((any (or (getf blk :stall) (getf blk :halt) (getf blk :yield)))
             (slots (call-validate-slots (getf blk :slots) valid-slots who ":blocking :slots"))
             (run (getf blk :running))
             (exm (getf blk :exit-mask)))
        (when (and any (null slots))
          (error "~A :blocking: :stall/:halt/:yield is enabled but :slots is ~S (must name modified status/pc slots among ~S)"
                 who slots valid-slots))
        (when (and (not any) (or slots run exm))
          (error "~A :blocking: :stall/:halt/:yield are all nil so :slots/:running/:exit-mask must be nil, got ~S"
                 who blk))
        (flet ((check-mask (pair kname)
                 (when pair
                   (unless (and (listp pair) (= (length pair) 2))
                     (error "~A :blocking ~S: expected (slot mask), got ~S" who kname pair))
                   (let ((s (car (call-validate-slots (list (first pair)) valid-slots who (format nil ":blocking ~S" kname))))
                         (m (call-resolve-mask (second pair) (format nil "~A :blocking ~S" who kname))))
                     (list s m)))))
          (list :stall (getf blk :stall)
                :halt (getf blk :halt)
                :yield (getf blk :yield)
                :slots slots
                :running (check-mask run :running)
                :exit-mask (check-mask exm :exit-mask))))))

  (defun call-validate-registers (regs state-type who)
    (when regs
      (call-check-plist regs '(:read :write) (format nil "~A :registers" who))
      (unless (and (member :read regs) (member :write regs))
        (error "~A :registers: both :read and :write must be declared explicitly, got ~S" who regs))
      (let* ((files (find-regs state-type nil))
             (valid (mapcar #'rf-name files)))
        (flet ((chk (xs dir)
                 (unless (listp xs)
                   (error "~A :registers ~S: expected list of register files among ~S, got ~S" who dir valid xs))
                 (mapcar (lambda (r)
                           (let ((hit (find r valid :test #'same-name-p)))
                             (unless hit
                               (error "~A :registers ~S: unknown register file ~S; files in effect for ~S: ~S"
                                      who dir r state-type valid))
                             hit))
                         xs)))
          (list :read (chk (getf regs :read) :read)
                :write (chk (getf regs :write) :write))))))

  (defun call-validate-flags (flags state-type valid-slots who)
    (when flags
      (call-check-plist flags '(:read :write) (format nil "~A :flags" who))
      (unless (and (member :read flags) (member :write flags))
        (error "~A :flags: both :read and :write must be declared explicitly, got ~S" who flags))
      (let* ((files (find-regs state-type nil))
             (field-names (loop for f in files
                                append (mapcar #'first (rf-fields f))))
             (valid (remove-duplicates (append valid-slots (mapcar #'rf-name files) field-names) :test #'same-name-p)))
        (flet ((chk (xs dir)
                 (unless (listp xs)
                   (error "~A :flags ~S: expected list of flag names among ~S, got ~S" who dir valid xs))
                 (mapcar (lambda (x)
                           (let ((hit (find x valid :test #'same-name-p)))
                             (unless hit
                               (error "~A :flags ~S: unknown flag ~S; flags/slots in effect for ~S: ~S"
                                      who dir x state-type valid))
                             hit))
                         xs)))
          (list :read (chk (getf flags :read) :read)
                :write (chk (getf flags :write) :write))))))

  (defun parse-call-spec (name state-var state-type params result spec &optional body)
    (let* ((who (format nil "DEFCALL ~S" name))
           (valid-slots (call-state-slots state-type who)))
      (unless (and (symbolp name) (not (keywordp name)))
        (error "~A: name ~S must be a non-keyword symbol" who name))
      (unless (and (symbolp state-var) (not (keywordp state-var)))
        (error "~A: state parameter ~S must be a non-keyword symbol" who state-var))
      (unless (and (listp params) (<= (length params) 5))
        (error "~A: parameter count ~D exceeds maximum 5 (given ~S)" who (length params) params))
      (let* ((parsed-params
               (mapcar (lambda (p)
                         (unless (and (consp p) (= (length p) 2) (symbolp (first p)))
                           (error "~A: malformed parameter ~S; expected (name type)" who p))
                         (list (first p) (second p) (call-type-bits (second p) who nil)))
                       params))
             (res-bits (call-type-bits result who t))
             (required '(:memory :channels :blocking :registers :flags :end-block))
             (allowed '(:memory :channels :blocking :registers :flags :end-block :c-name :doc)))
        (call-check-plist spec allowed who)
        (dolist (req required)
          (unless (member req spec)
            (error "~A: missing required side-effect key ~S in ~S (required: ~S)"
                   who req spec required)))
        (let ((eb (getf spec :end-block)))
          (unless (member eb '(t nil))
            (error "~A :end-block: expected t or nil, got ~S" who eb)))
        (let ((cname (or (getf spec :c-name)
                         (substitute #\_ #\- (string-downcase (symbol-name name))))))
          (unless (stringp cname)
            (error "~A :c-name: expected string, got ~S" who cname))
          (make-call-info
           :name name
           :c-name cname
           :state-var state-var
           :state-type state-type
           :params parsed-params
           :result result
           :result-bits res-bits
           :memory (call-validate-memory (getf spec :memory) state-type who)
           :channels (call-validate-channels (getf spec :channels) valid-slots who)
           :blocking (call-validate-blocking (getf spec :blocking) valid-slots who)
           :registers (call-validate-registers (getf spec :registers) state-type who)
           :flags (call-validate-flags (getf spec :flags) state-type valid-slots who)
           :end-block-p (getf spec :end-block)
           :doc (getf spec :doc)
           :body body))))))

;;; ---- what a call's body writes, against its declaration -------------------------------------------
;;;
;;; CALL-WRITES reads the places a call's body may write from the body itself and from the Lisp definition
;;; of every function it reaches (%FN-LAMBDA, as isel's PURE-DEFINITION-P reads one), down to the leaves:
;;;
;;;   (:slot S)     slot S of the state: a write of (ACCESSOR state), or of an element of the array the slot
;;;                 holds, reached through a variable, a parameter or a function's result;
;;;   (:space :mem) the flat main memory, (:space :wide) the wide space: core's memory vocabulary (mem.lisp:
;;;                 MEM-WRITE, MEM-CAS, WMEM-WRITE, WMEM-CAS, WMEM-CAS128, an atomic RMW-MEM; SET-MEM and
;;;                 CAS-MEM expand to these). A space the state holds (DEFMEM :slot) is its slot.
;;;
;;; Symexec (isel) gives the value an instruction leaves, and refuses a loop; a call's body loops (a DMA's
;;; bytes), so here the places are a may-write set: every path, every pass. A write of a global variable is
;;; the host's, no place of the guest's state. A function of Common Lisp is a primitive: one that changes
;;; its first argument (*CALL-CHANGERS*) writes what that argument holds, the others write nothing.
;;; What the walk cannot see is an error naming it: a function not defined yet (a DEFCALL comes after the
;;; functions its body calls), a call of a function value, SYMBOL-MACROLET.
;;;
;;; CHECK-CALL-WRITES fails, naming the call, each place and the functions it is written through, and the
;;; declaration, when the declaration does not name a place: slot S is named by :channels :write,
;;; :blocking :slots or :flags :write, by :registers :write or :flags :write naming the register file S
;;; holds (or a field of it), and by :memory :write naming the DEFMEM space S holds (its bits, or :ls);
;;; :mem and :wide by those keys, :wide also by the bits of a DEFMEM space with no slot. DEFCALL runs it.
;;; It is ctil's: another Lisp (the ECL oracle) has no %FN-LAMBDA to read a definition with.
;;;
;;; A known limit: the check reads the definitions in effect when the DEFCALL is loaded. A function the
;;; body calls that a machine or a recompiler defines again later (a notinline I/O function: SUBLEQ-INPUT
;;; in src/sys/subleq, UXN-DEVICE-OUT in src/sys/varvara, SPU-TIMEBASE in the PS3's lv2) is not checked
;;; again: the ISA's declaration names what each machine's definition writes (it holds for every machine),
;;; and a machine's definition that writes more goes unseen.

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *call-space-writers*
    '((mem-write . :mem) (mem-cas . :mem) (wmem-write . :wide) (wmem-cas . :wide) (wmem-cas128 . :wide))
    "core's memory vocabulary (mem.lisp) that writes a space beyond the state, and the space")

  (defparameter *call-changers*
    '(fill replace map-into sort stable-sort nreverse nreconc nconc rplaca rplacd delete delete-if
      delete-if-not delete-duplicates nsubstitute nsubstitute-if nsubstitute-if-not clrhash)
    "Common Lisp's functions that change the object given as their first argument")

  (defvar *cw-call* nil "the CALL-INFO being walked")
  (defvar *cw-accessors* nil "((accessor slot . object-p) ...) of the state's slots")
  (defvar *cw-writes* nil "((place . through) ...): the places the function being walked writes")
  (defvar *cw-memo* nil "(function . argument roots) -> (result roots . writes)")
  (defvar *cw-active* nil "the (function . argument roots) being walked: a recursion reads no further")
  (defvar *cw-cut* nil
    "t once a walk met a recursion it read no further: what it found is its outer activation's, kept by
     that one, so no function walked inside it is kept in *CW-MEMO*")
  (defvar *cw-blocks* nil "((name . roots) ...): what a RETURN-FROM gives each block")
  (defvar *cw-fns* nil "((name lambda-list body env) ...): FLET's and LABELS' functions")
  (defvar *cw-macros* nil "MACROLET's binding lists, the innermost first")

  (defmacro %cw-expand-1 (form &environment env)
    "FORM expanded once in the macro environment it is put in (a MACROLET's: WITH-ISA's %ISA)"
    `',(macroexpand-1 form env))

  (defun cw-union (a b) (union a b :test #'equal))

  (defun cw-refuse (form why)
    (error "DEFCALL ~S: its writes cannot be read from ~S: ~A"
           (call-name *cw-call*) form why))

  (defun cw-note (place &optional through)
    (unless (assoc place *cw-writes* :test #'equal)
      (push (cons place through) *cw-writes*)))

  (defun cw-note-roots (roots form)
    "a write of an object whose roots are ROOTS: a slot's, the state's itself is no place a primitive names"
    (dolist (r roots)
      (cond ((eq r :state) (cw-refuse form "a primitive changes the state itself, and names no slot of it"))
            ((consp r) (cw-note r)))))

  (defun cw-accessor-table (type)
    "((accessor slot . object-p) ...): TYPE's slot readers, OBJECT-P when the slot holds an object (an
     array) rather than an integer"
    (let ((conc #+ctil (get type '%struct-conc) #-ctil (concatenate 'string (symbol-name type) "-")))
      (loop for (name ty) in (struct-slot-specs type)
            for acc = (find-symbol (concatenate 'string conc (symbol-name name)) (symbol-package type))
            when acc collect (list* acc name (not (int-type-bits ty))))))

  (defun cw-slot-of (accessor)
    "the slot ACCESSOR (a state accessor, as DEFREGS' :slot and DEFMEM's :slot) reads, or nil"
    (second (assoc accessor *cw-accessors*)))

  (defun cw-body (forms env)
    (let ((r nil))
      (dolist (f forms r) (setq r (cw-form f env)))))

  (defun cw-bind (params args env)
    "ENV with the variables of the lambda list PARAMS bound to the roots ARGS (a list per argument)"
    (let ((mode :required))
      (dolist (p params env)
        (if (member p '(&optional &rest &body &key &aux &allow-other-keys &whole &environment))
            (setq mode p)
            (let ((var (cond ((atom p) p) ((consp (car p)) (second (car p))) (t (car p))))
                  (init (and (consp p) (second p))))
              (push (cons var (case mode
                                ((:required &optional) (if args (pop args) (cw-form init env)))
                                ((&rest &body) (prog1 (reduce #'cw-union args :initial-value nil) (setq args nil)))
                                (&key (cw-union (reduce #'cw-union args :initial-value nil) (cw-form init env)))
                                (t (cw-form init env))))
                    env))))))

  (defun cw-lambda (params body args env)
    (cw-body body (cw-bind params args env)))

  (defun cw-merge (fn writes)
    "WRITES of the function FN, made through FN where it is called"
    (dolist (w writes) (cw-note (car w) (cons fn (cdr w)))))

  (defun cw-apply (fn def args)
    "the roots of what FN, whose definition is DEF ((params . body)), returns given ARGS; its writes noted"
    (let* ((key (cons fn args)) (hit (gethash key *cw-memo*)))
      (cond (hit (cw-merge fn (cdr hit)) (car hit))
            ((member key *cw-active* :test #'equal) (setq *cw-cut* t) nil)
            (t (multiple-value-bind (r w cut)
                   (let ((*cw-active* (cons key *cw-active*)) (*cw-writes* nil) (*cw-cut* nil)
                         (*cw-blocks* nil) (*cw-fns* nil) (*cw-macros* nil))
                     (values (cw-lambda (car def) (cdr def) args nil) *cw-writes* *cw-cut*))
                 (if cut
                     (setq *cw-cut* t)
                     (setf (gethash key *cw-memo*) (cons r w)))
                 (cw-merge fn w)
                 r)))))

  (defun cw-cl-p (fn)
    (let ((p (symbol-package fn)))
      (and p (string= (package-name p) "COMMON-LISP"))))

  (defun cw-call (fn args form)
    "the roots of the call FORM of the global function FN on arguments of roots ARGS; its writes noted"
    (let ((acc (assoc fn *cw-accessors*)))
      (cond ((and acc (member :state (first args)))
             (and (cddr acc) (list (list :slot (second acc)))))
            ;; a reader of the state's type on a part of a slot (a struct a slot holds): that slot
            (acc (remove :state (first args)))
            ((not (fboundp fn))
             (cw-refuse form (format nil "~S is not defined yet: a DEFCALL comes after the functions its body calls"
                                     fn)))
            ((cw-cl-p fn)
             (when (member fn *call-changers*) (cw-note-roots (first args) form))
             nil)
            (t (let ((def #+ctil (%fn-lambda fn) #-ctil nil))
                 (if def
                     (cw-apply fn def args)
                     (cw-refuse form (format nil "~S has no Lisp definition to read" fn))))))))

  (defun cw-setf-call (name args form)
    "(funcall #'(setf NAME) new . place-args): ARGS the roots of the place's arguments"
    (let ((acc (assoc name *cw-accessors*)))
      (if acc
          (dolist (r (first args))
            (cond ((eq r :state) (cw-note (list :slot (second acc))))
                  ((consp r) (cw-note r))))
          ;; a primitive place (AREF, GETHASH, another struct's slot): the object it is of
          (dolist (a args) (cw-note-roots a form)))))

  (defun cw-funcall (x env)
    "(FUNCALL f . args), (APPLY f . args), (MULTIPLE-VALUE-CALL f . forms), F naming its function"
    (let* ((f (second x)) (g (and (consp f) (member (car f) '(function quote)) (second f)))
           (args (mapcar (lambda (a) (cw-form a env)) (cddr x))))
      (cond ((and (consp g) (eq (car g) 'setf)) (cw-setf-call (second g) (cdr args) x) nil)
            ((and (consp g) (eq (car g) 'lambda)) (cw-lambda (second g) (cddr g) args env))
            ((and g (symbolp g) (assoc g *cw-fns*)) (cw-local g args env))
            ((and g (symbolp g)) (cw-call g args x))
            (t (cw-refuse x "it calls a function value, whose definition the walk cannot see")))))

  (defun cw-local (name args env)
    (declare (ignore env))
    (let ((def (cdr (assoc name *cw-fns*))))
      (if (member (list :local name) *cw-active* :test #'equal)
          nil
          (let ((*cw-active* (cons (list :local name) *cw-active*)))
            (cw-lambda (first def) (second def) args (third def))))))

  (defun cw-expand (x)
    (if *cw-macros*
        ;; the innermost MACROLET nearest the form, the outer ones around it
        (eval (let ((f `(%cw-expand-1 ,x)))
                (dolist (b *cw-macros* f)
                  (setq f `(macrolet ,b ,f)))))
        (macroexpand-1 x)))

  (defun cw-form (x env)
    "the roots of what form X gives in ENV ((var . roots) ...): :state, the state itself, and (:slot S),
     the object slot S holds; the writes of X noted"
    (cond ((symbolp x) (cdr (assoc x env)))
          ((atom x) nil)
          ((consp (car x))
           (if (eq (car (car x)) 'lambda)
               (cw-lambda (second (car x)) (cddr (car x)) (mapcar (lambda (a) (cw-form a env)) (cdr x)) env)
               (cw-refuse x "its operator is no symbol and no lambda")))
          (t (cw-op x env))))

  (defun cw-op (x env)
    (let ((op (car x)))
      (case op
        ((quote declare go load-time-value) nil)
        ;; a function as a value: what it writes called with arguments the walk does not know (none of the
        ;; state), its memory writes among them
        (function (let ((f (second x)))
                    (cond ((and (consp f) (eq (car f) 'lambda)) (cw-lambda (second f) (cddr f) nil env))
                          ((and (symbolp f) (assoc f *cw-fns*)) (cw-local f nil env))
                          ((symbolp f) (cw-call f nil x)))
                    nil))
        (lambda (cw-lambda (second x) (cddr x) nil env) nil)
        (setq (let ((r nil))
                (loop for (v e) on (cdr x) by #'cddr
                      do (setq r (cw-form e env))
                         (let ((b (assoc v env)))
                           (when b (setf (cdr b) (cw-union (cdr b) r)))))
                r))
        ((let let*)
         (let ((inner env))
           (dolist (b (second x))
             (let* ((var (if (consp b) (car b) b))
                    (r (and (consp b) (cw-form (second b) (if (eq op 'let*) inner env)))))
               (push (cons var r) inner)))
           (cw-body (cddr x) inner)))
        (multiple-value-bind
         (let ((r (cw-form (third x) env)))
           (cw-body (cdddr x) (append (mapcar (lambda (v) (cons v r)) (second x)) env))))
        ((progn locally) (cw-body (cdr x) env))
        (eval-when (cw-body (cddr x) env))
        (if (cw-form (second x) env)
            (cw-union (cw-form (third x) env) (cw-form (fourth x) env)))
        (the (cw-form (third x) env))
        (block (let ((*cw-blocks* (cons (cons (second x) nil) *cw-blocks*)))
                 (let ((r (cw-body (cddr x) env)))
                   (cw-union r (cdr (first *cw-blocks*))))))
        (return-from (let ((r (cw-form (third x) env)) (b (assoc (second x) *cw-blocks*)))
                       (when b (setf (cdr b) (cw-union (cdr b) r)))
                       nil))
        (tagbody (dolist (s (cdr x) nil) (unless (atom s) (cw-form s env))))
        (catch (cw-form (second x) env) (cw-body (cddr x) env))
        (throw (cw-form (second x) env) (cw-form (third x) env) nil)
        ((unwind-protect multiple-value-prog1)
         (prog1 (cw-form (second x) env) (cw-body (cddr x) env)))
        ((flet labels)
         (let ((*cw-fns* *cw-fns*))
           (dolist (d (second x))
             (push (list (first d) (second d) (cddr d) env) *cw-fns*))
           (cw-body (cddr x) env)))
        (macrolet (let ((*cw-macros* (cons (second x) *cw-macros*)))
                    (cw-body (cddr x) env)))
        ((funcall apply multiple-value-call) (cw-funcall x env))
        (t (cond ((special-operator-p op) (cw-refuse x (format nil "the walk does not read ~S" op)))
                 ((assoc op *cw-fns*)
                  (cw-local op (mapcar (lambda (a) (cw-form a env)) (cdr x)) env))
                 ((and *cw-macros* (some (lambda (b) (assoc op b)) *cw-macros*))
                  (cw-form (cw-expand x) env))
                 ((and (macro-function op) (assoc op *call-space-writers*))
                  (cw-note (list :space (cdr (assoc op *call-space-writers*))))
                  (cw-form (cw-expand x) env))
                 ;; an atomic RMW-MEM is the wide space's alone, and calls the host's read-modify-write
                 ((and (eq op 'rmw-mem) (getf (nthcdr 5 x) :atomic t))
                  (cw-note (list :space :wide))
                  (cw-form (cw-expand x) env))
                 ((macro-function op) (cw-form (cw-expand x) env))
                 (t (cw-call op (mapcar (lambda (a) (cw-form a env)) (cdr x)) x)))))))

  (defun call-writes (info)
    "-> ((place . through) ...): the places the body of the call INFO may write, in the order met, each
     with the functions it is written through (outermost first; nil, the body itself)"
    (let ((*cw-call* info)
          (*cw-accessors* (cw-accessor-table (call-state-type info)))
          (*cw-writes* nil) (*cw-memo* (make-hash-table :test 'equal)) (*cw-active* nil) (*cw-cut* nil)
          (*cw-blocks* nil) (*cw-fns* nil) (*cw-macros* nil))
      (cw-lambda (cons (call-state-var info) (mapcar #'first (call-params info)))
                 (call-body info)
                 (cons (list :state) (mapcar (constantly nil) (call-params info)))
                 nil)
      (reverse *cw-writes*)))

  (defun call-names-write-p (info place)
    "does the declaration of the call INFO name PLACE, (:slot S) or (:space K)?"
    (let* ((type (call-state-type info))
           (*cw-accessors* (cw-accessor-table type))
           (m (find-mem type nil))
           (mem-w (getf (call-memory info) :write))
           (named (append (getf (call-registers info) :write) (getf (call-flags info) :write))))
      (ecase (first place)
        (:space (or (member (second place) mem-w)
                    (and (eq (second place) :wide) m (getf m :space) (not (getf m :slot))
                         (member (getf m :space) mem-w))))
        (:slot (let ((s (second place)))
                 (or (find s (call-writes-slots info) :test #'same-name-p)
                     (some (lambda (f)
                             (and (same-name-p (cw-slot-of (rf-slot f)) s)
                                  (or (find (rf-name f) named :test #'same-name-p)
                                      (some (lambda (fd) (find (first fd) named :test #'same-name-p))
                                            (rf-fields f)))))
                           (find-regs type nil))
                     (and m (getf m :slot) (same-name-p (cw-slot-of (getf m :slot)) s)
                          (or (member (getf m :space) mem-w) (member :ls mem-w)))))))))

  (defun call-place-text (place type)
    (ecase (first place)
      (:slot (format nil "slot ~(~A~) of ~(~A~)" (second place) type))
      (:space (if (eq (second place) :mem) "the main memory (:mem)" "the wide space (:wide)"))))

  (defun check-call-writes (info)
    "fail when the body of the call INFO writes a place its declaration does not name (CALL-WRITES,
     CALL-NAMES-WRITE-P), naming each such place, the functions it is written through, and the declaration"
    (let ((bad (remove-if (lambda (w) (call-names-write-p info (car w))) (call-writes info))))
      (when bad
        (error "DEFCALL ~S: its body writes ~{~A~^; ~}, which its declaration does not name (it names :channels :write ~S, :blocking :slots ~S, :flags :write ~S, :registers :write ~S, :memory :write ~S)"
               (call-name info)
               (mapcar (lambda (w)
                         (format nil "~A~@[ (through ~{~(~A~)~^, ~})~]"
                                 (call-place-text (car w) (call-state-type info)) (cdr w)))
                       bad)
               (getf (call-channels info) :write) (getf (call-blocking info) :slots)
               (getf (call-flags info) :write) (getf (call-registers info) :write)
               (getf (call-memory info) :write)))
      info)))

(defmacro defcall (name state-spec params result spec &body body)
  "Declare a callable side-effecting guest operation NAME with complete
   side-effect metadata (memory, channels, blocking, registers, flags,
   end-block) and lower it as a C entry point."
  (unless (and (listp state-spec) (= (length state-spec) 2))
    (error "DEFCALL ~S: expected (state-var state-type), got ~S" name state-spec))
  (let* ((state-var (first state-spec))
         (state-type (second state-spec))
         (info (parse-call-spec name state-var state-type params result spec))
         (cname (call-c-name info))
         (res-bits (call-result-bits info))
         (signed-res (and res-bits
                          (or (and (symbolp result) (char= (char (symbol-name result) 0) #\S))
                              (and (consp result) (eq (car result) 'signed-byte)))))
         (wrapped-body (cond ((null res-bits) body)
                             (signed-res `((sext ,res-bits (progn ,@body))))
                             (t `((wrap ,res-bits (progn ,@body))))))
         (arg-names (cons state-var (mapcar #'first params)))
         (decls `((declare (type ,state-type ,state-var)
                           ,@(loop for (p ty nil) in (call-params info)
                                   collect `(type ,ty ,p))))))
    `(progn
       (eval-when (:compile-toplevel :load-toplevel :execute)
         (setf (gethash ',name *calls*)
               (parse-call-spec ',name ',state-var ',state-type ',params ',result ',spec ',body))
         #+ctil (check-call-writes (gethash ',name *calls*)))
       (define-entry ,name ,cname ,arg-names
         ,@decls
         ,@wrapped-body))))
