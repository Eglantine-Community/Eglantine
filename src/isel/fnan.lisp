;;;; fnan.lisp - a guest's NaN rule on a host's exact float tile, read from the guest's declared float mode.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; fexact.lisp covers a guest float operation whose NaN rule is the host's ("the first NaN operand
;;;; quieted", the PowerPC's) and whose invalid cases are written out before it, through the host's exact
;;;; tile: the host's value X, repaired where X is the host's indefinite NaN and no operand is a NaN. Here
;;;; the guest says its rule in its float mode (src/core/fmode.lisp, DEFFLOAT-MODE), and the repair follows
;;;; the declaration, not a pair:
;;;;
;;;;   - :nan-rule :snan-first (A64's FPProcessNaNs): the first signalling NaN quieted, else the first
;;;;     quiet NaN. It differs from the first operand's only where the first operand is a quiet NaN and the
;;;;     second a signalling one: then the second, quieted. The guest's NaN arm is
;;;;     (fquiet (if (fsnan-p a) a (if (fsnan-p b) b (if (fnan-p a) a b)))) under (or (fnan-p a) (fnan-p b));
;;;;   - :default-nan: the NaN of an invalid operation. A guest that leaves its invalid cases to the
;;;;     primitive (A64: FPAdd's infinity minus infinity is the primitive's default NaN) gives that NaN there,
;;;;     so the repair needs no invalid case written in the guest's value.
;;;;
;;;; The value: X where it is no indefinite NaN, else the operand that is X (a NaN operand quieted), else
;;;; the guest's default NaN (FP-NAN-RULE-VALUE), and the second operand quieted where the first is a quiet
;;;; NaN and the second a signalling one. Binary64 and binary32 operations of one or two operands: the
;;;; host's exact tiles of each (binary64: fexact.lisp's HOST-EXACT-FP-INST; binary32, the ADDSS class:
;;;; HOST-EXACT-SINGLE-TABLE, here). The prover checks each plan against the guest's semantics, as for
;;;; fexact.lisp's rules.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defun fp-fmt-bits (fmt)
    "FMT's (magnitude-mask infinity quiet-bit) as integers"
    (ecase fmt
      (:f32 (list #x7FFFFFFF #x7F800000 #x00400000))
      (:f64 (list #x7FFFFFFFFFFFFFFF #x7FF0000000000000 #x0008000000000000))))

  (defun fp-mode-operands (form)
    "the operands of FORM, (OP FMT MODE . ARGS) of fadd fsub fmul fdiv (two) or fsqrt (one) in :f32 or
     :f64 with a constant MODE; nil for another form"
    (when (and (consp form) (member (second form) '(:f32 :f64)) (keywordp (third form)))
      (let ((args (cdddr form)))
        (case (car form)
          ((fadd fsub fmul fdiv) (and (= (length args) 2) args))
          (fsqrt (and (= (length args) 1) args))
          (t nil)))))

  (defvar *host-exact-single-cache* nil "(tiles . hash-table): HOST-EXACT-SINGLE-TABLE's")

  (defun host-exact-single-entry (tl)
    "when TL is an :exact :i64 tile of a binary32 fadd fsub fmul fdiv fsqrt or ffma whose body is the host's
     NaN rule (each NaN operand in turn quieted), then a constant IND where the operation is invalid, then
     the operation: ((op :f32 mode) :params P :ind IND :body B), P in the operation's operand order; else
     nil (fexact.lisp's HOST-EXACT-FP-ENTRY takes the binary64 ones)"
    (when (and (eq (getf tl :rkind) :i64) (getf tl :exact) (equal (getf tl :widths) (make-list (length (getf tl :params)) :initial-element 32)))
      (let ((b (getf tl :body)) (params (getf tl :params)) (nans nil))
        (labels ((operand-p (x) (or (member x params) (and (consp x) (eq (car x) 'wrap) (eql (second x) 32) (member (third x) params))))
                 (nan-arm (x)
                   (and (consp x) (eq (car x) 'if) (= (length x) 4)
                        (consp (second x)) (eq (car (second x)) 'fnan-p) (eq (second (second x)) :f32)
                        (operand-p (third (second x)))
                        (equal (third x) `(fquiet :f32 ,(third (second x))))
                        (fourth x))))
          (let ((cur b))
            (loop for next = (nan-arm cur) while next
                  do (push (third (second cur)) nans) (setq cur next))
            (setq nans (nreverse nans))
            (when (and nans (consp cur) (eq (car cur) 'if) (= (length cur) 4) (integerp (third cur)))
              (let ((prim (fourth cur)))
                (when (and (consp prim) (member (car prim) '(fadd fsub fmul fdiv fsqrt ffma))
                           (eq (second prim) :f32) (keywordp (third prim))
                           (= (length nans) (case (car prim) (ffma 3) (fsqrt 1) (t 2)))
                           (= (length (remove-duplicates nans :test #'equal)) (length nans))
                           (equal (cdddr prim) nans))
                  (cons (list (car prim) :f32 (third prim))
                        (list :params (mapcar (lambda (x) (if (consp x) (third x) x)) nans)
                              :ind (third cur) :body b))))))))))

  (defun host-exact-single-table ()
    "(op :f32 mode) -> the first exact binary32 tile of *TILE-SOURCE* that computes it"
    (let ((tiles (funcall *tile-source*)))
      (unless (eq (car *host-exact-single-cache*) tiles)
        (let ((ht (make-hash-table :test 'equal)))
          (dolist (tl tiles)
            (let ((e (host-exact-single-entry tl)))
              (when (and e (null (gethash (car e) ht))) (setf (gethash (car e) ht) (cdr e)))))
          (setq *host-exact-single-cache* (cons tiles ht))))
      (cdr *host-exact-single-cache*)))

  (defun host-exact-fmt-inst (form)
    "the host's exact value of FORM, (OP FMT MODE . ARGS), on its operands, and its indefinite NaN:
     (values body ind); nil without such a tile"
    (if (eq (second form) :f64)
        (multiple-value-bind (x ind) (host-exact-fp-inst form (third form)) (values x ind))
        (let ((e (gethash (list (car form) :f32 (third form)) (host-exact-single-table))))
          (if e
              ;; the tile's operands are its parameters' low 32 bits: the guest's operands there
              (values (simp (sublis (mapcar #'cons (getf e :params) (cdddr form)) (getf e :body)))
                      (getf e :ind))
              ;; no tile in a directed mode: the value from the tiles to nearest (fpflags.lisp's
              ;; HOST-DIRECTED-INST), its indefinite NaN the tile's to nearest
              (let* ((near (gethash (list (car form) :f32 :rne) (host-exact-single-table)))
                     (d (and near (member (third form) '(:rtz :rup :rdn)) (host-directed-inst form))))
                (when d (values d (getf near :ind))))))))

  (defun fp-snan-first-arm-p (fmt test nan ops)
    "are TEST and NAN the :snan-first rule of OPS (one or two operands of FMT)?"
    (let ((a (first ops)) (b (second ops)) (w (if (eq fmt :f32) 32 64)))
      (flet ((same (x forms) (member (simp x) (mapcar #'simp forms) :test #'equal)))
        (if b
            (let ((q `(fquiet ,fmt (if (fsnan-p ,fmt ,a) ,a (if (fsnan-p ,fmt ,b) ,b (if (fnan-p ,fmt ,a) ,a ,b))))))
              (and (same test (list `(if (fnan-p ,fmt ,a) (fnan-p ,fmt ,a) (fnan-p ,fmt ,b))))
                   (same nan (list q `(wrap ,w ,q)))
                   t))
            (and (same test (list `(fnan-p ,fmt ,a)))
                 (same nan (list `(fquiet ,fmt ,a) `(wrap ,w (fquiet ,fmt ,a))))
                 t)))))

  (defun fp-mode-nan-alternatives (expr)
    "a guest's binary32 or binary64 operation (if NAN-TEST NAN-ARM OP) whose float mode (*PROVE-ISA*'s,
     DEFFLOAT-MODE) declares the :snan-first NaN rule and a default NaN, as the host's exact tile value
     repaired (the header); nil for any other"
    (let* ((isa *prove-isa*)
           (rule (and isa (float-mode-key isa :nan-rule))))
      (when (and (eq rule :snan-first) (consp expr) (eq (car expr) 'if) (= (length expr) 4))
        (destructuring-bind (test nan tail) (cdr expr)
          (let* ((ops (fp-mode-operands tail))
                 (fmt (and ops (second tail)))
                 (q (and fmt (float-mode-default-nan isa fmt))))
            (when (and ops q (fp-snan-first-arm-p fmt test nan ops))
              (multiple-value-bind (x ind) (host-exact-fmt-inst tail)
                (when x
                  (list (fp-snan-first-repair fmt ops x ind q))))))))))

  (defun fp-snan-first-repair (fmt ops x ind q &optional lane)
    "the :snan-first value of OPS (the header) from the host's exact value X, IND its indefinite NaN and Q
     the guest's default NaN. LANE true: each magnitude compared as a signed lane (below 2^(w-1), the same
     order), as a host's lane compares are"
    (destructuring-bind (mag inf quiet) (fp-fmt-bits fmt)
      (let* ((w (if (eq fmt :f32) 32 64))
             (gt (lambda (m c) (if lane `(> (sext ,w ,m) (sext ,w ,c)) `(> ,m ,c))))
             (v `(if (= ,x ,ind)
                     ,(reduce (lambda (o rest) `(if (= ,o ,ind) ,x ,rest)) ops :from-end t :initial-value q)
                     ,x)))
        ;; a lane's signed compares are left as they are: SIMP drops the SEXT of a value below the sign bit
        (funcall (if lane #'identity #'simp)
                 (if (second ops)
                     (let ((a (first ops)) (b (second ops)))
                       `(if (if ,(funcall gt `(logand ,a ,mag) (1- (logior inf quiet)))
                                (if ,(funcall gt `(logand ,b ,mag) inf)
                                    ,(if lane
                                         `(> (sext ,w ,(logior inf quiet)) (sext ,w (logand ,b ,mag)))
                                         `(< (logand ,b ,mag) ,(logior inf quiet)))
                                    nil)
                                nil)
                            (logior ,b ,quiet)
                            ,(simp v)))
                     (simp v))))))

  (defun fp-lane-mode-nan-alternatives (expr w)
    "FP-MODE-NAN-ALTERNATIVES for a lane of W bits: a guest's binary32 or binary64 lane operation under the
     :snan-first NaN rule (A64's Advanced SIMD, src/isa/a64/vfp.lisp) as the host's exact lane value repaired
     the same way (fexact.lisp's HOST-EXACT-LANE-INST); nil for any other"
    (let* ((isa *prove-isa*)
           (rule (and isa (float-mode-key isa :nan-rule))))
      (when (and (eq rule :snan-first) (consp expr) (eq (car expr) 'if) (= (length expr) 4))
        (destructuring-bind (test nan tail) (cdr expr)
          (let* ((tail (if (and (consp tail) (eq (car tail) 'wrap) (eql (second tail) w)) (third tail) tail))
                 (ops (fp-mode-operands tail))
                 (fmt (and ops (second tail)))
                 (q (and fmt (= w (if (eq fmt :f32) 32 64)) (float-mode-default-nan isa fmt))))
            (when (and ops q (fp-snan-first-arm-p fmt test nan ops))
              (multiple-value-bind (x ind) (host-exact-lane-inst (car tail) fmt (third tail) ops)
                (when x
                  (list (fp-snan-first-repair fmt ops x ind q t)))))))))))
