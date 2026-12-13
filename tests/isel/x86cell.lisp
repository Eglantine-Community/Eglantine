;;;; x86cell.lisp - x86-64 as a guest on the Cell: what the generic isel covers and proves today.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; No x86 -> Cell pair exists. This test runs the generic parts of src/isel
;;;; on the x86 description (src/isa/x86) as the guest, so that each fix of a
;;;; gap shows in the golden file as writes that become covered or cheaper.
;;;;
;;;; Scalar code on the PPU: each register form of a feature of *X86CELL-FEATURES*
;;;; (no float, no memory operand, an SDM body sdmgen read). Each write is
;;;; covered alone on (isel-host :ppc), and each plan is proved by SAT against
;;;; the form's semantics, with x86 as the guest ISA (state.lisp's DEFISA):
;;;;  - a guest register is (:reg r), r a 4-bit field. An 8- or 16-bit
;;;;    operand reads (wrap w (:reg r)); its write merges into the old 64
;;;;    bits, (dpb value (byte w 0) (:reg r)). A 32-bit write is
;;;;    (wrap 32 value): x86-64 clears the high half;
;;;;  - each status flag is a host register that holds 0 or 1: a read of CF is
;;;;    (:reg cf), and the proof assumes it is below 2;
;;;;  - a flag the SDM leaves undefined has no plan: the host can leave any
;;;;    value there.
;;;; One line per form: each write, its cost, or - (not covered), u (undefined
;;;; by the SDM), ! (a plan the proof refutes), ? (a plan the proof cannot
;;;; settle), x (symexec or the prover cannot read it). Then the counts per class.
;;;;
;;;;
;;;; Vector code on the SPU: below.

(in-package :isel)

(defparameter *x86cell-features*
  '(:sse :sse2 :sse3 :ssse3 :sse4-1 :sse4-2 :avx :avx2 :fma :bmi1 :bmi2 :adx :lzcnt :popcnt :movbe :aes
    :pclmulqdq :gfni :vaes :avx512f :avx512bw :avx512dq :avx512vl :avx512cd :avx512vbmi :avx512vbmi2
    :avx512vnni :avx512vpopcntdq :avx512bitalg)
  "the features of the forms read: Zen 5's (AMD's Zen 5 documents are not pinned: this list is from
   memory)")

(defparameter *x86cell-flags* '("CF" "PF" "AF" "ZF" "SF" "OF"))
(defparameter *x86cell-implicit* '("RAX" "RCX" "RDX" "RBX" "RSI" "RDI"))

(defun x86cell-form-p (f)
  "a scalar register form of the features, with a body that sdmgen read"
  (and (isa.x86:x86f-body f) (null (isa.x86:x86f-unread f)) (not (isa.x86:x86f-float f))
       (not (isa.x86::x86f-absent f))
       (every (lambda (c) (member c *x86cell-features*)) (isa.x86::x86f-cpuid f))
       (some (lambda (o) (eq (third o) 'isa.x86::gpr)) (isa.x86:x86f-operands f))
       (every (lambda (o) (or (and (eq (third o) 'isa.x86::gpr) (member (fourth o) '(8 16 32 64)))
                              (eq (third o) 'isa.x86::imm)))
              (isa.x86:x86f-operands f))))

(defun x86cell-name-in (x names)
  (and (symbolp x) x (member (symbol-name x) names :test #'string=)))

(defun x86cell-mentions-p (x name)
  "does X hold a symbol named NAME"
  (if (consp x) (some (lambda (y) (x86cell-mentions-p y name)) x) (and (symbolp x) x (string= (symbol-name x) name))))

(defun x86cell-regs (e)
  "E with each pre-state read of a flag or an implicit register as (:reg r)"
  (cond ((x86cell-name-in e (append *x86cell-flags* *x86cell-implicit*)) (list :reg e))
        ((or (atom e) (eq (car e) 'quote) (keywordp (car e))) e)
        (t (cons (car e) (mapcar #'x86cell-regs (cdr e))))))

(defun x86cell-leaves (e)
  "the (:reg r) leaves of E"
  (let ((out nil))
    (labels ((walk (x) (cond ((and (consp x) (eq (car x) :reg)) (pushnew x out :test #'equal))
                             ((and (consp x) (not (eq (car x) 'quote))) (mapc #'walk (cdr x))))))
      (walk e))
    out))

(defun x86cell-writes (f)
  "-> ((class target expr) ...) of form F, expr :undefined for a flag the SDM leaves undefined, or
   :unread when symexec cannot read the body"
  (let* ((ops (isa.x86:x86f-operands f))
         (env (mapcar (lambda (o)
                        (cons (first o)
                              (if (eq (third o) 'isa.x86::imm)
                                  (first o)
                                  (let ((r (list :reg (first o))))
                                    (if (< (fourth o) 64) `(wrap ,(fourth o) ,r) r)))))
                      ops))
         (undefined (mapcar #'symbol-name (isa.x86::x86f-undefined f))))
    (multiple-value-bind (w env2) (symexec (isa.x86:x86f-body f) env)
      (if (some (lambda (p) (or (eq (car p) :unsupported) (and (consp (car p)) (eq (car (car p)) :effect)))) w)
          (list (list "form" nil :unread))
          (let ((out nil))
            (dolist (o ops)
              (when (and (eq (third o) 'isa.x86::gpr) (member (fifth o) '(:w :rw)))
                (let ((e (second (assoc (first o) env2))) (r (list :reg (first o))))
                  (unless (or (null e) (equal e (cdr (assoc (first o) env))))
                    (push (list "dest" `(:slot ,(first o) 64)
                                (case (fourth o)
                                  ((8 16) `(dpb ,e (byte ,(fourth o) 0) ,r))
                                  (32 `(wrap 32 ,e))
                                  (t `(wrap 64 ,e))))
                          out)))))
            (loop for (k . v) in w
                  do (cond ((x86cell-name-in k *x86cell-implicit*)
                            (push (list "implicit" `(:slot ,k 64) `(wrap 64 ,v)) out))
                           ((x86cell-name-in k *x86cell-flags*)
                            (push (list (string-downcase (symbol-name k)) `(:slot ,k 1)
                                        (if (or (member (symbol-name k) undefined :test #'string=)
                                                (x86cell-mentions-p v "UNDEFINED"))
                                            :undefined
                                            v))
                                  out))))
            (mapcar (lambda (x) (if (keywordp (third x)) x (list (first x) (second x) (x86cell-regs (third x)))))
                    (nreverse out)))))))

(defun x86cell-flag-leaf-p (x)
  (and (consp x) (eq (car x) :reg) (x86cell-name-in (second x) *x86cell-flags*)))

(defun x86cell-uwidth (x)
  "a guest register is 64 bits, a flag 1"
  (and (consp x) (eq (car x) :reg) (if (x86cell-flag-leaf-p x) 1 64)))

(defun x86cell-norm (e)
  "E in the normal form the cover reads (host.lisp's WIDTH-NORMAL, for a guest that is no DEFINSN ISA):
   the wraps that cannot change a value dropped, until nothing changes"
  (let* ((*uwidth-leaf* #'x86cell-uwidth) (y (simp (width-tidy (simp e)))))
    (loop for z = (simp (width-tidy y)) until (equal z y) do (setq y z))
    y))

(let ((*print-pretty* nil) (h (isel-host :ppc)) (counts (make-hash-table :test 'equal)) (forms 0)
      (classes '("dest" "implicit" "cf" "pf" "af" "zf" "sf" "of" "form")))
  (flet ((tally (class outcome) (incf (gethash (cons class outcome) counts 0))))
    (dolist (f (isa.x86::x86-form-list))
      (when (x86cell-form-p f)
        (incf forms)
        (let* ((ops (isa.x86:x86f-operands f))
               (fields (append (mapcar (lambda (o) (cons (first o) (if (eq (third o) 'isa.x86::imm) (fourth o) 4))) ops)))
               (line nil))
          (dolist (wr (x86cell-writes f))
            (destructuring-bind (class target e) wr
              (let ((outcome
                      (cond ((eq e :unread) "x")
                            ((eq e :undefined) "u")
                            (t
                             (let* ((e (x86cell-norm e))
                                    (reads (x86cell-leaves e))
                                    (flds (append fields
                                                  (loop for r in reads
                                                        unless (assoc (second r) fields)
                                                          collect (cons (second r) 4))))
                                    (assume (let ((fl (remove-if-not #'x86cell-flag-leaf-p reads)))
                                              (and fl `(and ,@(mapcar (lambda (r) `(< ,r 2)) fl))))))
                               (with-isel-host (h)
                                 (let* ((*prove-isa* 'isa.x86::x86)
                                        (*uwidth-leaf* #'x86cell-uwidth)
                                        (cp (multiple-value-list
                                             (funcall (normal-cover-strategy flds) target e nil (lambda () nil))))
                                        (c (first cp)) (plan (second cp)))
                                   (if (null plan)
                                       "-"
                                       (let ((r (prove-write target e plan :host h :fields flds
                                                                    :assume assume :isa 'isa.x86::x86)))
                                         (case (car r)
                                           (:proved (format nil "~D" c))
                                           (:refuted (format nil "!~D" c))
                                           (t (format nil "?~D" c))))))))))))
                (tally class (cond ((digit-char-p (char outcome 0)) "covered")
                                   ((string= outcome "-") "not covered")
                                   ((string= outcome "u") "undefined")
                                   ((string= outcome "x") "unread")
                                   ((char= (char outcome 0) #\!) "refuted")
                                   (t "not proved")))
                (push (format nil "~(~A~) ~A" (if (equal class "dest") (second target) class) outcome) line))))
          (format t "~(~A~): ~{~A~^, ~}~%" (isa.x86:x86f-name f) (nreverse line)))))
    (format t "forms: ~D~%" forms)
    (dolist (class classes)
      (format t "~A:~{ ~{~A ~D~}~^,~}~%" class
              (loop for o in '("covered" "not covered" "undefined" "refuted" "not proved" "unread")
                    for n = (gethash (cons class o) counts 0)
                    when (> n 0) collect (list o n))))))

;;; Vector code on the SPU: each integer xmm form of the features whose result X86-FORM-LANES
;;; (x86vec.lisp) reads as a lane map, as (vmap w (lambda params body) operands...), covered on the
;;; SPU's table (insn-host) and proved. A guest xmm register is (:reg r), 128 bits, as the SPU's
;;; GPRs are. One line per form: each lane width, its cost or -. VMX is not here: the PPU's vector
;;; registers are no operand file the generic cover can put a guest register in (the report's gap 11).

(defun x86cell-vector-form-p (f)
  "an integer xmm form of the features, with a body that sdmgen read, no memory-only operand"
  (and (isa.x86:x86f-body f) (null (isa.x86:x86f-unread f)) (not (isa.x86:x86f-float f))
       (not (isa.x86::x86f-absent f))
       (every (lambda (c) (member c *x86cell-features*)) (isa.x86::x86f-cpuid f))
       (eq (third (first (isa.x86:x86f-operands f))) 'isa.x86::vec)
       (eql (fourth (first (isa.x86:x86f-operands f))) 128)
       (every (lambda (o) (or (and (eq (third o) 'isa.x86::vec) (eql (fourth o) 128))
                              (and (eq (third o) 'isa.x86::imm) (<= (fourth o) 8))))
              (isa.x86:x86f-operands f))))

(let ((*print-pretty* nil) (h (insn-host 'isa.spu::spu)) (forms 0) (maps 0) (covered 0) (proved 0))
  (dolist (f (isa.x86::x86-form-list))
    (when (x86cell-vector-form-p f)
      (let ((lanes (x86-form-lanes f)) (line nil))
        (when lanes
          (incf forms)
          (dolist (l lanes)
            (destructuring-bind (w params body okinds) l
              (declare (ignore okinds))
              (incf maps)
              (let* ((ops (isa.x86:x86f-operands f))
                     (args (mapcar (lambda (p) (let ((o (find p ops :key #'first)))
                                                 (if (and o (eq (third o) 'isa.x86::imm)) p (list :reg p))))
                                   params))
                     (fields (mapcar (lambda (p) (let ((o (find p ops :key #'first)))
                                                   (cons p (if (and o (eq (third o) 'isa.x86::imm)) (fourth o) 4))))
                                     params))
                     (e `(vmap ,w (lambda ,params ,body) ,@args))
                     (outcome
                       (with-isel-host (h)
                         (let ((*prove-isa* 'isa.x86::x86)
                               (*uwidth-leaf* (lambda (x) (and (consp x) (eq (car x) :reg) 128))))
                           (multiple-value-bind (c p) (cover (simp e) :i64 fields (make-hash-table :test 'equal))
                             (if (null p)
                                 "-"
                                 (let ((r (prove-write `(:slot ,(first (first ops)) 128) e p
                                                       :host h :fields fields :isa 'isa.x86::x86)))
                                   (incf covered)
                                   (when (eq (car r) :proved) (incf proved))
                                   (format nil "~:[!~;~]~D" (eq (car r) :proved) c))))))))
                (push (format nil "w~D ~A" w outcome) line))))
          (format t "~(~A~): ~{~A~^, ~}~%" (isa.x86:x86f-name f) (nreverse line))))))
  (format t "xmm forms read as lane maps: ~D, ~D maps, ~D covered on the SPU, ~D of them proved~%"
          forms maps covered proved))
