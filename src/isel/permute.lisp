;;;; permute.lisp - lane moves of any host (byte gathers by a control), read from its own tiles' semantics.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A 128-bit value each of whose bytes is a byte of one other value or 0, by a map known when the guest
;;;; instruction is translated (a byte swap, a rotate or a shift by whole bytes), is a permute: the GOAL is
;;;; that map (PERM-GOAL, PERM-GOAL2). The host's forms that do one are not named. They are the :v128 tiles
;;;; whose body, read lane by lane on symbols (LANE-FIELD), gives each result byte k as a function of byte k
;;;; of a CONTROL operand and of bytes of a DATA operand at positions that the control gives (x86's PSHUFB
;;;; and VPERMB, A64's TBL, the SPU's SHUFB on one table): PERM-GATHER-FORMS.
;;;;
;;;; The LANE MAP of such a form comes from its body by symbolic evaluation, not from a table: result byte k
;;;; is one small expression E_k (the body's bits 8k .. 8k + 7). The bits of the control that E_k reads
;;;; are its constant bit fields (PSHUFB: bits 0 to 3 and 7, so 32 cases, not 256). E_k with each value of
;;;; those bits put in, simplified (SIMP), is a data byte, 0 or neither. That gives the code of each control
;;;; byte and the lowest control byte for each code (PERM-LANE-TABLES). The control for a goal is then found
;;;; byte by byte (PERM-CONTROL), priced as a constant leaf, and the cheapest form wins by the cost model of
;;;; the build (*PLAN-COST*, else *TILE-COST* and *LEAF-COST*). Each plan goes on to the proofs and samples
;;;; of the pair, as every covering does.
;;;;
;;;; A map that depends on a count known at translation is one map per value of the count, and the control a
;;;; choice among their controls (PERM-STATIC-PLAN). A map that depends on a count in a register gets a
;;;; control computed from the count (PERM-DYNAMIC-PLAN): byte k of it is (k * a + b + s * n) modulo 256, or
;;;; that modulo 16, an iota vector plus or less the count splatted. Every value of the count is checked
;;;; against the form's lane tables. A gather of two values is the OR of the gather of each, the other's
;;;; bytes 0 (PERM-SPLIT-COVER).
;;;;
;;;; This replaces the x86 host's gather tables of #1736 (x86vec.lisp, gen/x86tiles.lisp): the tables are
;;;; now cheap enough to make in each process, at the first use, for any host's tiles.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(perm-goal perm-goal2 perm-gather-forms perm-control perm-cover perm-split-cover perm-plan perm-warm))

  ;; ---- the goal: each byte of a value as a byte of an operand, or 0 -------------------------------------

  (defvar *perm-opaque* nil "((subexpression . symbol) ...): the operands PERM-GOAL reads as opaque")

  (defun perm-opaque-operands (x)
    "X with every subexpression that is not a byte-level form (a register, a load ...) as a symbol of
     *PERM-OPAQUE*"
    (cond ((integerp x) x)
          ((and (consp x) (member (car x) '(dpb bit-field wrap ldb logand logior logxor lognot if bswap byte))
                (not (eq (car x) 'quote)))
           (cons (car x) (mapcar #'perm-opaque-operands (cdr x))))
          ((and (consp x) (eq (car x) 'ash) (not (free-symbols-p (third x))))
           (list 'ash (perm-opaque-operands (second x)) (third x)))
          ((and (consp x) (eq (car x) 'rotl) (not (free-symbols-p (fourth x))))
           (list 'rotl (second x) (perm-opaque-operands (third x)) (fourth x)))
          (t (or (cdr (assoc x *perm-opaque* :test #'equal))
                 (let ((v (intern (format nil "OPQ~D" (length *perm-opaque*)) :isel)))
                   (push (cons x v) *perm-opaque*)
                   v)))))

  (defun perm-byte (b widths)
    "B, a byte LANE-FIELD read, without what a LOGIOR of it ORs in that is 0: a 0, a byte of an operand at or
     past its width (WIDTHS: ((operand . width) ...)), which reads as 0"
    (flet ((zero-p (x) (or (eql x 0)
                           (and (consp x) (eq (car x) 'bit-field) (integerp (third x))
                                (let ((w (cdr (assoc (second x) widths)))) (and w (>= (third x) w)))))))
      (if (and (consp b) (eq (car b) 'logior))
          (let ((rest (remove-if #'zero-p (cdr b))))
            (cond ((null rest) 0) ((null (cdr rest)) (first rest)) (t (cons 'logior rest))))
          b)))

  (defun perm-goal-bytes (expr n)
    "-> the 16 source bytes of EXPR, each (i . j) (byte j of operand i) or nil (a byte 0), and its N opaque
     operands, when EXPR reads exactly N opaque operands and each byte is one of theirs or 0; else nil"
    (let* ((*perm-opaque* nil)
           (e (perm-opaque-operands expr))
           (pairs (reverse *perm-opaque*))
           (ops (mapcar #'cdr pairs)))
      (when (= (length ops) n)
        (catch 'not-lanes
          (let ((*lane-field-memo* (make-hash-table :test 'eq)) (map nil)
                ;; an operand's bits from its width up are 0 (a quadword shifted right)
                (us (mapcar (lambda (p) (uwidth (car p))) pairs)))
            (dotimes (k 16)
              (let* ((b (perm-byte (simp (lane-field e (* 8 k) 8 ops nil)) (mapcar #'cons ops us)))
                     (i (and (consp b) (eq (car b) 'bit-field) (position (second b) ops))))
                (cond ((eql b 0) (push nil map))
                      ((and i (integerp (third b)) (eql (fourth b) 8) (= (mod (third b) 8) 0))
                       (let ((u (nth i us)))
                         (cond ((and u (>= (third b) u)) (push nil map))
                               ((< (third b) 128) (push (cons i (floor (third b) 8)) map))
                               (t (throw 'not-lanes nil)))))
                      (t (throw 'not-lanes nil)))))
            (values (nreverse map) (mapcar #'car pairs)))))))

  (defun perm-goal (expr)
    "-> the 16 source bytes of EXPR (byte k from byte j of the one operand: j, or nil for a byte 0) and that
     operand, when EXPR is such a byte gather"
    (multiple-value-bind (map ops) (perm-goal-bytes expr 1)
      (and map (values (mapcar (lambda (m) (and m (cdr m))) map) (first ops)))))

  (defun perm-goal2 (expr)
    "-> the 16 source bytes of EXPR, each (i . j), byte j of operand i (0 or 1), or nil for a byte 0, and the
     two operands, when EXPR is a byte gather of two values (each byte one of theirs or 0), else nil"
    (perm-goal-bytes expr 2))

  ;; ---- the forms: tiles that gather bytes by a control, and their lane maps -------------------------------

  (defconstant +perm-zero+ 16 "a lane table's code of a result byte 0")
  (defconstant +perm-other+ 17 "a lane table's code of a result byte that is no data byte and not 0")

  (defun perm-data-code (b data)
    "the code of B, a result byte simplified: J for byte J of DATA, +PERM-ZERO+ for 0, else +PERM-OTHER+"
    (cond ((eql b 0) +perm-zero+)
          ((and (consp b) (eq (car b) 'bit-field) (eq (second b) data)
                (integerp (third b)) (= (mod (third b) 8) 0) (eql (fourth b) 8) (<= 0 (third b) 120))
           (floor (third b) 8))
          ((and (consp b) (eq (car b) 'wrap) (eql (second b) 8) (eq (third b) data)) 0)
          (t +perm-other+)))

  (defun perm-reads (x var)
    "the bits of VAR that X reads, as a mask, when X reads VAR only through bit fields at constant places;
     :ANY when it reads it another way"
    (cond ((eq x var) :any)
          ((atom x) 0)
          ((eq (car x) 'quote) 0)
          ((and (eq (car x) 'bit-field) (eq (second x) var))
           (if (and (integerp (third x)) (integerp (fourth x)))
               (ash (1- (ash 1 (fourth x))) (third x))
               :any))
          (t (let ((m 0))
               (dolist (y (cdr x) m)
                 (let ((r (perm-reads y var)))
                   (when (eq r :any) (return :any))
                   (setq m (logior m r))))))))

  (defun perm-moves-p (x data)
    "does X read DATA at a place that is not constant (a gather, not a fixed move): a bit field, an LDB or a
     shift of it at a place that X computes?"
    (and (consp x) (not (eq (car x) 'quote))
         (or (and (eq (car x) 'bit-field) (eq (second x) data) (not (integerp (third x))))
             (and (eq (car x) 'ldb) (eq (third x) data) (consp (second x)) (not (integerp (third (second x)))))
             (and (eq (car x) 'ash) (eq (second x) data) (not (integerp (third x))))
             (and (eq (car x) 'lane-le) (eq (third x) data) (not (integerp (fourth x))))
             (some (lambda (y) (perm-moves-p y data)) (cdr x)))))

  (defun perm-byte-value (b control v data)
    "B, a result byte over CONTROL and DATA, with CONTROL the integer V: read again (LANE-FIELD folds the
     fields of a constant) and simplified; nil when it cannot be read"
    (catch 'not-lanes
      (let ((*lane-field-memo* nil))
        (simp (lane-field (dag-subst v control b) 0 8 (list data) nil)))))

  (defun perm-subsets (mask)
    "every value whose set bits are set bits of MASK, from the lowest"
    (let ((out (list 0)))
      (dotimes (b 128 (sort out #'<))
        (when (logbitp b mask)
          (setq out (append out (mapcar (lambda (v) (logior v (ash 1 b))) out)))))))

  (defun perm-lane-tables (bytes data control)
    "-> (codes firsts) of a gather form whose result bytes are BYTES (each simplified, LANE-FIELD), or nil
     when it is none: CODES, at 256 k + v, the code of result byte k with control byte k v (PERM-DATA-CODE);
     FIRSTS, at 17 k + code, the lowest control byte that gives the code there, or nil. Result byte k must
     read the control only in bits of its byte k (at most 8 of them), DATA only at places the control gives
     or at constant ones, and nothing else"
    (let ((codes (make-array 4096 :initial-element +perm-other+))
          (firsts (make-array 272 :initial-element nil)))
      (loop for k below 16 for b in bytes
            do (let ((m (perm-reads b control)))
                 (unless (and (integerp m) (= m (logand m (ash 255 (* 8 k)))))
                   (return-from perm-lane-tables nil))
                 (let ((mask (ash m (- (* 8 k)))))
                   (dolist (v (perm-subsets mask))
                     (let ((code (perm-data-code (perm-byte-value b control (ash v (* 8 k)) data) data)))
                       (when (and (< code +perm-other+) (null (svref firsts (+ (* 17 k) code))))
                         (setf (svref firsts (+ (* 17 k) code)) v))
                       ;; each control byte whose read bits are V: V and bits the byte does not read
                       (dotimes (u 256)
                         (when (= (logand u mask) v)
                           (setf (svref codes (+ (* 256 k) u)) code))))))))
      (list codes firsts)))

  (defun perm-lane-fields (x)
    "X with each lane read by index, (lane-le w r i), as the bit field it is, (bit-field r (* w i) w)"
    (cond ((atom x) x)
          ((eq (car x) 'quote) x)
          ((and (eq (car x) 'lane-le) (integerp (second x)) (= (length x) 4))
           `(bit-field ,(perm-lane-fields (third x)) (* ,(second x) ,(perm-lane-fields (fourth x))) ,(second x)))
          (t (cons (car x) (mapcar #'perm-lane-fields (cdr x))))))

  (defun perm-body-byte (body k vecs)
    "result byte K of BODY over the vector operands VECS (LANE-FIELD); a lane map (a VMAP: A64's TBL) read
     at its lane, each lane parameter the bit field of its operand"
    (let ((p (vmap-parts body)))
      (if (and p (<= 8 (first p) 128) (= (mod 128 (first p)) 0) (= (length (second p)) (length (fourth p))))
          (let* ((w (first p)) (l (floor (* 8 k) w))
                 (e (sublis (mapcar (lambda (v a) (cons v `(bit-field ,a ,(* w l) ,w))) (second p) (fourth p))
                            (third p))))
            (lane-field (perm-lane-fields e) (- (* 8 k) (* w l)) 8 vecs nil))
          (lane-field (perm-lane-fields body) (* 8 k) 8 vecs nil))))

  (defun perm-tile-bytes (tl)
    "the 16 result bytes of tile TL's body, each simplified (PERM-BODY-BYTE over its vector parameters), or nil"
    (catch 'not-lanes
      (let ((*lane-field-memo* (make-hash-table :test 'eq))
            (vecs (loop for p in (getf tl :params) for k in (getf tl :okinds) when (eq k :v128) collect p)))
        (loop for k below 16 collect (simp (perm-body-byte (getf tl :body) k vecs))))))

  (defun perm-gather-form (tl)
    "-> ((tile data control codes firsts) ...) of tile TL: one entry for each order of its two :v128
     parameters in which it is a gather (PERM-LANE-TABLES), the first only"
    (when (and (atom (getf tl :op)) (eq (getf tl :rkind) :v128)
               (equal (getf tl :okinds) '(:v128 :v128)) (not (getf tl :finite)) (not (getf tl :mem))
               ;; a cheap test first: the body reads a parameter at a place that is not constant
               (some (lambda (p) (perm-moves-p (getf tl :body) p)) (getf tl :params)))
      (let ((bytes (perm-tile-bytes tl)))
        (when bytes
          (loop for (d c) in (list (getf tl :params) (reverse (getf tl :params)))
                for tables = (and (some (lambda (b) (perm-moves-p b d)) bytes) (perm-lane-tables bytes d c))
                when tables return (list (list* tl d c tables)))))))

  (defvar *perm-gather-forms* nil "(tiles . ((tile data control codes firsts) ...)), PERM-GATHER-FORMS' last answer")

  (defun perm-gather-forms (tiles)
    "((tile data-param control-param codes firsts) ...): the tiles of TILES that gather the bytes of DATA by
     the bytes of CONTROL, each with its lane tables (PERM-LANE-TABLES), in the order of TILES"
    (unless (eq (car *perm-gather-forms*) tiles)
      (setq *perm-gather-forms* (cons tiles (loop for tl in tiles append (perm-gather-form tl)))))
    (cdr *perm-gather-forms*))

  (defun perm-warm (tiles)
    "make the permute forms of TILES and their tables before the workers of a search start, not once in each"
    (perm-gather-forms tiles)
    nil)

  (defun perm-code (want)
    "the code of a lane table for WANT, a data byte or nil for 0; nil for no byte"
    (cond ((null want) +perm-zero+)
          ((and (integerp want) (<= 0 want 15)) want)
          (t nil)))

  (defun perm-control (gf map)
    "the 128-bit control that makes gather form GF give MAP (PERM-GOAL): byte by byte the lowest byte value
     that gives it (its FIRSTS); nil when a byte has none"
    (let ((c 0))
      (loop for k below 16 for want in map
            do (let* ((code (perm-code want))
                      (hit (and code (svref (fifth gf) (+ (* 17 k) code)))))
                 (unless hit (return-from perm-control nil))
                 (setq c (logior c (ash hit (* 8 k))))))
      c))

  (defun perm-byte-gives (gf k v want)
    "does gather form GF, with control byte V in lane K, give WANT (a data byte 0 .. 15, or nil for 0)?"
    (let ((code (perm-code want)))
      (and code (eql code (svref (fourth gf) (+ (* 256 k) v))))))

  ;; ---- the plans ------------------------------------------------------------------------------------------

  (defun perm-candidate (gf dplan cplan)
    "the plan of gather form GF on the data plan DPLAN and the control plan CPLAN"
    (let ((tl (first gf)))
      (list* :op (getf tl :op) :v128 '(:v128 :v128)
             (mapcar (lambda (p) (if (eq p (second gf)) dplan cplan)) (getf tl :params)))))

  (defun perm-price (gf cand data-cost control-cost)
    "the cost of CAND, a plan of gather form GF: the model's (*PLAN-COST*), else the tile's and its operands'"
    (if *plan-cost*
        (funcall *plan-cost* cand :v128)
        (+ data-cost control-cost (funcall *tile-cost* (getf (first gf) :op) :v128))))

  (defun perm-leaf-cost (c)
    "the cost of the control C as a constant leaf"
    (if *leaf-cost* (funcall *leaf-cost* c :v128) 0))

  (defun perm-best-const (tiles map dplan data-cost)
    "-> cost and plan of DPLAN's value through the cheapest gather form of TILES whose control gives MAP"
    (let ((best nil) (best-plan nil))
      (dolist (gf (perm-gather-forms tiles) (values best best-plan))
        (let ((ctl (perm-control gf map)))
          (when ctl
            (let* ((cand (perm-candidate gf dplan (list :leaf ctl)))
                   (c (perm-price gf cand data-cost (perm-leaf-cost ctl))))
              (when (or (null best) (< c best))
                (setq best c best-plan cand))))))))

  (defun perm-plan (tiles plan map)
    "PLAN's value through the cheapest gather form of TILES whose control gives MAP; nil when none"
    (second (multiple-value-list (perm-best-const tiles map plan 0))))

  (defun perm-static-count (expr)
    "the one subexpression of EXPR known at translation, not a constant, of at most 32 values (a rotate's
     or shift's count read off a field), or nil"
    (let ((found nil))
      (labels ((walk (x)
                 (cond ((or (atom x) (eq (car x) 'quote)) nil)
                       ((and (static-p x) (free-symbols-p x)
                             (multiple-value-bind (lo hi) (const-range x) (and lo (<= (- hi lo) 31))))
                        (pushnew x found :test #'equal))
                       (t (mapc #'walk (cdr x))))))
        (walk expr))
      (and (= (length found) 1) (first found))))

  (defun perm-dynamic-count (expr)
    "the one dynamic subexpression of EXPR (not static, not EXPR itself) whose value lies in 0..31 (a
     register byte-shift or byte-rotate count), or nil"
    (let ((found nil))
      (labels ((walk (x)
                 (cond ((or (atom x) (eq (car x) 'quote)) nil)
                       ((and (not (eq x expr)) (not (static-p x))
                             (multiple-value-bind (lo hi) (const-range x)
                               (and lo (>= lo 0) (<= hi 31))))
                        (pushnew x found :test #'equal))
                       (t (mapc #'walk (cdr x))))))
        (walk expr))
      (and (= (length found) 1) (first found))))

  (defun perm-maps-by-count (expr n)
    "-> ((value . map) ...) of EXPR for each value of N (its CONST-RANGE) and the one operand they share, or
     nil when a value gives no gather of that operand"
    (let ((operand nil))
      (multiple-value-bind (lo hi) (const-range n)
        (let ((maps (loop for v from lo to hi
                          collect (multiple-value-bind (m o) (perm-goal (simp (dag-subst v n expr :test #'equal)))
                                    (and m (or (null operand) (equal o operand)) (setq operand o) (cons v m))))))
          (and operand (every #'identity maps) (values maps operand))))))

  (defun perm-static-plan (tiles maps n operand leaves memo)
    "-> cost and plan of OPERAND through the cheapest gather form whose controls give each map of MAPS
     ((value . map) ...), the control the choice on N among them ((if (= n v) c ...))"
    (multiple-value-bind (oc oplan) (cover operand :v128 leaves memo)
      (when oc
        (let ((best nil) (best-plan nil))
          (dolist (gf (perm-gather-forms tiles) (values best best-plan))
            (let ((ctls (mapcar (lambda (vm) (perm-control gf (cdr vm))) maps)))
              (when (every #'identity ctls)
                (let* ((ctl (reduce (lambda (vc rest) `(if (= ,n ,(car vc)) ,(cdr vc) ,rest))
                                    (butlast (mapcar #'cons (mapcar #'car maps) ctls))
                                    :from-end t :initial-value (car (last ctls))))
                       (cand (perm-candidate gf oplan (list :leaf ctl)))
                       (c (perm-price gf cand oc (perm-leaf-cost ctl))))
                  (when (or (null best) (< c best))
                    (setq best c best-plan cand))))))))))

  (defun perm-dynamic-controls (n)
    "((function . expression) ...): controls computed from the count N, byte k of each (FUNCTION k n): an
     iota vector plus or less N splatted, modulo 256 or 16 (the rotate's, the shifts', the reversed ones')"
    (flet ((iota (f) (loop for k below 16 sum (ash (logand (funcall f k) 255) (* 8 k)))))
      (list
       ;; rotate left by n bytes: (k - n) mod 16
       (cons (lambda (k v) (logand (- k v) 15))
             `(vmap 8 (lambda (i s) (logand (wrap 8 (- i s)) 15)) ,(iota #'identity) (vsplat 8 ,n)))
       ;; shift left by n bytes: (k - n) mod 256, bit 7 set where k < n
       (cons (lambda (k v) (logand (- k v) 255))
             `(vmap 8 (lambda (i s) (wrap 8 (- i s))) ,(iota #'identity) (vsplat 8 ,n)))
       ;; shift right by n bytes: (#x70 + k + n) mod 256, bit 7 set where k + n >= 16
       (cons (lambda (k v) (logand (+ #x70 k v) 255))
             `(vmap 8 (lambda (i s) (wrap 8 (+ i s))) ,(iota (lambda (k) (+ #x70 k))) (vsplat 8 ,n)))
       ;; reversed, then shifted left by n (the Cell's lvlx): (#x7F - k + n) mod 256
       (cons (lambda (k v) (logand (+ (- #x7F k) v) 255))
             `(vmap 8 (lambda (i s) (wrap 8 (+ i s))) ,(iota (lambda (k) (- #x7F k))) (vsplat 8 ,n)))
       ;; reversed, then shifted right by n (lvrx): (15 - k - n) mod 256
       (cons (lambda (k v) (logand (- 15 k v) 255))
             `(vmap 8 (lambda (i s) (wrap 8 (- i s))) ,(iota (lambda (k) (- 15 k))) (vsplat 8 ,n))))))

  (defun perm-dynamic-plan (tiles maps n operand leaves memo)
    "-> cost and plan of OPERAND through the cheapest gather form whose control, computed from N
     (PERM-DYNAMIC-CONTROLS), gives each map of MAPS ((value . map) ...) by its lane tables; nil when none"
    (multiple-value-bind (oc oplan) (cover operand :v128 leaves memo)
      (when oc
        (let ((best nil) (best-plan nil))
          (dolist (gf (perm-gather-forms tiles) (values best best-plan))
            (dolist (cand (perm-dynamic-controls n))
              (when (loop for (v . m) in maps
                          always (loop for k below 16 for want in m
                                       always (perm-byte-gives gf k (funcall (car cand) k v) want)))
                (multiple-value-bind (cc cplan) (cover (cdr cand) :v128 leaves memo)
                  (when cc
                    (let* ((plan (perm-candidate gf oplan cplan))
                           (c (perm-price gf plan oc cc)))
                      (when (or (null best) (< c best))
                        (setq best c best-plan plan))))))))))))

  (defparameter *perm-identity* '(0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15))

  (defun perm-cover (tiles expr kind leaves memo)
    "-> cost and plan of EXPR, a byte gather of one value by a map known at translation (or by a count in a
     register), as a gather form of TILES on that value; nil otherwise"
    (when (and (eq kind :v128) (consp expr) (member (car expr) '(bswap dpb logior ash ldb bit-field rotl wrap)))
      (multiple-value-bind (map operand) (perm-goal expr)
        ;; a map that depends on a count known at translation: one per value
        ;; (the whole expression reads as one opaque operand otherwise)
        (let ((n (perm-static-count expr)))
          (when n
            (setq map nil operand nil)
            (multiple-value-bind (maps o) (perm-maps-by-count expr n)
              (when maps
                (return-from perm-cover (perm-static-plan tiles maps n o leaves memo))))))
        ;; a count in a register in 0..31 (a rotate or a shift by bytes)
        (when (and (or (null map) (equal map *perm-identity*)) (perm-dynamic-count expr))
          (setq map nil operand nil)
          (let ((n (perm-dynamic-count expr)))
            (multiple-value-bind (maps o) (perm-maps-by-count expr n)
              (when maps
                (return-from perm-cover (perm-dynamic-plan tiles maps n o leaves memo))))))
        (when (and map (not (equal map *perm-identity*)))
          (multiple-value-bind (oc oplan) (cover operand :v128 leaves memo)
            (when oc
              (perm-best-const tiles map oplan oc)))))))

  (defvar *perm-split* nil "true while the halves of a two-value gather are covered (no split again)")

  (defun perm-split-cover (expr leaves memo)
    "-> cost and plan of EXPR, a byte gather of two values by a known map (PERM-GOAL2), as the logior of each
     value's own gather (the other's bytes 0); nil otherwise"
    (unless *perm-split*
      (multiple-value-bind (map ops) (perm-goal2 expr)
        (when (and map (some (lambda (m) (and m (= (car m) 0))) map) (some (lambda (m) (and m (= (car m) 1))) map))
          (flet ((half (i)
                   (cons 'logior (loop for m in map for k from 0
                                       when (and m (= (car m) i))
                                         collect `(ash (wrap 8 (ash ,(nth i ops) ,(- (* 8 (cdr m))))) ,(* 8 k))))))
            (let ((*perm-split* t))
              (cover `(logior ,(half 0) ,(half 1)) :v128 leaves memo))))))))
