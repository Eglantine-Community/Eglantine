;;;; x86flags.lisp - x86-64's float flag tiles: MXCSR's sticky flags after a scalar float form, read from its description.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A scalar float form (ADDSD, VSQRTSS, VFMADD213SD) writes its IEEE flags into MXCSR (src/isa/x86/fp.lisp:
;;;; its body's FPX, or-ed into MXCSR's flags by X86-FP-END). The kit's code runs under MXCSR's reset value
;;;; (fpmode.lisp: round to nearest even, no DAZ or FTZ, every exception masked), so a form run with the
;;;; flags cleared leaves in MXCSR the reset value and exactly its own flags. A flag tile is that word: its
;;;; operation (:fpflags FORM), its body MXCSR after the form, a function of the form's float operands, its
;;;; operands those of the form's scalar tile on general registers (x86vec.lisp's X86-SCALAR-GPR-TILES: a
;;;; single's operand its register's low 32 bits). The emitter clears the flags (MXCSR loaded with its reset
;;;; value), runs the form and stores MXCSR into the state's scratch word, then loads that word into the
;;;; tile's register (src/rec/genx86.lisp; the loads and stores of MXCSR are glue goals, glue.lisp).
;;;;
;;;; The body is the description's: each of the form's float forms (X86-FP, X86-FP-FMA) and their helpers
;;;; expanded, MXCSR bound to its reset value and FPX to 0, then X86-FP-END, whose #XM it checks cannot be
;;;; taken under the reset value (every value of the flags tried) and leaves out. X86-MXCSR-FLAGS, the one
;;;; function in it, is written as the places x86's float mode declares for the flags (fpmode.lisp's
;;;; :exceptions :sticky), checked equal to it on each flag.
;;;;
;;;; Beside the body, the tile says what fpflags.lisp's cover needs: :flags-of the operation (OP FMT RM),
;;;; :flag-args its operands as the body names them, :flag-layout where each of core's flags is in the
;;;; word ((core-bit . mxcsr-bit) ...), :tininess when the form detects it (x86: after rounding); and for the
;;;; emitter :status-reset, the value it loads MXCSR with. A form with embedded rounding (an EVEX {er})
;;;; records no flag: it has no flag tile.
;;;;
;;;; The glue's status goals (glue.lisp: MXCSR loaded from a state word, stored into one) take their forms
;;;; from X86-64-STATUS-FORMS: each form whose body reads or writes MXCSR and nothing else, over one 32-bit
;;;; memory operand (LDMXCSR, STMXCSR, their VEX twins), its effects read by symexec. A flag tile's price
;;;; (X86-FP-FLAGS-COST) is its form's, each float operand's move into an XMM register, the reset value put in
;;;; the scratch word (a constant, a store), MXCSR loaded, stored and the word loaded back.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defun x86-flag-mode () (float-mode 'isa.x86::x86))

  (defun x86-flag-layout ()
    "((core-bit . mxcsr-bit) ...) of core's five IEEE flags (fpflags.lisp's *FFLAG-BITS*), from x86's
     declared float mode (:exceptions :sticky), each checked against the description's X86-MXCSR-FLAGS"
    (let ((sticky (getf (getf (x86-flag-mode) :exceptions) :sticky)))
      (loop for (name . b) in *fflag-bits*
            collect (let ((at (second (assoc name sticky))))
                      (unless (and at (eql (isa.x86::x86-mxcsr-flags (ash 1 b)) (ash 1 at)))
                        (error "x86's declared ~S flag at ~S is not X86-MXCSR-FLAGS' ~S" name at
                               (isa.x86::x86-mxcsr-flags (ash 1 b))))
                      (cons b at)))))

  (defun x86-flag-expand (x layout)
    "X, a float form's body, with each macro of x86's description expanded and X86-MXCSR-FLAGS written as
     LAYOUT's places"
    (cond ((atom x) x)
          ((eq (car x) 'quote) x)
          ((eq (car x) 'isa.x86::x86-mxcsr-flags)
           (fflags-moved-up (x86-flag-expand (second x) layout) layout))
          ((and (symbolp (car x)) (eq (symbol-package (car x)) (find-package :isa.x86)) (macro-function (car x)))
           (x86-flag-expand (macroexpand-1 x) layout))
          ((symbolp (car x)) (cons (car x) (mapcar (lambda (y) (x86-flag-expand y layout)) (cdr x))))
          (t (mapcar (lambda (y) (x86-flag-expand y layout)) x))))

  (defun fflags-moved-up (f layout)
    "core's flags word F with each flag at the place LAYOUT gives ((core-bit . host-bit) ...): for each
     distance, F masked and shifted up by it"
    (let ((groups nil))
      (dolist (l layout)
        (let* ((d (- (cdr l) (car l))) (g (assoc d groups)))
          (if g (setf (cdr g) (logior (cdr g) (ash 1 (car l)))) (push (cons d (ash 1 (car l))) groups))))
      (cons 'logior (mapcar (lambda (g) (if (= (car g) 0) `(logand ,f ,(cdr g)) `(ash (logand ,f ,(cdr g)) ,(car g))))
                            (sort groups #'< :key #'car)))))

  (defun x86-flag-end (mx fpx reset flag-bits)
    "X86-FP-END expanded, with its #XM left out once no value of FPX's FLAG-BITS low bits takes it under
     MXCSR's RESET value; an error where one does"
    (labels ((walk (x)
               (cond ((atom x) x)
                     ((and (eq (car x) 'when)
                           (find-if (lambda (f) (and (consp f) (eq (car f) 'raise))) (cddr x)))
                      (if (loop for k below (ash 1 flag-bits)
                                never (eval `(let ((,mx ,(logior reset k)) (,fpx ,k)) ,(second x))))
                          nil
                          (error "x86's #XM under MXCSR's reset value ~X" reset)))
                     (t (mapcar #'walk x)))))
      (walk (x86-flag-expand '(isa.x86::x86-fp-end) nil))))

  (defun x86-flag-word (f layout)
    "MXCSR after form F under its reset value, its flags cleared (the header), over F's operands; nil where
     symexec does not follow F's body"
    (let* ((mx (find-symbol "MXCSR" :isa.x86)) (fpx (find-symbol "FPX" :isa.x86))
           (reset isa.x86::+mxcsr-reset+)
           (bits (1+ (reduce #'max (mapcar #'second (getf (getf (x86-flag-mode) :exceptions) :sticky)))))
           (out (gensym "MXCSR"))
           (body `((let ((,mx ,reset) (,fpx 0))
                     ,@(x86-flag-expand (isa.x86:x86f-body f) layout)
                     ,(x86-flag-end mx fpx reset bits)
                     (setq ,out ,mx)))))
      (let ((w (symexec body (mapcar (lambda (o) (cons (first o) (first o))) (isa.x86:x86f-operands f)))))
        (unless (or (assoc :unsupported w) (some (lambda (x) (eq (cdr x) :unknown)) w))
          (let ((v (cdr (assoc out w))))
            (and v (simp v)))))))

  (defun x86-flag-tile (tl layout)
    "the flag tile (the header) of TL, a scalar float tile on general registers (:xmm FORM) whose body is
     x86's exact value of a sum, difference, product, quotient, root or fused multiply-add, or a conversion
     to an integer or from one (CVTTSD2SI, CVTSI2SD: its flags whatever its value is, an integer operand
     read from its general register); nil for another"
    (let* ((op (getf tl :op))
           (params (getf tl :params))
           (widths (getf tl :widths))
           (b (getf tl :body))
           (cvt (mentions-p b '(fcvt-to-int int-to-f))))
      (when (and (consp op) (eq (car op) :xmm)
                 (or (and (getf tl :exact) (every #'identity widths) (mentions-p b '(fadd fsub fmul fdiv fsqrt ffma)))
                     cvt))
        (let* ((f (isa.x86:find-x86-form (second op)))
               (h (and f (x86-flag-word f layout))))
          (when (and h (mentions-p h '(fflags)))
            ;; the form's operands as the scalar tile reads them: a double its register, a single its low 32 bits
            (let* ((h (simp (sublis (loop for p in params for w in widths when (eql w 64) collect (cons `(wrap 64 ,p) p))
                                    h :test #'equal)))
                   (fl (let ((found nil))
                         (labels ((walk (x)
                                    (when (consp x)
                                      (if (eq (car x) 'fflags) (pushnew x found :test #'equal) (mapc #'walk x)))))
                           (walk h))
                         (and (= (length found) 1) (first found))))
                   (parts (and fl (fflags-parts fl))))
              (when (and parts (eq (fifth parts) :after)
                         (every (lambda (a) (or (member a params)
                                                (and (consp a) (eq (car a) 'wrap) (eql (second a) 32) (member (third a) params))
                                                ;; an integer converted, sign-extended from its register's low bits
                                                (and (consp a) (eq (car a) 'sext) (member (second a) '(32 64))
                                                     (member (third a) params))))
                                (third parts))
                         (= (length (remove-duplicates (third parts) :test #'equal)) (length (third parts)))
                         (every (lambda (s) (or (member s params) (member s '(fadd fsub fmul fdiv fsqrt ffma fcvt-to-int int-to-f))))
                                (flatten-symbols-of h)))
                (list :op (list :fpflags (second op)) :rkind :i64 :params params
                      :okinds (mapcar (lambda (p) (declare (ignore p)) :i64) params)
                      :widths widths :rwidth 32 :body h :exact t
                      :flags-of (second parts) :flag-args (third parts) :flag-layout layout
                      :tininess (getf (x86-flag-mode) :tininess) :status-reset isa.x86::+mxcsr-reset+))))))))

  (defun flatten-symbols-of (x)
    "the non-keyword symbols X reads as values (a form's operands), not its operators"
    (cond ((and (symbolp x) x (not (keywordp x)) (not (eq x t))) (list x))
          ((and (consp x) (not (eq (car x) 'quote))) (remove-duplicates (mapcan #'flatten-symbols-of (copy-list (cdr x)))))
          (t nil)))

  (defvar *x86-flag-tiles* nil "(scalar gpr tiles . flag tiles): X86-FLAG-TILES' answer")

  (defun x86-flag-tiles ()
    "the flag tiles (the header) of the scalar float forms on general registers the build CPU runs"
    (let ((gpr (x86-scalar-gpr-tiles)))
      (unless (eq (car *x86-flag-tiles*) gpr)
        (let ((layout (x86-flag-layout)))
          (setq *x86-flag-tiles* (cons gpr (remove nil (mapcar (lambda (tl) (x86-flag-tile tl layout)) gpr))))))
      (cdr *x86-flag-tiles*)))

  ;; ---- the status forms, a flag tile's price and schedule ------------------------------------------------

  (defvar *x86-status-forms* nil "X86-64-STATUS-FORMS' answer")

  (defun x86-64-status-forms ()
    "(name params effects) of each x86-64 form the build CPU runs whose body reads or writes MXCSR and
     nothing else, over one 32-bit memory operand (glue.lisp's status goals)"
    (or *x86-status-forms*
        (setq *x86-status-forms*
              (let ((mx (find-symbol "MXCSR" :isa.x86)) (out nil))
                (dolist (f (isa.x86:x86-form-list) (nreverse out))
                  (let ((ops (isa.x86:x86f-operands f)) (b (isa.x86:x86f-body f)))
                    (when (and b (null (isa.x86:x86f-float f)) (isa.x86:x86-form-host-p f) (mentions-p b (list mx))
                               (= (length ops) 1) (eq (third (first ops)) 'isa.x86::mem) (eql (fourth (first ops)) 32))
                      (let ((p (first (first ops))))
                        (multiple-value-bind (w env) (symexec b (list (cons p p) (cons mx mx)))
                          (let ((effects nil))
                            (dolist (x w)
                              (cond ((and (eq (car x) mx) (eq (cdr x) p)) (push (cons :status (list :mem 32 p)) effects))
                                    (t (setq effects :other))))
                            (dolist (e env)
                              (unless (or (eq effects :other) (eq (second e) (first e)))
                                (cond ((and (eq (first e) p) (eq (second e) mx))
                                       (push (cons (list :mem 32 p) :status) effects))
                                      ((and (eq (first e) mx) (eq (second e) p))
                                       (push (cons :status (list :mem 32 p)) effects))
                                      (t (setq effects :other)))))
                            (when (and (consp effects) (= (length effects) 1))
                              (push (list (isa.x86:x86f-name f) (list p) effects) out))))))))))))

  (define-isel-host-entry :x86 :status-forms 'x86-64-status-forms)

  (defun x86-fp-flags-parts (op)
    "the forms a flag tile OP, (:fpflags FORM), runs besides FORM: (moves status-load status-store), MOVES
     each float operand's into an XMM register (nil for an integer operand)"
    (let* ((tile (x86-tile-of-op op))
           (host (isel-host :x86)))
      ;; an integer operand (a conversion from one, :widths nil) is read from its general register: no move
      (list (loop for w in (getf tile :widths)
                  collect (case w (64 'isa.x86::vmovq.xmm.r64/m64) (32 'isa.x86::vmovd.xmm.r32/m32) (t nil)))
            (glue-status-form :status-load host 64)
            (glue-status-form :status-store host 64))))

  (defun x86-fp-flags-cost (op)
    "a flag tile's price (the header)"
    (destructuring-bind (moves load store) (x86-fp-flags-parts op)
      (+ (x86-cost (second op) nil)
         (loop for m in moves when m sum (x86-cost m nil))
         (x86-cost 'isa.x86::mov.r32.imm32 nil) (x86-cost 'isa.x86::mov.r/m32.r32 nil)
         (x86-cost load nil) (x86-cost store nil) (x86-cost 'isa.x86::mov.r32.r/m32 nil))))

  (defun x86-fp-flags-schedule (op deps emit-form)
    "a flag tile's forms for the schedule's model (x86.lisp's MCA), EMIT-FORM of (form deps) giving each
     one's index: the reset value into the scratch word, MXCSR loaded, the operands' moves, the form, MXCSR
     stored and loaded back"
    (destructuring-bind (moves load store) (x86-fp-flags-parts op)
      (let* ((c (funcall emit-form 'isa.x86::mov.r32.imm32 nil))
             (s (funcall emit-form 'isa.x86::mov.r/m32.r32 (list c)))
             (l (funcall emit-form load (list s)))
             (q (funcall emit-form (second op) (cons l (loop for m in moves for d in deps
                                                              collect (if m (funcall emit-form m (list d)) d))))))
        (funcall emit-form 'isa.x86::mov.r32.r/m32 (list (funcall emit-form store (list q))))))))
