;;;; dxilrdna.lisp - DXIL -> RDNA 2: each DXIL operation covered by RDNA's VALU tiles and proved, and a compute kernel's dwords.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The pair front of DXIL (src/isa/dxil) as a guest and RDNA 2 (src/isa/rdna) as the host, for the raw
;;;; amdgpu host (XSPE_GPU=amdgpu, dx12rdna.lisp); onto SPIR-V DXIL goes through grv (grvop.lisp). The maintainer chose
;;;; a direct cover (not the generic front of rdnaxl.lisp):
;;;;
;;;;   1. each operation of *DXIL-GUEST-INT-OPS* and *DXIL-GUEST-FLOAT-OPS* (dxil.lisp), its semantics
;;;;      ISA.DXIL:DXIL-SEM-LAMBDA's, covered by the RDNA lane tiles (rdna.lisp: :rdna-scalar for the integer
;;;;      and boolean operations, :rdna-float where a float is read or written), with the host's declared
;;;;      identities (its :alternatives); the cheapest cover by the RDNA cost model
;;;;   2. every plan proved equal to the operation's semantics by PROVE-SAME (the SAT solver), under the
;;;;      operation's precondition (where DXIL leaves the result undefined, nothing is asked). A float result
;;;;      is proved where the guest's result is no NaN (:proved-non-nan): the prover leaves a host float
;;;;      form's NaN result free, and DXIL's NaN is any NaN *(unverified: D3D's rule that a NaN result
;;;;      may be any NaN, from memory)*, where the guest's description gives the canonical one. A plan that is
;;;;      not proved is not used: DXIL->RDNA-KERNEL refuses its operation
;;;;   3. no plan written by hand: an operation the cover misses is named (PRINT-DXILRDNA-TILINGS), a gap of
;;;;      the RDNA tiles (the lane masks' SALU operations: DXIL's and, or, xor and compares of booleans) or
;;;;      of the declared identities
;;;;
;;;; DXIL->RDNA-KERNEL makes, at build time, a wave32 compute kernel's dwords for a sequence of DXIL
;;;; operations, with ISA.RDNA's encoder (no assembler), in the ABI of pm4.lisp's RDNA-IB-DISPATCH-W32: s[0:1]
;;;; the arguments' address, which is the kernel's io words. The kernel reads its inputs from the io words 0,
;;;; 1, ... (at most 8: one s_load_dwordx8), and writes its result to the io word after them, as
;;;; DXIL->SPV-TRANSLATE's module does with its buffer. One lane is enough (the dispatch's group is one lane).
;;;;
;;;;   s_load_dwordx8 s[4:11], s[0:1], 0      the inputs
;;;;   s_waitcnt 0
;;;;   v_mov_b32 v1, 0                          the store's offset
;;;;   v_mov_b32 v(2+i), s(4+i)                 an input of 32 bits; a boolean: v_cmp_ne_u32 s(12+i), s(4+i), 0
;;;;   ...                                      the plans' VOP3 forms: a value a new VGPR, a boolean a new SGPR
;;;;   v_cndmask_b32 vR, 0, 1, sB               a boolean result as 0 or 1
;;;;   global_store_dword v1, vR, s[0:1] offset:4n
;;;;   s_waitcnt 0
;;;;   s_endpgm
;;;;
;;;; A constant is an inline operand where its bits have one (0 to 64, -1 to -16; for a float operand also
;;;; 0.5, 1.0, 2.0, 4.0 and their negatives: [RDNA2ISA], the source operands 240 to 247), else a VGPR loaded with a literal.
;;;;
;;;; The float environment: the description's (*DXIL-FENV*, f32 denormals preserved), which is the tiles' (IEEE),
;;;; so the kernel is dispatched with FLOAT_MODE F0h (f32 and f16/f64 denormals preserved, round to nearest even:
;;;; COMPUTE_PGM_RSRC1 [19:12] [LLVMAMDGPU]), +DXILRDNA-FLOAT-MODE+. The fill kernel's C0h flushes f32
;;;; denormals: a DXIL kernel dispatched with it would not be the kernel proved.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(dxilrdna-match dxilrdna-tilings print-dxilrdna-tilings dxil->rdna-kernel +dxilrdna-float-mode+))

  (defconstant +dxilrdna-float-mode+ #xF0
    "FLOAT_MODE of a DXIL kernel: round to nearest even, f32, f16 and f64 denormals preserved [LLVMAMDGPU]")

  (defun dxilrdna-float-p (rkind okinds) (or (eq rkind :f32) (member :f32 okinds)))

  (defun dxilrdna-host (rkind okinds)
    "the host table of an operation: RDNA's lane tiles, prices and declared identities (rdna.lisp:
     :rdna-float's where a float is read or written, else :rdna-scalar's), with DXIL's lane leaves (a lane
     parameter, a constant of 32 bits, a boolean 0 or 1: DXIL-SCALAR-LEAF-P), not a CPU guest's registers"
    (let ((h (copy-list (if (dxilrdna-float-p rkind okinds) (rdna-float-host) (rdna-scalar-host)))))
      (setf (getf h :leaf-p) #'dxil-scalar-leaf-p)
      h))

  (defun dxilrdna-semantics (op rkind okinds)
    "DXIL operation OP at RKIND (OKINDS) -> its lane parameters, its defined body and its precondition (nil:
     always defined)"
    (let ((rtype (dxil-lane-type rkind 1)) (ops (mapcar (lambda (k) (dxil-lane-type k 1)) okinds)))
      (multiple-value-bind (params body)
          (if (dxilrdna-float-p rkind okinds)
              (dxil-float-body op rtype ops isa.dxil::*dxil-fenv* 1)
              (let ((lam (canon (let-inline (isa.dxil:dxil-sem-lambda op rtype :ops ops)))))
                (values (second lam) (car (last (cddr lam))))))
        (multiple-value-bind (defined assume) (op-strip-undef body)
          (values params defined assume)))))

  (defun dxilrdna-match (op rkind okinds)
    "DXIL operation OP at RKIND (OKINDS) covered by RDNA's lane tiles and proved -> cost, plan, status
     (:proved, or the prover's :refuted, :unknown or :unsupported, or :unmatched: no cover) and the host table"
    (let ((host (dxilrdna-host rkind okinds)))
      (multiple-value-bind (params body assume) (dxilrdna-semantics op rkind okinds)
        (unless params
          (return-from dxilrdna-match (values nil nil :unmatched host)))
        (multiple-value-bind (cost plan)
            (with-isel-host (host)
              (let ((*alternatives* (getf host :alternatives)) (*uwidth-leaf* nil))
                (cover (explicit-conditions body) rkind params (make-hash-table :test 'equal))))
          (if (null plan)
              (values nil nil :unmatched host)
              (let* ((h (catch 'unprovable (host-plan-expr plan host)))
                     (nan-free (and (eq rkind :f32) `(not (fnan-p :f32 ,body))))
                     (res (if (and (consp h) (eq (car h) :unsupported))
                              h
                              (prove-same body h :fields (mapcar (lambda (p k) (cons p (op-kind-width k)))
                                                                 params okinds)
                                                 :assume (if (and assume nan-free) `(and ,assume ,nan-free)
                                                             (or assume nan-free))))))
                (values cost plan (if (and nan-free (eq (car res) :proved)) :proved-non-nan (car res)) host)))))))

  (defvar *dxilrdna-tilings* nil)

  (defun dxilrdna-tilings ()
    "every DXIL guest operation (dxil.lisp): (op kind rkind okinds cost plan status)"
    (or *dxilrdna-tilings*
        (setq *dxilrdna-tilings*
              (mapcar (lambda (spec)
                        (destructuring-bind (op rkind okinds) spec
                          (multiple-value-bind (cost plan status) (dxilrdna-match op rkind okinds)
                            (list op (if (dxilrdna-float-p rkind okinds) :float :int) rkind okinds cost plan status))))
                      (append *dxil-guest-int-ops* *dxil-guest-float-ops*)))))

  (defun print-dxilrdna-tilings ()
    (let ((ts (dxilrdna-tilings)) (*print-pretty* nil))
      (dolist (x ts)
        (destructuring-bind (op kind rkind okinds cost plan status) x
          (declare (ignore kind))
          (format t "~A ~(~A~) ~(~A~) -> ~S (cost ~S, ~(~A~))~%" op rkind okinds (and plan (plan-ssa plan)) cost
                  status)))
      (dolist (kind '(:int :float))
        (let ((mine (remove kind ts :key #'second :test-not #'eq)))
          (format t "dxil->rdna ~(~A~): ~D operations, ~D proved (a float where its result is no NaN); not proved:~{ ~A~}~%" kind (length mine)
                  (count-if (lambda (x) (member (seventh x) '(:proved :proved-non-nan))) mine)
                  (mapcar (lambda (x) (format nil "~A~(~A~)(~(~A~))" (first x) (third x) (seventh x)))
                          (remove-if (lambda (x) (member (seventh x) '(:proved :proved-non-nan))) mine)))))))

  ;; ---- the kernel ----

  (defun dxilrdna-words (name &rest fields)
    "the dwords of RDNA instruction NAME (ISA.RDNA's encoder)"
    (multiple-value-bind (w n) (apply #'isa.rdna:rdna-encode name fields)
      (loop for i below n collect (ldb (byte 32 (* 32 i)) w))))

  (defun dxilrdna-vop3-words (name &rest fields)
    (multiple-value-bind (w n) (apply #'isa.rdna::rdna-encode-vop3 name fields)
      (loop for i below n collect (ldb (byte 32 (* 32 i)) w))))

  (defparameter *dxilrdna-float-inline*
    '((#x3F000000 . 240) (#xBF000000 . 241) (#x3F800000 . 242) (#xBF800000 . 243)
      (#x40000000 . 244) (#xC0000000 . 245) (#x40800000 . 246) (#xC0800000 . 247))
    "the inline float constants' bits and operands ([RDNA2ISA], the source operands 240 to 247)")

  (defun dxil->rdna-kernel (ops)
    "the wave32 kernel of the DXIL operations OPS, each (dst op rkind okinds (arg ...)) as DXIL->SPV-TRANSLATE
     takes them (an argument a value of an earlier operation, an integer, or a symbol: the next input, in
     order) -> the kernel's dwords (a list), its VGPR count and the io word of its result. An operation with no
     proved plan, or more than 8 inputs, is refused (an error at build time, with its name)"
    (let ((code nil) (vnext 2) (snext 12) (env nil) (inputs 0) (last-reg nil) (last-kind nil))
      (labels ((put (words) (setq code (append code words)))
               (new-v () (prog1 (+ 256 vnext) (incf vnext)))
               (new-s () (prog1 snext (incf snext)))
               (const (x kind)
                 (let ((x (ldb (byte 32 0) x)))
                   (or (isa.rdna:rdna-inline-operand x)
                       (and (eq kind :f32) (cdr (assoc x *dxilrdna-float-inline*)))
                       (let ((v (new-v)))
                         (put (dxilrdna-words 'v_mov_b32 :vdst (- v 256) :src0 isa.rdna:+src-literal+))
                         (put (list x))
                         v))))
               (bool-const (x)
                 ;; a boolean constant as a lane mask: all lanes (exec's), or none
                 (let ((s (new-s)))
                   (put (dxilrdna-words 's_mov_b32 :sdst s :ssrc0 (if (eql x 0) (+ isa.rdna:+src-zero+ 0)
                                                                    (isa.rdna:rdna-inline-operand #xFFFFFFFF))))
                   s))
               (input (a kind)
                 (when (>= inputs 8)
                   (error "DXIL->RDNA-KERNEL: more than 8 inputs (~S)" a))
                 (let ((sreg (+ 4 inputs)))
                   (incf inputs)
                   (if (eq kind :bool)
                       (let ((s (new-s)))
                         (put (dxilrdna-vop3-words 'v_cmp_ne_u32 :vdst s :src0 sreg :src1 isa.rdna:+src-zero+))
                         s)
                       (let ((v (new-v)))
                         (put (dxilrdna-words 'v_mov_b32 :vdst (- v 256) :src0 sreg))
                         v))))
               (operand (a kind)
                 (cond ((integerp a) (if (eq kind :bool) (bool-const a) (const a kind)))
                       ((cdr (assoc a env :test #'equal)))
                       (t (let ((r (input a kind))) (push (cons a r) env) r))))
               (emit-plan (plan leaf-map tiles)
                 ;; the plan's SSA (shared nodes once) as VOP3 forms -> the register of its value
                 (let ((done nil))
                   (labels ((reg (p kind)
                              (cond ((eq (car p) :leaf)
                                     (let ((x (second p)))
                                       (if (integerp x) (operand x kind) (cdr (assoc x leaf-map)))))
                                    ((cdr (assoc p done :test #'eq)))
                                    (t (let* ((tile (or (find (second p) tiles :key (lambda (x) (getf x :op))
                                                                               :test #'equal)
                                                        (error "DXIL->RDNA-KERNEL: no tile ~S" (second p))))
                                              (args (mapcar #'reg (cddddr p) (getf tile :okinds)))
                                              (dst (if (eq (getf tile :rkind) :bool) (new-s) (new-v)))
                                              (name (intern (string-upcase (getf tile :op)) :isa.rdna)))
                                         (put (apply #'dxilrdna-vop3-words name
                                                     :vdst (if (eq (getf tile :rkind) :bool) dst (- dst 256))
                                                     (loop for k in '(:src0 :src1 :src2) for a in args
                                                           append (list k a))))
                                         (push (cons p dst) done)
                                         dst)))))
                     (reg plan nil)))))
        (put (dxilrdna-words 's_load_dwordx8 :sdata 4 :sbase 0 :offset 0 :soffset isa.rdna:+src-null+))
        (put (dxilrdna-words 's_waitcnt :simm16 0))
        (put (dxilrdna-words 'v_mov_b32 :vdst 1 :src0 isa.rdna:+src-zero+))
        (dolist (o ops)
          (destructuring-bind (dst op rkind okinds args) o
            (multiple-value-bind (cost plan status host) (dxilrdna-match op rkind okinds)
              (declare (ignore cost))
              (unless (member status '(:proved :proved-non-nan))
                (error "DXIL->RDNA-KERNEL: no proved RDNA plan for DXIL ~A ~(~S ~S~) (~(~A~))" op rkind okinds
                       status))
              (let* ((params (dxilrdna-semantics op rkind okinds))
                     (leaf-map (mapcar (lambda (p a k) (cons p (operand a k))) params args okinds))
                     (r (emit-plan plan leaf-map (host-plan-tiles host))))
                (push (cons dst r) env)
                (setq last-reg r last-kind rkind)))))
        (when last-reg
          (let ((v (if (eq last-kind :bool)
                       (let ((v (new-v)))
                         (put (dxilrdna-vop3-words 'v_cndmask_b32 :vdst (- v 256) :src0 isa.rdna:+src-zero+
                                                   :src1 (isa.rdna:rdna-inline-operand 1) :src2 last-reg))
                         v)
                       last-reg)))
            (put (dxilrdna-words 'global_store_dword :addr 1 :data (- v 256) :saddr 0 :offset (* 4 inputs)))))
        (put (dxilrdna-words 's_waitcnt :simm16 0))
        (put (dxilrdna-words 's_endpgm))
        (values code vnext inputs)))))
