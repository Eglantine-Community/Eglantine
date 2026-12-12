;;;; agc.lisp - the AGC Block II as an isel host: its tiles, from the DEFAGC semantics, for any guest.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The host layer of src/isa/agc (docs/isa.md, "As a host"), as the F8's
;;;; (f8.lisp): A is a fixed register (DEFREGS a, the place (:rf a)), the
;;;; kind :a. GUEST-WRITES of each instruction gives what it writes:
;;;;
;;;;   - the MCT count and the reset of the extracode switch are the step's
;;;;     bookkeeping; the calls of the pure helpers of the bodies (AGC-READ,
;;;;     ADD1C, NEG16, CORRECT, OVF16) are no effects;
;;;;   - "Set c(K) = b(K), re-editing" ([M9]) is the write
;;;;     (agc-write cpu k (agc-read cpu k)): it stores what it read, which
;;;;     changes nothing outside the editing registers 0020-0023. The tile
;;;;     is then defined only for K outside 0020-0023: its body is
;;;;     (if (<= 16 k 19) (undefined) value), and the cover takes it only
;;;;     where the guard is false (a known K);
;;;;   - what is left must be one write, to A. A channel read (READ, RAND,
;;;;     ROR, RXOR) is I/O, not a value of the operands: no tile;
;;;;   - an extracode tile runs after an EXTEND: AGC-PLAN-CODE puts it, and
;;;;     the tile costs its MCT and 1 more.
;;;;
;;;; A tile's operands: A when it reads A, and its fields (k: (:field 12) or
;;;; (:field 10)); the word at K is a call of AGC-READ in the body. No
;;;; hand-written selector: the tiles are the instructions.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(agc-insn-result agc-tiles agc-host agc-plan-code))

  (defparameter *agc-a* '(:rf isa.agc::a) "the place of A in GUEST-WRITES")

  (defparameter *agc-pure* '(isa.agc:agc-read isa.agc::add1c isa.agc::neg16 isa.agc::correct isa.agc::ovf16
                             isa.agc:agc-mct)
    "the functions of the bodies whose calls have no effect")

  (defun agc-bookkeeping-p (w)
    (let ((key (car w)))
      (or (and (eq (car key) :effect) (member (second key) *agc-pure*))
          (and (eq (car key) :place) (consp (second key))
               (member (car (second key)) '(isa.agc:agc-mct isa.agc:agc-ext))))))

  (defun agc-write-back-p (w)
    "is W the write back of a read: (agc-write cpu k (agc-read cpu k))?"
    (let ((key (car w)) (e (cdr w)))
      (and (equal key '(:effect isa.agc:agc-write)) (consp e) (eq (car e) 'isa.agc:agc-write)
           (equal (fourth e) (list 'isa.agc:agc-read (second e) (third e))))))

  (defun agc-insn-result (insn)
    "-> the place INSN writes (A), its value, and the guard under which the
     value is not all it does (K an editing register); nil when it is no tile"
    (let* ((w (guest-writes insn (guest-assumptions insn)))
           (w (and (listp w) (every #'consp w) (latest-writes w)))
           (w (remove-if #'agc-bookkeeping-p w))
           (back (find-if #'agc-write-back-p w))
           (rest (remove-if #'agc-write-back-p w)))
      (when (= (length rest) 1)
        (let ((key (car (first rest))) (e (cdr (first rest))))
          (when (and (not (eq e :unknown)) (equal key (list :place *agc-a*))
                     (not (tree-has 'isa.agc::agc-read-channel e))
                     (not (reads-other-state-p (subst 'a *agc-a* e :test #'equal))))
            (values key e (and back (let ((k (third (cdr back)))) `(and (>= ,k 16) (<= ,k 19))))))))))

  (defun agc-extra-p (name)
    (isa.agc:agc-op-extra (find name (isa.agc:agc-ops) :key #'isa.agc:agc-op-name)))

  (defun agc-tile (insn)
    "the tile of AGC instruction INSN, from its semantics, or nil"
    (multiple-value-bind (key e guard) (agc-insn-result insn)
      (when key
        (let* ((body (simp e))
               (reads-a (tree-has *agc-a* body))
               (imms (loop for f in (insn-fields insn) when (tree-has (first f) body) collect f))
               (body (if reads-a (subst 'a *agc-a* body :test #'equal) body)))
          (list :op (insn-name insn)
                :rkind :a
                :params (append (and reads-a '(a)) (mapcar #'first imms))
                :okinds (append (and reads-a '(:a)) (mapcar (lambda (f) (list :field (third f))) imms))
                :body (if guard `(if ,guard (undefined) ,body) body)
                :clobbers nil
                :traps nil)))))

  (defvar *agc-tiles* nil)

  (defun agc-tiles ()
    "the tiles of the AGC"
    (or *agc-tiles* (setq *agc-tiles* (remove nil (mapcar #'agc-tile (isa-insn-list 'isa.agc:agc))))))

  (defun agc-leaf-p (expr kind fields)
    "is EXPR a free operand of KIND: A for :a, or a field or constant that fits (:field w)"
    (if (eq kind :a)
        (equal expr *agc-a*)
        (insn-leaf-p expr kind fields)))

  (defun agc-tile-cost (op)
    "the MCT of OP, and 1 more for the EXTEND of an extracode"
    (let ((o (find op (isa.agc:agc-ops) :key #'isa.agc:agc-op-name)))
      (+ (isa.agc:agc-op-mct o) (if (isa.agc:agc-op-extra o) 1 0))))

  (defun agc-host ()
    "the host table (tile.lisp) of the AGC"
    (list :tiles #'agc-tiles
          :leaf-p #'agc-leaf-p
          :cost (lambda (op kind) (declare (ignore kind)) (agc-tile-cost op))
          :operand (lambda (kind x) (if (eq kind :a) `(wrap 16 ,x) (insn-operand-value kind x)))))

  (defun agc-plan-code (plan)
    "the instructions of PLAN in the order they run: ((op operand ...) ...),
     an EXTEND before each extracode. An operand of kind :a is the plan
     before it, whose result is in A"
    (if (eq (car plan) :leaf)
        nil
        (let ((code nil) (vals nil))
          (loop for k in (fourth plan) for sp in (nthcdr 4 plan)
                do (if (eq k :a)
                       (setq code (append code (agc-plan-code sp)))
                       (push (second sp) vals)))
          (append code (and (agc-extra-p (second plan)) (list (list 'isa.agc::extend)))
                  (list (cons (second plan) (nreverse vals))))))))
