;;;; fpflags.lisp - an IEEE operation's flags word: what the prover knows of it, and its spelling from a host's flag tiles.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A guest that keeps IEEE 754's cumulative flags (A64's FPSR: IOC DZC OFC UFC IXC at bits 0-4) writes
;;;; them as (logior FLAGS (fflags OP FMT RM . ARGS)): core's word of the five flags an operation raises
;;;; (src/core/float.lisp, FFLAGS: invalid 1, divide by zero 2, overflow 4, underflow 8, inexact 16), its
;;;; underflow detected before or after rounding as the guest says (:tiny). A host whose float unit keeps
;;;; the same flags in a status word of its own (x86's MXCSR) gives them by its flag tiles (x86flags.lisp):
;;;; a tile's body is that status word after the operation, read from the host's description, with the
;;;; flags at the host's places (its float mode's :exceptions :sticky, src/core/fmode.lisp).
;;;;
;;;; The prover has no IEEE circuits (prove.lisp, "floats"): it reads a flags word (BLAST-FFLAGS) as a
;;;; function of the operation and its operands' bits, one application per operation, mode and operands
;;;; (equal operands give equal flags), with what IEEE 754-2019 says of tininess (7.5): it decides only
;;;; whether the underflow flag is raised. Invalid (7.2), division by zero (7.3), overflow (7.4) and
;;;; inexact (7.6) are the same whether tininess is detected before or after rounding, so the two
;;;; readings of one operation share those four flags and differ at most in underflow. An operation of a
;;;; NaN operand signals invalid where one is signaling, and nothing else (6.2). Where the guest
;;;; detects tininess before rounding, its underflow flag is FEXACT-FLAG-TEST's spelling (fexact.lisp: the
;;;; result inexact and one of its two directed results below the least normal), sampled in the run that
;;;; trusts it; else it is the application's own.
;;;;
;;;; The cover reads a guest's flags word (FP-FLAG-WORD-ALTERNATIVES) as the host's flag tile of the same
;;;; operation, mode and operands, its flags moved from the host's places to core's (a shift and a mask
;;;; for each distance between them); where the guest and the host detect tininess otherwise, the
;;;; underflow flag is the guest's own test, (if (/= (logand FLAGS 8) 0) 8 0), which the cover takes from
;;;; the host's directed results (fexact.lisp's FP-FLAG-ALTERNATIVES) or, on a host with no directed
;;;; rounding, from the result, its flag tile's inexact flag and a residual from a fused multiply-add
;;;; (FP-FLAG-RESIDUAL-ALTERNATIVES, fexact.lisp's FEXACT-RESIDUAL-UNDERFLOW). The cost picks where a host
;;;; has both. The prover spells the guest's flag from its directed results; where the plan has none, it
;;;; also takes the residual spelling as a fact of the flag (FFLAGS-RESIDUAL-FACTS), sampled in the run.
;;;; A guest's test of its invalid, overflow or inexact flag is read through the flag's exact spelling
;;;; (fexact.lisp); where the plan reads the same flag from a flags word of the same operation (a host's flag
;;;; tile), the two are tied (FFLAGS-NOTE-SPELLING), and the flags of a sum, a product and a fused
;;;; multiply-add's factors are those of the operands in either order, as their results (FFLAGS-SWAPPED).

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defparameter *fflag-bits* '((:invalid . 0) (:divzero . 1) (:overflow . 2) (:underflow . 3) (:inexact . 4))
    "each IEEE flag's bit in core's flags word (src/core/float.lisp, +FFLAG-INVALID+ ...)")

  (defvar *prove-fflags* nil
    "((key operands . bits) ...): the flags words the prover read in this question (BLAST-FFLAGS), KEY
     (OP FMT RM) or (fcvt TO FROM RM) with the tininess for the underflow bit's own application")

  (defvar *prove-directed* nil
    "((KEY FORM ENV RESULT W) ...): the guest's results in a directed mode this question read (prove.lisp's
     BLAST-FLOAT), not yet tied to their spelling from the result to nearest (FFLAGS-RESIDUAL-FACTS)")

  (defvar *prove-uf-before* nil
    "((KEY FORM UF ENV HOST) ...): the underflow flags with tininess before rounding this question read
     (BLAST-FFLAGS), not yet tied to their residual spelling (FFLAGS-RESIDUAL-FACTS)")

  (defvar *prove-flag-spellings* nil
    "((KEY OPERANDS BIT FLAG) ...): the invalid, overflow and inexact flags this question read through their
     exact spelling (prove.lisp's BLAST-BOOL: FEXACT-FLAG-TEST, FEXACT-INEXACT-TEST), FLAG the literal, BIT
     its place in BLAST-FFLAGS' four-bit application; not yet tied to the applications of KEY that a flags
     word read (FFLAGS-RESIDUAL-FACTS)")

  (defun fflags-parts (x)
    "X, (fflags OP . ARGS) with a keyword rounding mode, OP fadd fsub fmul fdiv fsqrt ffma (ARGS FMT RM
     . operands) or fcvt (ARGS TO FROM RM operand), :f32 or :f64 -> (OP KEY OPERANDS W TINY): KEY (OP FMT
     RM) or (fcvt TO FROM RM), W the operands' width, TINY :before or :after (none: :after, FFLAGS's);
     nil for another form"
    (when (and (consp x) (eq (car x) 'fflags) (consp (cdr x)) (symbolp (second x)))
      (let* ((op (second x))
             (rest (cddr x))
             (tail (member :tiny rest))
             (tiny (if tail (second tail) :after))
             (args (subseq rest 0 (- (length rest) (length tail)))))
        (cond ((not (member tiny '(:before :after))) nil)
              ((eq op 'fcvt)
               (and (= (length args) 4) (float-width (first args)) (float-width (second args)) (keywordp (third args))
                    (list op (list 'fcvt (first args) (second args) (third args)) (list (fourth args))
                          (float-width (second args)) tiny)))
              ((member op '(fadd fsub fmul fdiv fsqrt ffma))
               (and (>= (length args) 3) (float-width (first args)) (keywordp (second args))
                    (= (length (cddr args)) (case op (fsqrt 1) (ffma 3) (t 2)))
                    (list op (list op (first args) (second args)) (cddr args) (float-width (first args)) tiny)))
              (t nil)))))

  (defun fflags-swapped (key operands)
    "OPERANDS with the first two swapped where KEY's operation commutes in them (a sum, a product, a fused
     multiply-add's factors: IEEE 754-2019 computes the exact result and rounds it once, so its flags are
     the same), else nil; as prove.lisp's FLOAT-ACKERMANN reads the results"
    (and (member (car key) '(fadd fmul ffma)) (cdr operands)
         (list* (second operands) (first operands) (cddr operands))))

  (defun fflags-application (key operands width)
    "the WIDTH bits of the flags application KEY of OPERANDS (vectors): the one this question has for
     equal operands' literals (or swapped ones, FFLAGS-SWAPPED), else fresh, equal to each other one of
     KEY where the operands are, in either order where it commutes (*PROVE-FLOAT-FACTS*)"
    (let* ((swapped (fflags-swapped key operands))
           (same (find-if (lambda (a) (and (equal (first a) key)
                                           (or (every #'lits-equal (second a) operands)
                                               (and swapped (every #'lits-equal (second a) swapped)))))
                          *prove-fflags*)))
      (if same
          (cddr same)
          (let ((bits (bv-input width)))
            (dolist (a *prove-fflags*)
              (when (equal (first a) key)
                (let ((e (float-operands-equal (second a) operands)))
                  (when swapped (setq e (aig-or e (float-operands-equal (second a) swapped))))
                  (push (aig-or (logxor 1 e) (bv-eq (cddr a) bits)) *prove-float-facts*))))
            (push (list* key operands bits) *prove-fflags*)
            bits))))

  (defun run-fflags (x env)
    "(fflags ...) of constant operands (a counterexample run): core's flags word"
    (destructuring-bind (op key args w tiny) (fflags-parts x)
      (declare (ignore op))
      (let ((vals (mapcar (lambda (a)
                            (let ((k (bv-constant (blast a env nil))))
                              (unless k (throw 'prove-run "a float operand that is no constant"))
                              (ldb (byte w 0) k)))
                          args)))
        (bv-const (eval `(fflags ,@key ,@vals :tiny ,tiny))))))

  (defun blast-fflags (x env)
    "the flags word X, (fflags ...) (FFLAGS-PARTS), as the prover reads it (the header): invalid, divide
     by zero, overflow and inexact one application of the operation's, mode's and operands', the same
     for either tininess; underflow FEXACT-FLAG-TEST's spelling where the guest detects tininess before
     rounding and one exists, else an application of its own"
    (when *prove-run* (return-from blast-fflags (run-fflags x env)))
    (destructuring-bind (op key args w tiny) (fflags-parts x)
      (let* ((operands (mapcar (lambda (a) (bv-low (blast a env w) w)) args))
             (four (fflags-application key operands 4))
             (spelled (and (eq tiny :before) (fexact-flag-test `(/= (logand ,x 8) 0))))
             (uf (if spelled
                     (progn (pushnew (second spelled) *prove-exact* :test #'string=)
                            (blast-bool (first spelled) env))
                     (bv-bit (fflags-application (append key (list tiny)) operands 1) 0))))
        ;; its other spelling, from the result and a residual: tied to it once the plan is blasted
        ;; (FFLAGS-RESIDUAL-FACTS)
        (when (and (eq tiny :before) (not (eq op 'fcvt)) (fexact-residual-underflow (append key args)))
          (push (list key (append key args) uf env *prove-host*) *prove-uf-before*))
        ;; IEEE 754-2019 6.2: an operation of a NaN operand signals invalid for a signaling one, and
        ;; nothing else (core's primitives: IEEE-SNAN-FLAGS); a conversion is left free
        (unless (eq op 'fcvt)
          (let ((nan 0) (snan 0) (q (if (= w 64) 51 22)))
            (dolist (v operands)
              (setq nan (aig-or nan (bv-fnan v w))
                    snan (aig-or snan (aig-and (bv-fnan v w) (logxor 1 (bv-bit v q))))))
            (push (aig-or (logxor 1 nan)
                          (aig-and (logxor 1 (aig-xor (bv-bit four 0) snan))
                                   (aig-and (logxor 1 (aig-or (bv-bit four 1) (bv-bit four 2)))
                                            (logxor 1 (aig-or (bv-bit four 3) uf)))))
                  *prove-float-facts*)))
        (bv-make 6 (lambda (i)
                     (case i
                       ((0 1 2) (bv-bit four i))
                       (3 uf)
                       (4 (bv-bit four 3))
                       (t 0)))))))

  (defun fflags-note-underflow (test lit env)
    "TEST, (/= (logand (fflags OP . ARGS :tiny :before) 8) 0) or its negation, blasted to the literal LIT
     (prove.lisp's BLAST-BOOL): its flag noted for FFLAGS-RESIDUAL-FACTS, as BLAST-FFLAGS notes a word's"
    (let ((parts (fexact-flag-parts test)))
      (when parts
        (destructuring-bind (k op tiny negated) parts
          (when (and (eql k 8) (eq tiny :before) (fexact-residual-underflow op))
            (push (list (subseq op 0 3) op (if negated (logxor 1 lit) lit) env *prove-host*) *prove-uf-before*))))))

  (defun fflags-note-spelling (test lit env)
    "TEST, (/= (logand (fflags OP . ARGS) K) 0) or its negation, K the invalid, overflow or inexact flag,
     blasted to the literal LIT through its exact spelling (prove.lisp's BLAST-BOOL): the flag noted for
     FFLAGS-RESIDUAL-FACTS, which ties it to the same flag of a flags word (a host's flag tile) that reads
     the same operation"
    (let ((parts (fexact-flag-parts test)))
      (when parts
        (destructuring-bind (k op tiny negated) parts
          (let ((bit (case k (1 0) (4 2) (16 3) (t nil)))
                (fp (fflags-parts `(fflags ,@op :tiny ,tiny))))
            (when (and bit fp)
              (destructuring-bind (o key args w tn) fp
                (declare (ignore o tn))
                (push (list key (mapcar (lambda (a) (bv-low (blast a env w) w)) args) bit
                            (if negated (logxor 1 lit) lit))
                      *prove-flag-spellings*))))))))

  (defun fflags-residual-facts ()
    "each guest result in a directed mode that this question read, equal to its spelling from the result to
     nearest (fexact.lisp's FEXACT-DIRECTED-FROM-NEAREST), where the plan has no result of that operation
     and mode: such a plan takes it from the tiles to nearest (HOST-DIRECTED-INST). And
     each underflow flag with tininess before rounding that this question read, equal to its spelling from
     the result, inexact and a residual (fexact.lisp's FEXACT-RESIDUAL-UNDERFLOW), an IEEE fact sampled in
     the run, where the plan has no result of its operation in both directed modes: such a plan (from a
     host's round-to-nearest tiles, FP-FLAG-RESIDUAL-ALTERNATIVES) reads the flag that way. A plan with
     the directed results reads it as BLAST-FFLAGS spells it, and needs no more. Called by MITER, once the
     plan is blasted"
    ;; a flag the guest reads through its exact spelling, equal to the same flag of each application of its
    ;; operation on equal operands (swapped where it commutes, FFLAGS-SWAPPED) that a flags word read: the
    ;; spelling is that flag (IEEE 754-2019 7.2, 7.4, 7.6), its exact case sampled in the run. Without it a
    ;; plan that reads the flags word of a host's flag tile (x86flags.lisp) has a flag free of the guest's
    (loop while *prove-flag-spellings*
          do (destructuring-bind (key operands bit flag) (pop *prove-flag-spellings*)
               (let ((swapped (fflags-swapped key operands)))
                 (dolist (a *prove-fflags*)
                   (when (equal (first a) key)
                     (let ((e (float-operands-equal (second a) operands)))
                       (when swapped (setq e (aig-or e (float-operands-equal (second a) swapped))))
                       (push (aig-or (logxor 1 e) (logxor 1 (aig-xor (bv-bit (cddr a) bit) flag)))
                             *prove-float-facts*)))))))
    (loop while *prove-uf-before*
          do (destructuring-bind (key form uf env host) (pop *prove-uf-before*)
               (flet ((planned (rm)
                        ;; a sum's or a difference's (one spells the other with an operand negated)
                        (flet ((op (k) (if (member (car k) '(fadd fsub)) 'fadd (car k))))
                          (find-if (lambda (a) (and (fourth a) (eq (third (first a)) rm)
                                                    (eq (op (first a)) (op key)) (eq (second (first a)) (second key))))
                                   *prove-floats*))))
                 (unless (and (planned :rup) (planned :rdn))
                   (pushnew *fexact-underflow-residual-case* *prove-exact* :test #'string=)
                   (let ((v (let ((*prove-host* host)) (blast-bool (fexact-residual-underflow form) env))))
                     (push (logxor 1 (aig-xor uf v)) *prove-float-facts*))))))
    ;; a guest's directed result where the plan has no directed result of that operation: its spelling from the
    ;; result to nearest (fexact.lisp's FEXACT-DIRECTED-FROM-NEAREST), sampled in the run
    (loop while *prove-directed*
          do (destructuring-bind (key form env result w) (pop *prove-directed*)
               ;; a plan from the tiles to nearest has the host's result to nearest of the operation and no
               ;; directed one (a plan with a directed result has the host's directed tiles)
               (when (flet ((host-in (modes)
                              (find-if (lambda (a) (and (fourth a) (eq (car (first a)) (car key))
                                                        (eq (second (first a)) (second key)) (member (third (first a)) modes)))
                                       *prove-floats*)))
                       (and (host-in '(:rne)) (not (host-in '(:rtz :rup :rdn)))))
                 (pushnew *fexact-directed-case* *prove-exact* :test #'string=)
                 (let ((v (let ((*prove-host* nil)) (bv-low (blast (fexact-directed-from-nearest form) env w) w))))
                   (push (bv-eq (bv-low result w) v) *prove-float-facts*))))))

  ;; ---- the cover: a guest's NaN case of its flags, the operation's own ------------------------------------

  (defun fp-flag-nan-arm-alternatives (expr)
    "EXPR, a guest's flags register after an operation, (if NAN (if (fsnan-p FMT S) (logior F 1) F) (logior F
     FLAGS)): its NaN case (NAN and S tests and choices of FLAGS' operands alone) the invalid flag where an
     operand is signaling, as FLAGS gives it there (6.2, BLAST-FFLAGS) -> ((logior F FLAGS)); nil for another.
     The flags one operation adds, (if NAN (if (fsnan-p FMT S) 1 0) FLAGS) (a lane's, symexec.lisp's
     SX-LANE-WRITES), are the same with F 0, written as 0 or not -> (FLAGS)"
    (when (and (consp expr) (eq (car expr) 'if) (= (length expr) 4))
      (destructuring-bind (test nan-arm tail) (cdr expr)
        (let* ((alone (fflags-parts tail))
               (parts (or alone
                          (and (consp tail) (eq (car tail) 'logior) (= (length tail) 3) (fflags-parts (third tail))))))
          (when (and parts (not (eq (first parts) 'fcvt))
                     (consp nan-arm) (eq (car nan-arm) 'if) (= (length nan-arm) 4))
            (let* ((f (if alone 0 (second tail))) (ops (third parts)) (fmt (second (second parts)))
                   (sn (second nan-arm)))
              (flet ((of-ops (x)
                       ;; X reads FLAGS' operands only, through NaN tests and choices
                       (let ((y (sublis (mapcar (lambda (o) (cons o :operand)) ops) x :test #'equal)))
                         (labels ((ok (z) (cond ((member z '(:operand nil t)) t)
                                                ((keywordp z) t)
                                                ((and (consp z) (member (car z) '(if fnan-p fsnan-p)))
                                                 (every #'ok (cdr z)))
                                                (t nil))))
                           (ok y)))))
                (when (and (consp sn) (eq (car sn) 'fsnan-p) (eq (second sn) fmt)
                           (or (equal (third nan-arm) `(logior ,f 1)) (and (eql f 0) (eql (third nan-arm) 1)))
                           (equal (fourth nan-arm) f)
                           (of-ops test) (of-ops (third sn)))
                  (list (if (and (not alone) (eql f 0)) (third tail) tail))))))))))

  ;; ---- the cover: a flags word from a host's flag tile -------------------------------------------------

  (defvar *host-flag-tiles-cache* nil "(tiles . flag tiles): HOST-FLAG-TILES' answer for *TILE-SOURCE*'s tiles")

  (defun host-flag-tiles ()
    "the flag tiles of *TILE-SOURCE* (a tile with :flags-of: x86flags.lisp's header)"
    (let ((tiles (funcall *tile-source*)))
      (unless (eq (car *host-flag-tiles-cache*) tiles)
        (setq *host-flag-tiles-cache* (cons tiles (remove-if-not (lambda (tl) (getf tl :flags-of)) tiles))))
      (cdr *host-flag-tiles-cache*)))

  (defun fflags-moved (h layout bits)
    "core's flags BITS (a list of *FFLAG-BITS*' bits) of the host status word H, whose flags are at the
     places LAYOUT says ((core-bit . host-bit) ...): for each distance, H shifted down by it and masked"
    (let ((groups nil))
      (dolist (b bits)
        (let* ((at (cdr (assoc b layout))) (d (- at b)) (g (assoc d groups)))
          (if g (setf (cdr g) (logior (cdr g) (ash 1 b))) (push (cons d (ash 1 b)) groups))))
      (let ((parts (mapcar (lambda (g) (if (= (car g) 0) `(logand ,h ,(cdr g)) `(logand (ash ,h ,(- (car g))) ,(cdr g))))
                           (sort groups #'< :key #'car))))
        (if (cdr parts) (cons 'logior parts) (car parts)))))

  (defun host-flag-word (tl args)
    "the flag tile TL's body on the operands ARGS (its :flag-args bound to them): the host's status word"
    (let ((binds (loop for p in (getf tl :flag-args) for a in args
                       collect (cons (if (and (consp p) (eq (car p) 'wrap)) (third p) p) a))))
      (simp (sublis binds (getf tl :body)))))

  (defun fp-flag-word-alternatives (expr)
    "a guest's flags word EXPR, (fflags OP FMT :RM . ARGS) (FFLAGS-PARTS), as the host's flag tile of OP in
     that mode on ARGS (the header): its five flags moved to core's places, or four of them and the
     guest's own underflow test where the host detects tininess otherwise; nil without such a tile"
    (let ((parts (fflags-parts expr)))
      (when parts
        (destructuring-bind (op key args w tiny) parts
          (declare (ignore op w))
          (let ((tl (find-if (lambda (tl) (and (equal (getf tl :flags-of) key) (= (length (getf tl :flag-args)) (length args))))
                             (host-flag-tiles))))
            (when tl
              (let* ((h (host-flag-word tl args))
                     (same (eq tiny (getf tl :tininess)))
                     (bits (loop for (name . b) in *fflag-bits*
                                 unless (and (eq name :underflow) (not same)) collect b))
                     (moved (fflags-moved h (getf tl :flag-layout) bits)))
                (list (if same
                          moved
                          `(logior ,moved (if (/= (logand ,expr 8) 0) 8 0)))))))))))

  ;; ---- the cover: a directed result from a host's round-to-nearest tiles ------------------------------

  (defun host-directed-inst (form)
    "FORM, (fadd|fsub|fmul|fdiv|fsqrt FMT RM . ARGS) with RM :rtz, :rup or :rdn, from the host's tiles of
     round-to-nearest (fexact.lisp's FEXACT-DIRECTED-FROM-NEAREST): its exact tile to nearest, two
     residuals from the binary64 fused multiply-add to nearest (a sum's from its difference tile), the
     conversion tile widening a single. Nil without them. fexact.lisp's HOST-EXACT-FP-INST and fnan.lisp's
     HOST-EXACT-FMT-INST give it where the host has no tile in RM"
    (when (fexact-directed-op-p form)
      (let ((fmt (second form)))
        (fexact-directed-from-nearest
         form
         :nearest (lambda (op x y) (values (host-exact-fmt-inst (if y (list op fmt :rne x y) (list op fmt :rne x)))))
         :widen (if (eq fmt :f32) (lambda (x) (host-exact-fcvt-inst :f64 :f32 :rne x)) #'identity)
         :fma (lambda (x y z) (values (host-exact-fp-inst (list 'ffma :f64 :rne x y z) :rne)))))))

  ;; ---- the cover: underflow before rounding from a host's round-to-nearest tiles -----------------------

  (defun fp-flag-residual-alternatives (expr &key (edge t))
    "EXPR, a choice on a guest's underflow flag with tininess before rounding, (if (/= (logand FLAGS 8) 0)
     YES NO) or its negation, FLAGS (fflags OP FMT RM . ARGS :tiny :before) of a sum, difference, product,
     quotient or root in binary32 or binary64 -> that choice from the host's tiles with no directed
     rounding (fexact.lisp's FEXACT-RESIDUAL-UNDERFLOW): OP's exact tile in RM, the inexact flag of its
     flag tile, and for a product or a quotient the residual from the binary64 fused multiply-add to
     nearest (its operands widened by the conversion tile in binary32). Nil without these tiles. The
     cover prices it against FP-FLAG-ALTERNATIVES' choice from the directed results, where the host has
     both. EDGE nil: without the clause at the least normal (a wrong plan, for tests/isel/fpflags.lisp)"
    (when (and (consp expr) (eq (car expr) 'if) (= (length expr) 4))
      (let ((parts (fexact-flag-parts (second expr))))
        (when parts
          (destructuring-bind (k op tiny negated) parts
            (when (and (eql k 8) (eq tiny :before) (consp op) (member (car op) '(fadd fsub fmul fdiv fsqrt))
                       (member (second op) '(:f32 :f64)) (keywordp (third op)))
              (let* ((key (subseq op 0 3)) (args (cdddr op))
                     (tl (find-if (lambda (tl) (and (equal (getf tl :flags-of) key)
                                                    (= (length (getf tl :flag-args)) (length args))))
                                  (host-flag-tiles)))
                     (r (and tl (host-exact-fmt-inst op))))
                (when r
                  (let ((sp (fexact-residual-underflow
                             op :result r
                                ;; inexact from the flag tile's word, the node the word's other flags
                                ;; read (FP-FLAG-WORD-ALTERNATIVES), so that the plan has one status word
                                :inexact `(/= ,(fflags-moved (host-flag-word tl args) (getf tl :flag-layout) '(4)) 0)
                                :widen (if (eq (second op) :f32)
                                           (lambda (x) (host-exact-fcvt-inst :f64 :f32 :rne x))
                                           #'identity)
                                :fma (lambda (a b c) (host-exact-fp-inst (list 'ffma :f64 :rne a b c) :rne))
                                :yes (if negated (fourth expr) (third expr))
                                :no (if negated (third expr) (fourth expr))
                                :edge edge)))
                    (and sp (list sp))))))))))))
