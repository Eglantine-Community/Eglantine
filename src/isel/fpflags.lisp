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
;;;; the host's directed results (fexact.lisp's FP-FLAG-ALTERNATIVES).

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defparameter *fflag-bits* '((:invalid . 0) (:divzero . 1) (:overflow . 2) (:underflow . 3) (:inexact . 4))
    "each IEEE flag's bit in core's flags word (src/core/float.lisp, +FFLAG-INVALID+ ...)")

  (defvar *prove-fflags* nil
    "((key operands . bits) ...): the flags words the prover read in this question (BLAST-FFLAGS), KEY
     (OP FMT RM) or (fcvt TO FROM RM) with the tininess for the underflow bit's own application")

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

  (defun fflags-application (key operands width)
    "the WIDTH bits of the flags application KEY of OPERANDS (vectors): the one this question has for
     equal operands' literals, else fresh, equal to each other one of KEY where the operands are
     (*PROVE-FLOAT-FACTS*)"
    (let ((same (find-if (lambda (a) (and (equal (first a) key) (every #'lits-equal (second a) operands)))
                         *prove-fflags*)))
      (if same
          (cddr same)
          (let ((bits (bv-input width)))
            (dolist (a *prove-fflags*)
              (when (equal (first a) key)
                (push (aig-or (logxor 1 (float-operands-equal (second a) operands)) (bv-eq (cddr a) bits))
                      *prove-float-facts*)))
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

  ;; ---- the cover: a guest's NaN case of its flags, the operation's own ------------------------------------

  (defun fp-flag-nan-arm-alternatives (expr)
    "EXPR, a guest's flags register after an operation, (if NAN (if (fsnan-p FMT S) (logior F 1) F) (logior F
     FLAGS)): its NaN case (NAN and S tests and choices of FLAGS' operands alone) the invalid flag where an
     operand is signaling, as FLAGS gives it there (6.2, BLAST-FFLAGS) -> ((logior F FLAGS)); nil for another"
    (when (and (consp expr) (eq (car expr) 'if) (= (length expr) 4))
      (destructuring-bind (test nan-arm tail) (cdr expr)
        (let ((parts (and (consp tail) (eq (car tail) 'logior) (= (length tail) 3) (fflags-parts (third tail)))))
          (when (and parts (not (eq (first parts) 'fcvt))
                     (consp nan-arm) (eq (car nan-arm) 'if) (= (length nan-arm) 4))
            (let* ((f (second tail)) (ops (third parts)) (fmt (second (second parts)))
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
                           (equal (third nan-arm) `(logior ,f 1)) (equal (fourth nan-arm) f)
                           (of-ops test) (of-ops (third sn)))
                  (list tail)))))))))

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
              (let* ((binds (loop for p in (getf tl :flag-args) for a in args
                                  collect (cons (if (and (consp p) (eq (car p) 'wrap)) (third p) p) a)))
                     (h (simp (sublis binds (getf tl :body))))
                     (same (eq tiny (getf tl :tininess)))
                     (bits (loop for (name . b) in *fflag-bits*
                                 unless (and (eq name :underflow) (not same)) collect b))
                     (moved (fflags-moved h (getf tl :flag-layout) bits)))
                (list (if same
                          moved
                          `(logior ,moved (if (/= (logand ,expr 8) 0) 8 0))))))))))))
