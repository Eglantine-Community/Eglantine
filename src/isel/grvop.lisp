;;;; grvop.lisp - a guest IR's operations as grv nodes: each covered by grv's kinds and proved by SAT, a list of them a graph.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; grvrules.lisp's other direction. There a grv kind is matched on a back end's forms; here an operation of a
;;;; guest IR (DXIL, SPIR-V, DXBC: its DEFINSN's semantics, a lambda in core's vocabulary) is matched on grv's
;;;; kinds. The guest IR then reaches every back end of grv (grvspv.lisp, grvdxil.lisp, grvrdna.lisp ...) through
;;;; this one cover, where it had a pair a host. All of it at build time (a macro's expansion), never at run time:
;;;;
;;;;   - the tiles: grv's kinds of the sets :base and :lift that have a meaning on u32 and bool operands (a float
;;;;     is its bits), each priced 1;
;;;;   - an operation is matched by OP-MATCH-ON (opmatch.lisp): the cover, else the cheapest single kind, its plan
;;;;     proved equal by SAT under the operation's definedness. The cover also reads the identities of
;;;;     *GRV-OP-REWRITES*, core's forms that no kind spells (a find-first-set, a bit field of a variable count,
;;;;     a negation, an unordered compare), and an operation's CONDs as IFs. An identity is only a way for the
;;;;     cover to look: what it finds is proved, so a wrong identity costs a match, never a wrong plan;
;;;;   - GRV-OPS: a list of operations ((dst op rkind okinds (arg ...)) ...) as the form that builds its graph,
;;;;     a compute graph of one invocation: an argument is a constant (an integer), an earlier DST, or a word of
;;;;     binding B (another symbol: word 0, 1 ... in the order they first appear); each operation its plan's
;;;;     nodes; the last result stored to the word after the inputs. A bool input is its word's being non-zero; a
;;;;     bool result is stored 1 or 0.
;;;;
;;;; A meaning (if C X Y) of no plan is split (GRV-OP-SPLIT): C's plan, and each arm's under its side of C (where
;;;; the other side may leave a kind undefined, a division by 0), made a γ: only the taken arm runs. An operation of
;;;; no plan stops the build, named.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(grv-op-tiles grv-op-plan grv-op-form grv-ops *grv-op-rewrites*))

  (defun grv-op-kind (k) "a guest's kind as grv's: a float is its bits" (if (eq k :f32) :u32 k))

  (defun grv-op-body (body)
    "a kind's meaning as the cover reads it; where it is undefined, (if GUARD (undefined-behavior) DEFINED)"
    (if (and (consp body) (eq (car body) 'if) (equal (third body) '(undefined-behavior)))
        `(if ,(canon (second body)) (undefined-behavior) ,(explicit-conditions (canon (float-literals (fourth body)))))
        (explicit-conditions (canon (float-literals body)))))

  (defvar *grv-op-tiles* nil)

  (defun grv-op-tiles ()
    "grv's kinds of the sets :base and :lift with a meaning on u32, u64 and bool operands, as tiles"
    (or *grv-op-tiles*
        (setq *grv-op-tiles*
              (loop for (name . p) in (grv-kind-list)
                    when (and (getf p :fold) (getf p :params) (member (getf p :set) '(:base :lift))
                              (member (getf p :type) '(:u32 :u64 :bool))
                              (every (lambda (k) (member k '(:u32 :u64 :bool))) (getf p :okinds)))
                      collect (list :op name :rkind (getf p :type) :params (getf p :params)
                                    :okinds (getf p :okinds) :body (grv-op-body (getf p :body)))))))

  (defvar *grv-op-leaves* nil "((param . kind) ...): the operation being matched's operands")

  (defun grv-op-leaf-p (expr kind leaves)
    (if (member expr leaves)
        (eq (cdr (assoc expr *grv-op-leaves*)) kind)
        (and (integerp expr) (<= 0 expr (ecase kind (:bool 1) (:u32 #xFFFFFFFF) (:u64 #xFFFFFFFFFFFFFFFF))))))

  (defun grv-op-unify-hook (pattern subject vars bindings)
    "a kind's (- b) (SHR's count) reads a negative constant shift -n as b = n"
    (if (and (eq (car pattern) '-) (= (length pattern) 2) (member (second pattern) vars) (integerp subject) (< subject 0))
        (unify (second pattern) (- subject) vars bindings)
        :none))

  (defun grv-op-alternatives (expr kind)
    "when SIMP strips the redundant outer (wrap 32 ...) on a 64->32 high-word shift, expose (wrap 32 expr) for hi64"
    (when (and (eq kind :u32) (consp expr) (eq (car expr) 'ash) (eql (third expr) -32))
      (list `(wrap 32 ,expr))))

  (defun grv-op-host ()
    (list :tiles #'grv-op-tiles :leaf-p #'grv-op-leaf-p :cost (lambda (op kind) (declare (ignore op kind)) 1)
          :unify-hook #'grv-op-unify-hook :alternatives #'grv-op-alternatives
          :operand (lambda (kind x) (case kind (:u32 `(wrap 32 ,x)) (:u64 `(wrap 64 ,x)) (t x)))))

  ;; N low ones, spelled as the cover keeps it (a subtraction's wrap is dropped by the simplifier where it is
  ;; positive, and no kind reads the bare subtraction)
  (defun grv-op-mask (n) `(wrap 32 (lognot (wrap 32 (ash #xFFFFFFFF ,n)))))
  ;; the N bits of A at O (O + N <= 32), and a field's top bit; a sign extension is the top bit's exclusive or less
  ;; it (the simplifier drops a wrap inside SEXT, and no kind reads the bare shift)
  (defun grv-op-field (a o n)
    `(if (= (b2i (= ,n 32)) 1) ,a (logand (ash ,a (- (logand ,o 31))) ,(grv-op-mask `(logand ,n 31)))))
  (defun grv-op-top (n) `(wrap 32 (ash 1 (logand (wrap 32 (- ,n 1)) 31))))
  (defun grv-op-insert (i n o b)
    "B with the N low bits of I at O (N and O below 32), the mask cut at bit 31"
    (let ((m `(wrap 32 (ash ,(grv-op-mask n) ,o))))
      `(logior (logand ,b (wrap 32 (lognot ,m))) (logand (wrap 32 (ash ,i ,o)) ,m))))

  (defparameter *grv-op-rewrites*
    `((grv-op-ones () (ones 32) #xFFFFFFFF)
      (grv-op-wrap31 (a) (wrap 31 a) (logand a #x7FFFFFFF))
      (grv-op-clz (a) (clz 32 a) (- 32 (integer-length a)))
      (grv-op-ctz (a) (ctz 32 a) (logcount (logand (wrap 32 (lognot a)) (wrap 32 (- a 1)))))
      (grv-op-sign (a) (b2i (logbitp 31 a)) (b2i (< (sext 32 a) 0)))
      (grv-op-ge (a b) (b2i (>= a b)) (b2i (<= b a)))
      (grv-op-gt (a b) (b2i (> a b)) (b2i (< b a)))
      (grv-op-sgt (a b) (b2i (> (sext 32 a) (sext 32 b))) (b2i (< (sext 32 b) (sext 32 a))))
      (grv-op-sge (a b) (b2i (>= (sext 32 a) (sext 32 b))) (b2i (<= (sext 32 b) (sext 32 a))))
      (grv-op-bits-zero (a o n) (b2i (= (bit-field a o n) 0)) (b2i (= (logand a (wrap 32 (ash (- (ash 1 n) 1) o))) 0)))
      ;; a product's low 32 bits are its operands' (signed or not)
      (grv-op-smul (a b) (wrap 32 (* (sext 32 a) (sext 32 b))) (wrap 32 (* a b)))
      (grv-op-neg (a) (wrap 32 (- (sext 32 a))) (wrap 32 (- 0 a)))
      (grv-op-abs (a) (wrap 32 (abs (sext 32 a))) (if (= (b2i (< (sext 32 a) 0)) 1) (wrap 32 (- 0 a)) a))
      ;; the highest bit set (31 - clz: below 32 where it is asked)
      (grv-op-msb (a) (- 31 (clz 32 a)) (wrap 32 (- 31 (- 32 (integer-length a)))))
      ;; a bool's equality: neither of their exclusive or
      (grv-op-beq (a b) (b2i (= a b)) (logxor (logxor a b) 1))
      ;; a field inserted, its count clamped to the bits above O (Direct3D's bfi): the unclamped mask cut at bit
      ;; 31 is the same (no grv kind: a node has 3 operands, an insert 4)
      (grv-op-bfi (i n o b) (dpb i (byte (if (= (b2i (> (+ n o) 32)) 1) (- 32 o) n) o) b) ,(grv-op-insert 'i 'n 'o 'b))
      ;; a field of N bits at O where O + N <= 32 (SPIR-V's OpBitField*), its counts read mod 32: all 32 bits
      ;; where N is 32; inserted, extracted, or sign-extended
      (grv-op-dpb (i n o b) (dpb i (byte n o) b)
                  (if (= (b2i (= n 32)) 1) i ,(grv-op-insert 'i '(logand n 31) '(logand o 31) 'b)))
      ;; high 32 bits of 32x32->64 unsigned/signed products via 64-bit grv kinds (before general grv-op-bits)
      (grv-op-smulhi (a b) (bit-field (* (sext 32 a) (sext 32 b)) 32 32)
                     (wrap 32 (ash (wrap 64 (* (wrap 64 (sext 32 a)) (wrap 64 (sext 32 b)))) -32)))
      (grv-op-umulhi (a b) (bit-field (* a b) 32 32) (wrap 32 (ash (wrap 64 (* a b)) -32)))
      (grv-op-bits (a o n) (bit-field a o n) ,(grv-op-field 'a 'o 'n))
      (grv-op-sbits (a o n) (if (= (b2i (and (> n 0) (logbitp (1- n) (bit-field a o n)))) 1)
                                (wrap 32 (- (bit-field a o n) (ash 1 n)))
                                (bit-field a o n))
                    (if (= (b2i (= n 0)) 1) 0
                        (wrap 32 (- (logxor ,(grv-op-field 'a 'o 'n) ,(grv-op-top 'n)) ,(grv-op-top 'n)))))
      ;; a float's NaN: unequal to itself; canonical qNaN32 as its bit pattern
      (grv-op-fdefault-nan () (fdefault-nan :f32) #x7FC00000)
      (grv-op-nan (a) (b2i (fnan-p :f32 a)) (logxor (feq :f32 a a) 1))
      (grv-op-or-nan (a b) (b2i (or (fnan-p :f32 a) (fnan-p :f32 b)))
                     (logior (logxor (feq :f32 a a) 1) (logxor (feq :f32 b b) 1)))
      (grv-op-unord (a b) (funord :f32 a b) (logior (logxor (feq :f32 a a) 1) (logxor (feq :f32 b b) 1)))
      (grv-op-not (a) (- 1 a) (logxor a 1)))
    "identities of core's vocabulary the cover reads (DEFREWRITE's form); every plan is proved, not these")

  (defun grv-op-ifs (x)
    "X with its CONDs as nested IFs (the cover reads IF)"
    (cond ((atom x) x)
          ((eq (car x) 'cond)
           (let ((c (second x)))
             (cond ((null c) nil)
                   ((eq (first c) t) (grv-op-ifs (second c)))
                   (t `(if ,(grv-op-ifs (first c)) ,(grv-op-ifs (second c)) ,(grv-op-ifs (cons 'cond (cddr x))))))))
          (t (mapcar #'grv-op-ifs x))))

  (defvar *grv-op-plans* nil "(((lambda rkind okinds) . plan) ...): the plans found")

  (defun grv-op-plan (lam rkind okinds)
    "the plan of the operation LAM (a lambda in core's vocabulary, its result RKIND, operands OKINDS: :u32 :f32
     :bool) on grv's kinds, proved; nil when none"
    (let* ((key (list lam rkind okinds)) (e (assoc key *grv-op-plans* :test #'equal)))
      (if e
          (cdr e)
          (let* ((oks (mapcar #'grv-op-kind okinds))
                 (*grv-op-leaves* (mapcar #'cons (second (canon (let-inline lam))) oks))
                 (*rewrites* (append *rewrites* *grv-op-rewrites*))
                 (plan (or (multiple-value-bind (c p status)
                               (op-match-on (grv-op-ifs lam) (grv-op-kind rkind) oks (grv-op-host))
                             (declare (ignore c))
                             (and (eq status :proved) p))
                           (grv-op-split lam rkind okinds))))
            (push (cons key plan) *grv-op-plans*)
            plan))))

  (defun grv-op-split (lam rkind okinds)
    "a meaning (if (= C 1) X Y) of no plan as a decision: C's plan, X's where C holds, Y's where it does not
     (an arm's kind may be undefined on the other's side: a division by 0), each proved -> (:gamma c x y), or nil"
    (let ((l (canon (let-inline (grv-op-ifs lam)))))
      (multiple-value-bind (def assume) (op-strip-undef (explicit-conditions (car (last (cddr l)))))
        (when (and (consp def) (eq (car def) 'if) (= (length def) 4)
                   (consp (second def)) (eq (car (second def)) '=) (eql (third (second def)) 1))
          (let* ((params (second l)) (c (second (second def)))
                 (bad (if assume `(not ,assume) nil))
                 (arm (lambda (off x)
                        (let ((g (if bad `(or ,bad (= ,c ,off)) `(= ,c ,off))))
                          (grv-op-plan `(lambda ,params (if ,g (undefined-behavior) ,x)) rkind okinds))))
                 (cp (grv-op-plan `(lambda ,params ,c) :bool okinds))
                 (xp (and cp (funcall arm 0 (third def))))
                 (yp (and xp (funcall arm 1 (fourth def)))))
            (and yp (list :gamma cp xp yp)))))))

  (defun grv-op-const (x kind)
    (case kind
      (:bool `(grv-make (grv-kind "const") +grv-bool+ ,x 0 0 0 0))
      (:u64 `(grv-const64 ,x))
      (t `(grv "const" :imm ,x))))

  (defun grv-op-form (plan kind leafmap)
    "-> the form of PLAN's result (a result of KIND), and the bindings ((var form) ...) making its nodes, each
     step once; LEAFMAP ((param . form) ...) the operands' nodes"
    (let ((done nil) (binds nil))
      (labels ((emit (p kind)
                 (cond ((eq (car p) :leaf)
                        (let ((x (second p)))
                          (if (integerp x)
                              (grv-op-const x kind)
                              (or (cdr (assoc x leafmap)) (error "grvop: a leaf ~S of no operand" x)))))
                       ((cdr (assoc p done :test #'equal)))
                       ((eq (car p) :gamma)
                        (let ((v (gensym "G")))
                          (push (list v (grv-op-gamma-form p kind leafmap)) binds)
                          (push (cons p v) done)
                          v))
                       (t (let ((v (gensym "G")))
                            (push (list v `(grv ,(second p) ,@(mapcar #'emit (cddddr p) (fourth p)))) binds)
                            (push (cons p v) done)
                            v)))))
        (let ((r (emit plan kind)))
          (values r (reverse binds))))))

  (defun grv-op-arm-form (plan kind leafmap r)
    "region R's nodes of PLAN, its result staged, the region closed"
    (multiple-value-bind (v bs) (grv-op-form plan kind leafmap)
      `(progn (let* ,bs ,@(and bs `((declare (type u32 ,@(mapcar #'first bs))))) (grv-stage 0 ,v))
              (grv-region-close ,r 1))))

  (defun grv-op-gamma-form (plan kind leafmap)
    "the γ of a split plan (:gamma c x y) -> its value's form"
    (destructuring-bind (c x y) (rest plan)
      (multiple-value-bind (cv cbs) (grv-op-form c :bool leafmap)
        (let ((p (gensym "P")) (rt (gensym "T")) (re (gensym "E")))
          `(let* (,@cbs (,p ,cv) (,rt (grv-region-open))
                  (,re (progn ,(grv-op-arm-form x kind leafmap rt) (grv-region-open))))
             (declare (type u32 ,@(mapcar #'first cbs) ,p ,rt ,re))
             ,(grv-op-arm-form y kind leafmap re)
             (grv-out (grv-gamma ,p ,rt ,re) 0 ,(if (eq kind :bool) '+grv-bool+ '+grv-u32+)))))))

  (defun grv-ops-form (ops lambda-of binding)
    "the form building the graph of OPS (GRV-OPS); LAMBDA-OF (op rkind okinds) gives an operation's lambda"
    (let ((env nil) (binds nil) (loads nil) (s0 (gensym "S")) (last nil) (last-kind nil))
      (flet ((operand (a kind)
               (cond ((integerp a) (grv-op-const (ldb (byte 32 0) a) kind))
                     ((cdr (assoc a env)))
                     (t (let ((ld (gensym "L")) (v (gensym "V")))
                          (push (list ld `(grv "load" ,s0 (grv "const" :imm ,(* 4 (length loads))) :imm ,binding)) binds)
                          (push ld loads)
                          (push (list v (if (eq kind :bool) `(grv "ne" ,ld (grv "const" :imm 0)) ld)) binds)
                          (push (cons a v) env)
                          v)))))
        (dolist (o ops)
          (destructuring-bind (dst op rkind okinds args) o
            (let* ((lam (funcall lambda-of op rkind okinds))
                   (plan (and lam (grv-op-plan lam rkind okinds))))
              (unless plan
                (error "grvop: the operation ~S ~S ~S has no plan on grv's kinds" op rkind okinds))
              (let ((leafmap (mapcar (lambda (p a k) (cons p (operand a k)))
                                     (second (canon (let-inline lam))) args okinds)))
                (multiple-value-bind (r bs) (if (eq (car plan) :leaf)
                                                (values (cdr (assoc (second plan) leafmap)) nil)
                                                (grv-op-form plan (grv-op-kind rkind) leafmap))
                  (setq binds (append (reverse bs) binds))
                  (push (cons dst r) env)
                  (setq last r last-kind rkind))))))
        (let ((v (if (eq last-kind :bool) `(grv "select" ,last (grv "const" :imm 1) (grv "const" :imm 0)) last))
              (ls (reverse loads)))
          `(let* ((,s0 (grv "state0" :imm ,binding)) ,@(reverse binds))
             (declare (type u32 ,s0 ,@(mapcar #'first binds)) (ignorable ,s0))
             (grv-stage 0 ,s0)
             ,@(loop for l in ls for k from 1 collect `(grv-stage ,k ,l))
             (grv-root (grv "store" (grv-join ,(1+ (length ls))) (grv "const" :imm ,(* 4 (length ls))) ,v
                            :imm ,binding))
             nil))))))

(defmacro grv-ops (ops lambda-of &key (binding 0))
  "the graph of the guest operations OPS ((dst op rkind okinds (arg ...)) ...), LAMBDA-OF (a function at build time:
   op rkind okinds -> the operation's lambda) giving their meanings: inputs at the words of binding BINDING, the
   last result after them; GRV-RESET first, its root given"
  (grv-ops-form ops lambda-of binding))
