;;;; x86.lisp - tools/isameas's x86-64: the forms of each cost class and their bytes, from the description.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The forms of each class come from the description (X86-FORM-CLASS), and their bytes from the emitter
;;;; (X86-EMIT, X86-EMIT-MEM): no instruction is listed by hand, nor a kernel's entry or loop. A form is
;;;; measured when all its explicit operands are registers (gpr, vec or kreg) or immediates, its only
;;;; implicit operand is the constant 1, it writes one explicit operand at most, its vector length is 128
;;;; or 256 bits (the classes' :x and :y), and BASE's core has its CPUID features. The classes that need
;;;; memory, a branch target, a wait or a fixed register (*X86-UNMEASURED*) are not measured: their rows
;;;; stay BASE's. On a core with AVX the VEX and EVEX forms come first: a recompiler for it emits those.
;;;;
;;;; The registers (tools/isameas/isameas.lisp): the 16 general registers but the ABI's fixed ones (RSP)
;;;; and the loop's counter, the last of them (R15); the 16 vector registers a VEX form can name; the
;;;; mask registers but k0, which an EVEX form reads as "no mask".

(in-package :isa.x86)

(defparameter *x86-unmeasured*
  '(:br :load :store :lock :pause :rdtsc :rdtscp :lfence :mwaitx :ldmxcsr :stmxcsr :libm :div32 :div64 :shiftcl
    :vmaskld :vmaskst :vload :vstore :vgatherd :vgatherq :vbcastg)
  "the classes that need memory, a branch target, a wait or a fixed register: BASE's rows")

(defparameter *x86-meas-flags* '(cf pf af zf sf of df))

(defun x86-meas-access (o) (fifth o))
(defun x86-meas-features (base) (getf (costm-props (find-cost-model base)) :features))
(defun x86-meas-avx-p (base) (and (member "avx" (x86-meas-features base) :test #'string=) t))
(defun x86-meas-avx512-p (base) (and (member "avx512f" (x86-meas-features base) :test #'string=) t))

(defun x86-meas-reads-p (body syms)
  "does BODY read one of SYMS: one in a place that is not the target of a SETQ or PSETQ"
  (cond ((symbolp body) (and (member body syms) t))
        ((atom body) nil)
        ((member (car body) '(setq psetq))
         (do ((tail (cdr body) (cddr tail)) (r nil)) ((null tail) r)
           (when (x86-meas-reads-p (second tail) syms) (setq r t))))
        (t (some (lambda (x) (x86-meas-reads-p x syms)) body))))

(defun x86-meas-flags-rw-p (body)
  (and (x86-meas-reads-p body *x86-meas-flags*)
       (multiple-value-bind (written all) (x86-body-symbols body nil nil)
         (declare (ignore all))
         (and (intersection written *x86-meas-flags*) t))))

(defun x86-meas-operand-ok-p (o)
  (if (eq (second o) :fixed)
      (eq (third o) 'one)
      (and (member (second o) '(:reg :rm :vvvv :imm :is4 :opreg))
           (member (third o) '(gpr vec kreg imm)))))

(defun x86-meas-implicit-p (f)
  "does form F's body name a general register: an implicit operand (one-operand IMUL's RAX and RDX)"
  (multiple-value-bind (written all) (x86-body-symbols (x86f-body f) nil nil)
    (declare (ignore written))
    (and (intersection all *x86-gpr-names*) t)))

(defun x86-meas-form-ok-p (f base)
  (let ((ops (x86f-operands f)))
    (and (every #'x86-meas-operand-ok-p ops)
         (not (x86-meas-implicit-p f))
         (<= (count-if (lambda (o) (member (x86-meas-access o) '(:w :rw))) (remove-if-not #'x86-explicit-p ops)) 1)
         (<= (count-if (lambda (o) (eq (second o) :imm)) ops) 1)
         (member (x86f-vlen f) '(0 128 256))
         (x86-form-runs-p f base))))

(defun x86-meas-vex-p (f)
  (let ((e (aref *x86-enc* (x86f-index f))))
    (or (= (x86e vex e) 1) (= (x86e evex e) 1))))

(defun x86-meas-dest (f)
  "form F's destination: its first explicit operand, when the body sets it (VCOMISD's first operand is :w in
   the description, and the body writes only the flags)"
  (let ((o (first (remove-if-not #'x86-explicit-p (x86f-operands f)))))
    (and o (member (x86-meas-access o) '(:w :rw)) (not (eq (second o) :imm))
         (member (first o) (x86-body-symbols (x86f-body f) nil nil))
         o)))

(defun x86-meas-form (f class width)
  "form F as tools/isameas takes it (IM-FORM): its operands, each an IM-OP of the description's operand"
  (let* ((dest (x86-meas-dest f))
         (op (lambda (o) (isameas:make-im-op :id o :type (third o) :access (x86-meas-access o)))))
    (isameas:make-im-form
     :class class :width width :name (symbol-name (x86f-name f))
     :dest (and dest (funcall op dest))
     :sources (mapcar op (remove-if (lambda (o) (or (eq o dest) (member (second o) '(:imm :fixed))))
                                    (remove-if-not #'x86-explicit-p (x86f-operands f))))
     :flags-rw (x86-meas-flags-rw-p (x86f-body f))
     :native f)))

(defun x86-meas-forms (base)
  (let ((forms (x86-form-list)) (out nil))
    (when (x86-meas-avx-p base)
      (setq forms (append (remove-if-not #'x86-meas-vex-p forms) (remove-if #'x86-meas-vex-p forms))))
    (dolist (f forms)
      (multiple-value-bind (class width) (x86-form-class f)
        (when (and class (not (member class *x86-unmeasured*)) (x86-meas-form-ok-p f base))
          (push (x86-meas-form f class width) out))))
    (isameas:im-forms-of (nreverse out) isameas:*im-forms-per-class*)))

;;; ---- bytes ------------------------------------------------------------------------------------

(defvar *x86-meas-buf* (make-array 32 :element-type '(unsigned-byte 8) :initial-element 0))

(defun x86-meas-list (end)
  (let ((l nil))
    (dotimes (i end) (push (aref *x86-meas-buf* i) l))
    (nreverse l)))

(defun x86-meas-emit (name reg rm vvvv imm)
  (x86-meas-list (x86-emit *x86-meas-buf* 0 (x86f-index (find-x86-form name)) reg rm vvvv imm)))

(defun x86-meas-bytes (im plan)
  "the bytes of IM (an IM-FORM) with PLAN's registers"
  (let ((reg 0) (rm 0) (vvvv 0) (imm 0) (f (isameas:im-form-native im)))
    (dolist (o (x86f-operands f))
      (let* ((p (find-if (lambda (e) (eq (isameas:im-op-id (car e)) o)) plan))
             (n (if p (cdr p) 0)))
        (case (second o)
          (:reg (setq reg n))
          ((:rm :opreg) (setq rm n))
          (:vvvv (setq vvvv n))
          (:is4 (setq imm (logior imm (ash n 4))))
          (:imm (setq imm (logior imm 1))))))
    (x86-meas-list (x86-emit *x86-meas-buf* 0 (x86f-index f) reg rm vvvv imm))))

;;; ---- the kernel: the ABI's registers ----------------------------------------------------------

(defun x86-meas-gprs (abi)
  "the general registers a kernel may write, by number: all but the ABI's fixed ones"
  (let ((fixed (mapcar (lambda (r) (abi-reg-number abi r)) (abi-fixed-regs abi))))
    (loop for n from 0 below 16 unless (member n fixed) collect n)))

(defun x86-meas-counter (abi) (car (last (x86-meas-gprs abi))))

(defun x86-meas-abi-check (abi)
  (unless (string= (symbol-name (abi abi :isa)) "X86-64")
    (error "isameas: ~S is not an ABI of x86-64" abi))
  (when (abi abi :callee-saved-bits)
    (error "isameas: ~S keeps vector registers across a call (~S): a kernel does not save them yet"
           abi (abi abi :callee-saved-bits))))

(defun x86-meas-pools (abi)
  (x86-meas-abi-check abi)
  (list (cons 'gpr (butlast (x86-meas-gprs abi)))
        (cons 'vec (loop for n from 0 below 16 collect n))
        (cons 'kreg (loop for n from 1 below 8 collect n))))

(defun x86-meas-saved (abi)
  (mapcar (lambda (r) (abi-reg-number abi r)) (abi abi :callee-saved)))

(defun x86-meas-enter (abi base)
  "push the callee-saved registers, the counter from the first argument, every vector register from the
   constants (the second argument), every mask register all ones, every general register 1"
  (let ((n (x86-meas-counter abi))
        (count (abi-reg-number abi (first (abi-args abi :int))))
        (consts (abi-reg-number abi (second (abi-args abi :int))))
        (avx (x86-meas-avx-p base))
        (out nil))
    (flet ((emit (bytes) (setq out (append out bytes))))
      (dolist (r (x86-meas-saved abi)) (emit (x86-meas-emit 'push.r64 0 r 0 0)))
      (emit (x86-meas-emit 'mov.r/m64.r64 count n 0 0))
      (dotimes (v 16)
        (emit (x86-meas-list (x86-emit-mem *x86-meas-buf* 0
                                           (x86f-index (find-x86-form (if avx 'vmovdqu.ymm.ymm/m256 'movdqu.xmm.xmm/m128)))
                                           v consts 16 1 0 0 0))))
      (when (x86-meas-avx512-p base)
        (emit (x86-meas-emit 'mov.r32.imm32 0 0 0 #xFFFFFFFF))
        (loop for k from 1 below 8 do (emit (x86-meas-emit 'kmovw.k.r32 k 0 0 0))))
      (dolist (r (x86-meas-gprs abi))
        (unless (= r n) (emit (x86-meas-emit 'mov.r/m64.imm32 0 r 0 1)))))
    out))

(defun x86-meas-loop-end (abi distance)
  "DEC the counter, JNZ to the loop's start DISTANCE bytes back"
  (let ((dec (x86-meas-emit 'dec.r/m64 0 (x86-meas-counter abi) 0 0)))
    (if (<= distance 128)
        (append dec (x86-meas-emit 'jnz.rel8 0 0 0 (ldb (byte 8 0) (- distance))))
        (append dec (x86-meas-emit 'jnz.rel32 0 0 0 (ldb (byte 32 0) (- distance)))))))

(defun x86-meas-exit (abi base)
  (append (and (x86-meas-avx-p base) (x86-meas-emit 'vzeroupper 0 0 0 0))
          (apply #'append (mapcar (lambda (r) (x86-meas-emit 'pop.r64 0 r 0 0)) (reverse (x86-meas-saved abi))))
          (x86-meas-emit 'ret 0 0 0 0)))

(defun x86-meas-ref ()
  "ADD r64, 1: the reference's 1-cycle add"
  (let ((f (find-x86-form 'add.r/m64.imm8)))
    (isameas:make-im-form :class :alu :width :x :name (symbol-name (x86f-name f))
                          :dest (isameas:make-im-op :id (first (x86f-operands f)) :type 'gpr :access :rw)
                          :native f)))

(isameas:define-im-target
  :isa "x86-64" :package :isa.x86 :cost-isa :x86 :abi 'core::sysv-x86-64
  :forms #'x86-meas-forms :pools #'x86-meas-pools :encode #'x86-meas-bytes :ref #'x86-meas-ref
  :enter #'x86-meas-enter :loop-end #'x86-meas-loop-end :exit #'x86-meas-exit
  :nop (x86-meas-emit 'nop 0 0 0 0)
  :classes (lambda (base) (declare (ignore base)) (mapcar #'car *x86-cost-classes*))
  :base-file (lambda (base) (format nil "src/isa/x86/cost/~(~A~).lisp" (string base))))
