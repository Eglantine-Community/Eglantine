;;;; a64.lisp - tools/isameas's A64: the instructions of each cost kind and their words, from the description.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Nothing here names an instruction to measure. An instruction's class is the kind its price is
;;;; (COST-SEM-ENTRY of its DEFA64 body, src/core/cost.lisp, with its selectors folded: A64-MEAS-KIND), its
;;;; width :x (the A64 models' only one). Its operands are its register fields (Rd, Rn, Rm, Ra), each of
;;;; the register file the body reads or writes it as (REG, SET-REG, the body's macros expanded), and its
;;;; word is ISA-ENCODE's. An instruction is measured when:
;;;;
;;;;   - its fields are register fields of 5 bits and selectors, no Rt, Rt2 or Rs (a memory access or an
;;;;     atomic), its registers are all general ones, and it writes one register field at most;
;;;;   - its kind is not one of *A64-UNMEASURED* (memory, branches, fences, the timer);
;;;;   - with its selectors as the measurement gives them (Q 1; a field named IMM... 1; any other 0) the
;;;;     description's executor runs it without an exception (A64-EXECUTE): an encoding the selectors
;;;;     make illegal is left out.
;;;;
;;;; Only the general registers: COST-SEM-ENTRY gives a SIMD or FP body the kinds of the general
;;;; registers (it sees no vector operation, and an FP body calls fp.lisp's functions), so their rows
;;;; (:valu, :fadd ...) wait for A64's kinds declared (DEFCOSTKINDS) (tools/isameas/README.md, "Limits").
;;;;
;;;; The registers: X0-X30 but the ABI's fixed ones (X16, X17, X18 under AAPCS64), the last (X30) the
;;;; loop's counter; V0-V31. The kernel keeps the ABI's callee-saved registers (X19-X28, D8-D15), the
;;;; frame pointer and the link register on the stack.
;;;;
;;;; This makes A64 kernels on any host; harness.c runs them on an A64 Linux core, Amberlith's cost probe
;;;; on a phone or a console. The test isameas_a64 checks the words against llvm-mc where it is.

(in-package :isa.a64)

(defparameter *a64-unmeasured* '(:load :store :branch :atomic :fence :timestamp :libm)
  "the kinds that need memory, a branch target or a wait: BASE's rows")

(defparameter *a64-reg-fields* '(rd rn rm ra) "the register fields, the destination first")
(defparameter *a64-other-reg-fields* '(rt rt2 rs) "fields of a memory access or an atomic: not measured")

;;; ---- the register files a body reads and writes its fields as -------------------------------------

(defun a64-meas-expand-p (op)
  "an ISA's own macro, which the walk expands; core's and CL's keep their names"
  (and (symbolp op) (macro-function op)
       (let ((pkg (symbol-package op)))
         (and pkg (not (member (package-name pkg) '("CORE" "COMMON-LISP") :test #'string=))))))

(defun a64-meas-walk (x env out)
  "OUT with (file field access) of each REG, SET-REG and SET-REG-EXT of X whose register is a field (ENV:
   ((variable . field) ...), a LET's names of a field), and (file nil access) of a whole register's"
  (cond ((atom x) out)
        ((eq (car x) 'quote) out)
        ((member (car x) '(let let*))
         (let ((env2 env))
           (dolist (b (second x))
             (when (consp b)
               (setq out (a64-meas-walk (second b) env2 out))
               (let ((v (second b)))
                 (when (symbolp v) (push (cons (first b) (or (cdr (assoc v env2)) v)) env2)))))
           (dolist (f (cddr x)) (setq out (a64-meas-walk f env2 out)))
           out))
        ((and (member (car x) '(reg set-reg set-reg-ext)) (symbolp (second x)))
         (let* ((r (third x))
                (field (and r (symbolp r) (or (cdr (assoc r env)) r)))
                (access (if (eq (car x) 'reg) :r :w)))
           (pushnew (list (second x) (and (member field *a64-reg-fields*) field) access) out :test #'equal)
           (dolist (f (cddr x)) (setq out (a64-meas-walk f env out)))
           out))
        ((member (car x) '(reg-field set-reg-field set-reg-fields))
         (pushnew (list (second x) nil (if (eq (car x) 'reg-field) :r :w)) out :test #'equal)
         (dolist (f (cddr x)) (setq out (a64-meas-walk f env out)))
         out)
        ((a64-meas-expand-p (car x)) (a64-meas-walk (macroexpand-1 x) env out))
        (t (dolist (f (if (consp (car x)) x (cdr x)) out)
             (setq out (a64-meas-walk f env out))))))

(defun a64-meas-accesses (insn)
  (a64-meas-walk (cons 'progn (insn-body insn)) nil nil))

;;; ---- the kind of an encoding, its selectors known ---------------------------------------------------
;;; COST-SEM-ENTRY prices a body as written: ADD (immediate)'s (ASH IMM12 (* 12 SH)) is a multiply to it,
;;; and AND (immediate)'s DecodeBitMasks a division. With its selectors known those are constants of the
;;; encoding, not work of the core: the body is folded first (the ISA's macros expanded, each selector its
;;; value, each operation of core's vocabulary or CL's on constants computed, an IF or a CASE on a constant its
;;; branch).

(defun a64-meas-fold (x sel)
  (cond ((symbolp x) (let ((v (getf sel (intern (symbol-name x) :keyword) :none)))
                       (if (and x (not (eq x t)) (not (keywordp x)) (not (eq v :none))) v x)))
        ((atom x) x)
        ((eq (car x) 'quote) x)
        ;; the clause the build and the model select, as COST-SEM-KINDS takes it
        ((member (car x) '(build-case feature-case model-case))
         (let* ((m (core::isa-model 'a64)) (fs (core::model-features m))
                (c (core::model-clause (cdr x)
                                       (case (car x)
                                         (build-case (lambda (k) (member k (core::build-features))))
                                         (feature-case (lambda (k) (or (eq fs :all) (member k fs))))
                                         (t (lambda (k) (core::same-name-p k m)))))))
           (cons 'progn (mapcar (lambda (f) (a64-meas-fold f sel)) (cdr c)))))
        ((a64-meas-expand-p (car x)) (a64-meas-fold (macroexpand-1 x) sel))
        ((eq (car x) 'if)
         (let ((test (a64-meas-fold (second x) sel)))
           (cond ((or (eq test t) (numberp test)) (a64-meas-fold (third x) sel))
                 ((null test) (a64-meas-fold (fourth x) sel))
                 (t (list 'if test (a64-meas-fold (third x) sel) (a64-meas-fold (fourth x) sel))))))
        ((and (eq (car x) 'case) (integerp (a64-meas-fold (second x) sel)))
         (let* ((k (a64-meas-fold (second x) sel))
                (c (find-if (lambda (c) (or (member (car c) '(t otherwise)) (eql (car c) k)
                                            (and (consp (car c)) (member k (car c)))))
                            (cddr x))))
           (cons 'progn (mapcar (lambda (f) (a64-meas-fold f sel)) (cdr c)))))
        ;; a variable bound to a constant is that constant in the body; another hides a selector of its name
        ((member (car x) '(let let*))
         (let ((inner sel) (binds nil))
           (dolist (b (second x))
             (let* ((var (if (consp b) (first b) b))
                    (init (and (consp b) (a64-meas-fold (second b) (if (eq (car x) 'let*) inner sel)))))
               (setq inner (list* (intern (symbol-name var) :keyword) (if (numberp init) init :none) inner))
               (unless (numberp init) (push (list var init) binds))))
           (let ((body (mapcar (lambda (f) (a64-meas-fold f inner)) (cddr x))))
             (if (and (null binds) (= 1 (length body)) (numberp (first body)))
                 (first body)
                 (list* (car x) (nreverse binds) body)))))
        ;; a register file's name is no selector (the file Q, the field Q)
        ((member (car x) '(reg set-reg set-reg-ext reg-field set-reg-field set-reg-fields))
         (list* (car x) (second x) (mapcar (lambda (f) (a64-meas-fold f sel)) (cddr x))))
        (t (let ((y (cons (car x) (mapcar (lambda (f) (a64-meas-fold f sel)) (cdr x)))))
             (cond ((not (and (symbolp (car y)) (every #'numberp (cdr y)))) y)
                   ;; core's macro on constants (ONES), expanded to be folded
                   ((and (cdr y) (macro-function (car y))) (a64-meas-fold (macroexpand-1 y) sel))
                   ;; an operation of core's vocabulary or a function of CL's
                   ((and (fboundp (car y))
                         (or (core::cost-sem-op-kind (car y))
                             (eq (symbol-package (car y)) (find-package :common-lisp))))
                    (apply (symbol-function (car y)) (cdr y)))
                   (t y))))))

(defun a64-meas-kind (insn base)
  "the kind INSN's body with the measurement's selectors is priced as under BASE"
  (nth-value 1 (cost-sem-entry (list (a64-meas-fold (cons 'progn (insn-body insn)) (a64-meas-selectors insn)))
                               base 'a64)))

;;; ---- the instructions -----------------------------------------------------------------------------

(defun a64-meas-selectors (insn)
  "the values of INSN's fields that are not registers: (:field value ...)"
  (loop for (f) in (insn-fields insn)
        unless (member f *a64-reg-fields*)
          append (list (intern (symbol-name f) :keyword)
                       (cond ((string= (symbol-name f) "Q") 1)
                             ((and (> (length (symbol-name f)) 3) (string= (subseq (symbol-name f) 0 3) "IMM")) 1)
                             (t 0)))))

(defun a64-meas-word (insn regs)
  "INSN's word with its selectors and REGS ((field . number) ...)"
  (apply #'isa-encode 'a64 (insn-name insn)
         (append (a64-meas-selectors insn)
                 (loop for (f . n) in regs append (list (intern (symbol-name f) :keyword) n)))))

(defun a64-meas-runs-p (insn)
  "does the description run INSN, its registers X1.. or V1.., without an exception"
  (let ((cpu (make-a64))
        (regs (loop for f in *a64-reg-fields* for n from 1
                    when (find f (insn-fields insn) :key #'first) collect (cons f n))))
    (dotimes (i 31) (setf (aref (a64-x cpu) i) 1))
    (setf (a64-exc cpu) 0)
    (a64-execute cpu (a64-meas-word insn regs))
    (= (a64-exc cpu) 0)))

(defun a64-meas-form (insn base)
  "INSN as tools/isameas takes it (IM-FORM), or nil when it is not measured"
  (let* ((fields (mapcar #'first (insn-fields insn)))
         (kind (and (insn-body insn)
                    (notany (lambda (f) (member f *a64-other-reg-fields*)) fields)
                    (every (lambda (f) (or (not (member f *a64-reg-fields*))
                                           (= 5 (third (find f (insn-fields insn) :key #'first)))))
                           fields)
                    (a64-meas-kind insn base))))
    (when (and kind (not (member kind *a64-unmeasured*)))
      (let* ((acc (a64-meas-accesses insn))
             (regs (remove-if-not #'second acc))
             (files (remove-duplicates (mapcar #'first regs)))
             (written (remove-duplicates (mapcar #'second (remove-if-not (lambda (a) (eq (third a) :w)) regs))))
             (read (remove-duplicates (mapcar #'second (remove-if-not (lambda (a) (eq (third a) :r)) regs)))))
        (when (and (equal files '(gpr)) (<= (length written) 1)
                   ;; each register field the body names is of one file
                   (every (lambda (f) (<= (length (remove-duplicates
                                                    (mapcar #'first (remove-if-not (lambda (a) (eq (second a) f)) regs))))
                                          1))
                          fields)
                   (a64-meas-runs-p insn))
          (flet ((op (f)
                   (isameas:make-im-op :id f :type (first (find f regs :key #'second))
                                       :access (if (and (member f written) (member f read)) :rw
                                                   (if (member f written) :w :r)))))
            (let ((dest (and written (op (first written)))))
              (isameas:make-im-form
               :class kind :width :x :name (symbol-name (insn-name insn)) :dest dest
               :sources (mapcar #'op (remove-if (lambda (f) (or (member f written) (not (member f read))))
                                                (sort (copy-list (intersection fields *a64-reg-fields*))
                                                      #'< :key (lambda (f) (position f '(rn rm ra rd))))))
               :flags-rw (and (some (lambda (a) (and (eq (first a) 'nzcv) (eq (third a) :r))) acc)
                              (some (lambda (a) (and (eq (first a) 'nzcv) (eq (third a) :w))) acc)
                              t)
               :native insn))))))))

(defun a64-meas-forms (base)
  (let ((out nil))
    (dolist (i (isa-insn-list 'a64))
      (let ((f (a64-meas-form i base)))
        (when f (push f out))))
    (isameas:im-forms-of (nreverse out) isameas:*im-forms-per-class*)))

;;; ---- words ----------------------------------------------------------------------------------------

(defun a64-meas-le (w) (list (ldb (byte 8 0) w) (ldb (byte 8 8) w) (ldb (byte 8 16) w) (ldb (byte 8 24) w)))

(defun a64-meas-bytes (im plan)
  (let ((insn (isameas:im-form-native im)))
    (a64-meas-le (a64-meas-word insn (mapcar (lambda (e) (cons (isameas:im-op-id (car e)) (cdr e))) plan)))))

(defun a64-meas-enc (name &rest fields)
  (a64-meas-le (apply #'isa-encode 'a64 name fields)))

;;; ---- the kernel: the ABI's registers --------------------------------------------------------------

(defun a64-meas-reg (abi r) (abi-reg-number abi r))

(defun a64-meas-gprs (abi)
  (let ((fixed (mapcar (lambda (r) (a64-meas-reg abi r)) (abi-fixed-regs abi))))
    (loop for n from 0 below 31 unless (member n fixed) collect n)))

(defun a64-meas-counter (abi) (car (last (a64-meas-gprs abi))))

(defun a64-meas-abi-check (abi)
  (unless (string= (symbol-name (abi abi :isa)) "A64")
    (error "isameas: ~S is not an ABI of A64" abi)))

(defun a64-meas-pools (abi)
  (a64-meas-abi-check abi)
  (list (cons 'gpr (butlast (a64-meas-gprs abi)))
        (cons 'vreg (loop for n from 0 below 32 collect n))))

(defun a64-meas-saved (abi)
  "the general registers a kernel keeps on the stack, an even count: the callee-saved ones, the frame pointer
   and the link register"
  (let ((l (remove-duplicates
            (mapcar (lambda (r) (a64-meas-reg abi r))
                    (append (abi abi :callee-saved) (remove nil (list (abi abi :fp)))
                            (let ((link (abi abi :link))) (and (stringp link) (list link)))))
            :from-end t)))
    (if (oddp (length l)) (append l (list (first l))) l)))

(defun a64-meas-saved-v (abi)
  "the vector registers whose low 64 bits the ABI keeps (:callee-saved-bits), an even count"
  (let ((l (loop for (file first last lsb width) in (abi abi :callee-saved-bits)
                 when (and (string= (symbol-name file) "VREG") (= lsb 0) (<= width 64))
                   append (loop for n from first to last collect n))))
    (if (oddp (length l)) (append l (list (first l))) l)))

(defun a64-meas-pairs (l) (loop for (a b) on l by #'cddr collect (list a b)))

(defun a64-meas-enter (abi base)
  (declare (ignore base))
  (let ((sp (a64-meas-reg abi (abi abi :sp)))
        (n (a64-meas-counter abi))
        (count (a64-meas-reg abi (first (abi-args abi :int))))
        (consts (a64-meas-reg abi (second (abi-args abi :int))))
        (out nil))
    (flet ((emit (bytes) (setq out (append out bytes))))
      ;; stp xa, xb, [sp, #-16]!  stp da, db, [sp, #-16]!
      (dolist (p (a64-meas-pairs (a64-meas-saved abi)))
        (emit (a64-meas-enc 'stp-64-pre :rt (first p) :rt2 (second p) :rn sp :imm7 (ldb (byte 7 0) -2))))
      (dolist (p (a64-meas-pairs (a64-meas-saved-v abi)))
        (emit (a64-meas-enc 'stp-fpsimd-pre-idx :opc 1 :rt (first p) :rt2 (second p) :rn sp :imm7 (ldb (byte 7 0) -2))))
      ;; the counter: add xn, x0, #0
      (emit (a64-meas-enc 'add-addsub-imm-64 :rd n :rn count :imm12 0 :sh 0))
      ;; ldp q2i, q2i+1, [x1]
      (loop for v from 0 below 32 by 2
            do (emit (a64-meas-enc 'ldp-fpsimd-simdfp-offset :opc 2 :rt v :rt2 (+ v 1) :rn consts :imm7 0)))
      ;; movz xr, #1
      (dolist (r (a64-meas-gprs abi))
        (unless (= r n) (emit (a64-meas-enc 'movz-64 :rd r :imm16 1 :hw 0)))))
    out))

(defun a64-meas-loop-end (abi distance)
  "subs xn, xn, #1; b.ne to the loop's start, DISTANCE bytes back from the end of the b.ne"
  (let ((n (a64-meas-counter abi)))
    (append (a64-meas-enc 'subs-addsub-imm-64 :rd n :rn n :imm12 1 :sh 0)
            (a64-meas-enc 'b-cond :cond 1 :imm19 (ldb (byte 19 0) (floor (- 4 distance) 4))))))

(defun a64-meas-exit (abi base)
  (declare (ignore base))
  (let ((sp (a64-meas-reg abi (abi abi :sp))) (out nil))
    (flet ((emit (bytes) (setq out (append out bytes))))
      (dolist (p (reverse (a64-meas-pairs (a64-meas-saved-v abi))))
        (emit (a64-meas-enc 'ldp-fpsimd :opc 1 :rt (first p) :rt2 (second p) :rn sp :imm7 2)))
      (dolist (p (reverse (a64-meas-pairs (a64-meas-saved abi))))
        (emit (a64-meas-enc 'ldp-64-post :rt (first p) :rt2 (second p) :rn sp :imm7 2)))
      (emit (a64-meas-enc 'ret :rn (a64-meas-reg abi (abi abi :link)))))
    out))

(defun a64-meas-ref ()
  "ADD Xd, Xn, #1: the reference's 1-cycle add"
  (let ((i (find-insn 'a64 'add-addsub-imm-64)))
    (isameas:make-im-form :class :alu :width :x :name (symbol-name (insn-name i))
                          :dest (isameas:make-im-op :id 'rd :type 'gpr :access :w)
                          :sources (list (isameas:make-im-op :id 'rn :type 'gpr :access :r))
                          :native i)))

(defun a64-meas-classes (base)
  "BASE's classes, in the order of core's kinds (*COST-SEM-KINDS*), the others after"
  (let ((kinds (mapcar #'car core::*cost-sem-kinds*)) (cs nil))
    (maphash (lambda (k v) (declare (ignore v)) (push k cs)) (core::costm-classes (find-cost-model base)))
    (sort cs #'< :key (lambda (c) (or (position c kinds) (+ 1000 (length (symbol-name c))))))))

(isameas:define-im-target
  :isa "a64" :package :isa.a64 :cost-isa :a64 :abi 'core::aapcs64
  :forms #'a64-meas-forms :pools #'a64-meas-pools :encode #'a64-meas-bytes :ref #'a64-meas-ref
  :enter #'a64-meas-enter :loop-end #'a64-meas-loop-end :exit #'a64-meas-exit
  :nop (a64-meas-enc 'hint :crm 0 :op2 0)
  :classes #'a64-meas-classes
  :base-file (lambda (base) (declare (ignore base)) "src/isa/a64/cost.lisp"))
