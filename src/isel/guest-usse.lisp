;;;; guest-usse.lisp - the USSE's semantics read as lane maps: what both roles (guest and host) match.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A USSE operation whose DEFUSSE body writes a lane map of its sources,
;;;;   (usse-vec-write (fmap (a b) (fmul :f32 :rne a b) (usse-src 2) (usse-src 3)))
;;;; is, read here, a lane body (the core vocabulary, LANE-MAP) over lane
;;;; variables, with the operand forms (USSE-SRC, USSE-SRCC, USSE-SRCN,
;;;; VBW-SRC) as its arguments and the result's lane kind: :f32 for a float
;;;; destination (USSE-VEC-WRITE), :u32 for an integer one (USSE-INT-WRITE),
;;;; :any for a move (USSE-ANY-WRITE, the destination's type). One reading
;;;; for both directions:
;;;;
;;;;   guest  the USSE -> core:grv front end covers these bodies with grv's kinds
;;;;          (ussegrv.lisp)
;;;;   host   the USSE host layer makes its tiles of them (usse.lisp): another
;;;;          guest's lane maps, or the presenter's, covered by USSE operations
;;;;
;;;; files.cmake loads this file before the pairs whose guest is the USSE and
;;;; before the USSE host layer.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(usse-lane-map usse-lane-map-static usse-static-of usse-lane-kind usse-lane-write usse-lane-leaf-p))

  (dolist (m '("USSE-SRC" "USSE-SRCC" "USSE-SRCN" "VBW-SRC" "USSE-VEC-WRITE" "USSE-INT-WRITE" "USSE-ANY-WRITE"
               "USSE-PRED-WRITE"))
    (pushnew m *vocabulary-macros* :test #'string=))

  (defparameter *usse-writes* '("USSE-VEC-WRITE" "USSE-INT-WRITE" "USSE-ANY-WRITE" "USSE-PRED-WRITE")
    "the write forms of the bodies")

  (defun usse-lane-fmap (form)
    "FMAP forms as the VMAP they are"
    (cond ((atom form) form)
          ((eq (car form) 'quote) form)
          ((eq (car form) 'fmap) (usse-lane-fmap (macroexpand-1 form)))
          (t (mapcar #'usse-lane-fmap form))))

  (defun usse-lane-leaf-p (x)
    "an operand form of the USSE's bodies"
    (and (consp x) (member (symbol-name (car x)) '("USSE-SRC" "USSE-SRCC" "USSE-SRCN" "VBW-SRC") :test #'string=)))

  (defun usse-write-form-p (x)
    (and (consp x) (symbolp (car x)) (member (symbol-name (car x)) *usse-writes* :test #'string=)))

  (defun usse-lane-write (body)
    "the write form of a body, (USSE-VEC-WRITE v), (USSE-INT-WRITE v), (USSE-ANY-WRITE v) or
     (USSE-PRED-WRITE n c v), wherever it is in BODY, or nil"
    (cond ((atom body) nil)
          ((usse-write-form-p body) body)
          (t (some #'usse-lane-write body))))

  (defun usse-write-value (w)
    "the vec4 a write form writes"
    (car (last w)))

  (defun usse-lane-kind (insn)
    "the lane kind of INSN's result: :f32, :u32, :any (a move: the destination's type), :pred (a 0 or 1 lane
     into a predicate register), or nil when it writes no lane map"
    (let ((w (usse-lane-write (insn-body insn))))
      (and w (let ((n (symbol-name (car w))))
               (cond ((string= n "USSE-VEC-WRITE") :f32) ((string= n "USSE-ANY-WRITE") :any)
                     ((string= n "USSE-PRED-WRITE") :pred) (t :u32))))))

  ;; A decoded operand's type (USSE-OPS's slot K) is fixed for each word: the decode reads only the word.
  ;; So, when one word is translated, it is a static leaf as a field is (the maintainer chose, round 3 a).
  (defparameter *usse-static-leaves*
    (loop for k below 6 collect (canon `(aref (isa.usse::uo-type (isa.usse::usse-ops isa.usse::cpu)) ,k)))
    "the forms of the decoded operand state that one word fixes")

  (defun usse-insn-fields (insn)
    (mapcar (lambda (f) (cons (first f) (third f))) (insn-fields insn)))

  ;; The decoded types are not free: the decode gives them from the fields (VTST's sources are floats for
  ;; ALU select 0 only). The relation comes from the decode itself, run at build time (the maintainer
  ;; chose (a3)): the rows of LANE-TILINGS' STATIC-OF. Enumerated are the fields the tests read and the
  ;; fields a type they read depends on (a field whose change changes the type, as USSE-ENCODE finds a
  ;; goal's fields); the other fields take the values of a few base words the decode accepts. A word the
  ;; decode refuses is no row: the translator refuses it before its plan.
  (defparameter *usse-row-bits* 14 "at most this many bits of fields enumerated, else no rows (any assignment)")
  (defparameter *usse-row-bases* 4 "how many base words")

  (defun usse-row-word (base fields n)
    "BASE with the values N gives FIELDS (the first field in the low bits)"
    (let ((w base))
      (dolist (f fields w)
        (setq w (dpb (ldb (byte (third f) 0) n) (byte (third f) (second f)) w)
              n (ash n (- (third f)))))))

  (defun usse-row-decode (w)
    "the decoded types of word W, or nil when the decode refuses it"
    (let ((o (isa.usse::usse-enc-decode w)))
      (and (= (isa.usse:usse-exc isa.usse::*usse-enc-cpu*) 0) (copy-seq (isa.usse:uo-type o)))))

  (defun usse-row-bases (insn fields)
    "up to *USSE-ROW-BASES* words of INSN (each with values of FIELDS the decode accepts), the others' fields
     from a fixed pseudo-random sequence"
    (let ((all (isa.usse::usse-enc-fields insn)) (seed 7) (out nil)
          (bits (reduce #'+ (mapcar #'third fields))))
      (flet ((rnd64 () (let ((r 0))
                         (dotimes (i 3 (ldb (byte 64 0) r))
                           (setq seed (mod (+ (* seed 1103515245) 12345) 2147483648) r (logior (ash r 31) seed))))))
        (dotimes (k 64 (nreverse out))
          (let ((w (insn-match insn)) (r (case k (0 0) (1 (ldb (byte 64 0) -1)) (t (rnd64)))))
            (dolist (f all) (setq w (dpb (ldb (byte (third f) (second f)) r) (byte (third f) (second f)) w)))
            (dotimes (i 16)
              (let ((v (usse-row-word w fields (if (< i 2) (* i (1- (ash 1 bits))) (ldb (byte bits 0) (rnd64))))))
                (when (usse-row-decode v) (push v out) (return))))
            (when (>= (length out) *usse-row-bases*) (return (nreverse out))))))))

  (defun usse-static-rows (insn atoms)
    "-> the values of ATOMS (INSN's field names, *USSE-STATIC-LEAVES*) that the decode of INSN's words
     gives, a list of rows (lists in ATOMS' order), or nil (too many fields: any assignment)"
    (let* ((all (isa.usse::usse-enc-fields insn))
           (named (mapcar (lambda (a) (find a all :key #'first)) (remove-if-not #'symbolp atoms)))
           (slots (loop for a in atoms unless (symbolp a) collect (position a *usse-static-leaves* :test #'equal)))
           (rows nil))
      (unless (member nil named)
        (let* ((bases (usse-row-bases insn named))
               (nbits (reduce #'+ (mapcar #'third named)))
               ;; words to find the dependencies from: each base with values of the named fields it accepts
               (probes (let ((seed 11) (out nil))
                         (dolist (b bases out)
                           (dotimes (i 64)
                             (setq seed (mod (+ (* seed 1103515245) 12345) 2147483648))
                             (let ((w (usse-row-word b named (ldb (byte nbits 0) (logxor seed (ash seed -16))))))
                               (when (usse-row-decode w) (pushnew w out)))))))
               ;; the fields a type read depends on: those whose change changes it in a probe
               (deps (remove-if-not
                      (lambda (f)
                        (and (not (member f named))
                             (some (lambda (w)
                                     (let ((ty (usse-row-decode w)))
                                       (some (lambda (v)
                                               (let ((ty2 (usse-row-decode (dpb v (byte (third f) (second f)) w))))
                                                 (and ty ty2 (notevery (lambda (k) (eql (aref ty k) (aref ty2 k))) slots))))
                                             (list (logxor (ldb (byte (third f) (second f)) w) 1)
                                                   (logxor (ldb (byte (third f) (second f)) w) (1- (ash 1 (third f))))))))
                                   probes)))
                      all))
               (fields (append named deps))
               (bits (reduce #'+ (mapcar #'third fields))))
          (when (and bases (<= bits *usse-row-bits*))
            (dolist (base bases)
              (dotimes (n (ash 1 bits))
                (let* ((w (usse-row-word base fields n)) (ty (usse-row-decode w)))
                  (when ty
                    (pushnew (mapcar (lambda (a)
                                       (if (symbolp a)
                                           (let ((f (find a all :key #'first))) (ldb (byte (third f) (second f)) w))
                                           (aref ty (position a *usse-static-leaves* :test #'equal))))
                                     atoms)
                             rows :test #'equal))))))))
      (nreverse rows)))

  (defun usse-static-of (insn)
    "-> INSN's fields, the static leaves and the rows of the atoms (LANE-TILINGS' STATIC-OF)"
    (values (usse-insn-fields insn) *usse-static-leaves* (lambda (atoms) (usse-static-rows insn atoms))))

  (defun usse-write-path (body)
    "-> the write form of BODY and the static tests on the way to it (each true there), the variables of
     the LET and LET* forms on the way replaced by their static values; nil when it is under a static
     choice this reader does not take apart (CASE, COND), or when a test on the way names a variable bound
     to what is not static. A test that is not static is the operand decode's (an OPS- form's result,
     which the translator runs first and refuses on): it is not a choice of the lane body"
    (let ((found nil) (conds nil))
      (labels ((sub (x env) (let ((known (remove-if-not #'cdr env))) (if known (sublis known x) x)))
               (bound-p (x env) (some (lambda (e) (and (null (cdr e)) (mentions-p x (list (car e))))) env))
               (walk (x path env)
                 (cond ((or found (atom x)) nil)
                       ((eq (car x) 'quote) nil)
                       ((usse-write-form-p x)
                        (setq found (sub x env) conds (reverse path)))
                       ((member (car x) '(let let*))
                        (let ((env env))
                          (dolist (b (second x))
                            (let* ((v (and (consp b) (sub (second b) env))) (name (if (consp b) (first b) b)))
                              (walk v path env)
                              ;; a value that is not static stays a variable (nil: not known)
                              (push (cons name (and v (static-p v) v)) env)))
                          (dolist (f (cddr x)) (walk f path env))
                          (when (and found (bound-p found env)) (setq found :unknown))))
                       ((member (car x) '(if when unless))
                        (let ((test (sub (second x) env)))
                          (walk test path env)
                          (if (and (static-p test) (not (bound-p test env)))
                              (let ((yes (if (eq (car x) 'unless) `(not ,test) test))
                                    (no (if (eq (car x) 'unless) test `(not ,test))))
                                (dolist (f (if (eq (car x) 'if) (list (third x)) (cddr x))) (walk f (cons yes path) env))
                                (when (eq (car x) 'if) (walk (fourth x) (cons no path) env)))
                              (dolist (f (cddr x)) (walk f path env)))))
                       ((member (car x) '(case cond ecase typecase))
                        (when (usse-lane-write x) (setq found :unknown)))
                       (t (dolist (f x) (walk f path env))))))
        (walk body nil nil)
        (if (or (null found) (eq found :unknown)) nil (values found conds)))))

  (defun usse-lane-map (insn &key static)
    "-> lane params, the lane body, the source forms of INSN's write, or nil (LANE-MAP of its write);
     STATIC: for a pair that translates one word (its fields and *USSE-STATIC-LEAVES* stay in the body,
     static), with a fourth value, the static tests on the way to the write. Without STATIC (the host
     role's tiles): nil for a body that reads the decode's state or whose write is under a static test"
    (multiple-value-bind (w conds)
        (let ((*field-widths* (usse-insn-fields insn)) (*static-leaves* *usse-static-leaves*))
          (usse-write-path (insn-body insn)))
      (when (and w (or static (and (null conds) (not (mentions-p (canon (usse-write-value w)) '(isa.usse::cpu))))))
        (multiple-value-bind (params body args)
            (lane-map (canon (usse-lane-fmap (usse-write-value w))) (usse-insn-fields insn)
                      :operand-p #'usse-lane-leaf-p :static static)
          (and params (values params body args (mapcar #'canon conds)))))))

  (defun usse-lane-map-static (insn)
    (usse-lane-map insn :static t)))
