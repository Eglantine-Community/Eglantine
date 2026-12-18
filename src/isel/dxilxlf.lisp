;;;; dxilxlf.lisp - DXIL run-time translator control flow: flat LLVM 3.7 basic blocks, switches, and dynamic CRS.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Shares GPUXLF-FORMS (src/isel/gpuxlf.lisp) for control summaries,
;;;; static/dynamic control stack discovery, BRX tracking, and block
;;;; partitioning. Emits flat LLVM 3.7 basic blocks directly via
;;;; ISA.DXIL:DXIL-EMIT-BR / DXIL-EMIT-BR-COND with forward branch backpatching.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun dxilxl-flow-slots (code-words stack)
    "Slots on XL for GPUXLF walk, dynamic CRS stack, and DXIL branch backpatching."
    (let ((size (if stack (eval (getf stack :size)) 1))
          (max-fix (* 4 +scfg-blocks+)))
      `(,@(gpuxlf-slots code-words)
        (cnd 0 :type u32) (sel 0 :type u32) (lastb 0 :type u32)
        (depth 0 :type u32) ,(gpuxl-arr-slot 'dkind :u32 size) ,(gpuxl-arr-slot 'dtarget :u32 size)
        ,(gpuxl-arr-slot 'bb-map :u32 +scfg-blocks+)
        ,(gpuxl-arr-slot 'fix-ins :u32 max-fix) ,(gpuxl-arr-slot 'fix-arg :u8 max-fix)
        ,(gpuxl-arr-slot 'fix-tg :u32 max-fix) (nfix 0 :type u32))))

  (defun dxilxl-flow-forms (name isa host tilings arrays skip decode bytes gzero)
    "Generate flow functions for DXIL translator NAME wrapping GPUXLF-FORMS."
    (let* ((stack (core::find-stack isa nil))
           (size (if stack (eval (getf stack :size)) 0))
           (disc (gpuxl-discard-slot isa))
           (disc-k (and disc (gpuxl-slot-index name disc)))
           (max-fix (* 4 +scfg-blocks+)))
      (multiple-value-bind (shared flow) (gpuxlf-forms name isa host tilings arrays skip decode bytes gzero)
        (values
         (append
          shared
          (xlf-rename
           name
           `((defun xl-bool (x u)
               (declare (type xl-xl x) (type u32 u))
               (if (= (xl-dry x) 1)
                   0
                   (let ((m (xl-m x)))
                     (isa.dxil:dxil-emit-cmp2 m isa.dxil::+icmp-ne+ isa.dxil:+ty-i1+
                                              (logand u #xBFFFFFFF) (isa.dxil:dxil-const-i32 m 0)))))

             (defun xl-cond-id (x index word pc eff c)
               (declare (type xl-xl x) (type s32 index) (type (unsigned-byte ,(* 8 bytes)) word) (type u64 pc)
                        (type u8 eff) (type s64 c))
               (let* ((gb (if (= (xl-guard-static word) -1) (xl-bool x (xl-guard-emit x word)) 0))
                      (cb (if (= c -1) (xl-bool x (xl-cond-emit x index word pc eff)) 0)))
                 (declare (type u32 gb cb))
                 (if (= (xl-dry x) 1)
                     0
                     (let ((m (xl-m x)))
                       (cond ((and (/= gb 0) (/= cb 0))
                              (isa.dxil:dxil-emit-binop m isa.dxil::+binop-and+ isa.dxil:+ty-i1+ gb cb))
                             ((/= gb 0) gb)
                             ((/= cb 0) cb)
                             (t (isa.dxil:dxil-const-i1 m 1)))))))

             (defun xl-select (x c a b)
               (declare (type xl-xl x) (type u32 c a b))
               (if (= (xl-dry x) 1)
                   #x40000000
                   (logior (isa.dxil:dxil-emit-select (xl-m x) isa.dxil:+ty-i32+ c
                                                      (logand a #xBFFFFFFF) (logand b #xBFFFFFFF))
                           #x40000000)))

             ,(gpuxlf-discard-form bytes disc-k '(xl-harness x) '(xl-const-i32 x 1))

             ,@(gpuxlf-dyn-stack-forms
                size :dry-p t :bindings '((m (xl-m x))) :decls '((type isa.dxil:dxil-module m))
                :dvar (lambda (k w) (if (= w 0) `(aref (xl-dkind x) ,k) `(aref (xl-dtarget x) ,k)))
                :ld (lambda (p) `(isa.dxil:dxil-emit-load m isa.dxil:+ty-i32+ ,p))
                :st (lambda (p v) `(isa.dxil:dxil-emit-store m ,p ,v))
                :c32 (lambda (v) `(isa.dxil:dxil-const-i32 m ,v))
                :c1 (lambda (v) `(isa.dxil:dxil-const-i1 m ,v))
                :cmp-eq (lambda (a b) `(isa.dxil:dxil-emit-cmp2 m isa.dxil::+icmp-eq+ isa.dxil:+ty-i1+ ,a ,b))
                :cmp-ult (lambda (a b) `(isa.dxil:dxil-emit-cmp2 m isa.dxil::+icmp-ult+ isa.dxil:+ty-i1+ ,a ,b))
                :band (lambda (a b) `(isa.dxil:dxil-emit-binop m isa.dxil::+binop-and+ isa.dxil:+ty-i1+ ,a ,b))
                :bor (lambda (a b) `(isa.dxil:dxil-emit-binop m isa.dxil::+binop-or+ isa.dxil:+ty-i1+ ,a ,b))
                :add1 (lambda (a) `(isa.dxil:dxil-emit-binop m isa.dxil::+binop-add+ isa.dxil:+ty-i32+
                                                             ,a (isa.dxil:dxil-const-i32 m 1)))
                :sel (lambda (c a b) `(isa.dxil:dxil-emit-select m isa.dxil:+ty-i32+ ,c ,a ,b)))

             (defun xl-add-fixup (x ins arg tg)
               (declare (type xl-xl x) (type u32 ins tg) (type u8 arg))
               (let ((k (xl-nfix x)))
                 (declare (type u32 k))
                 (if (>= k ,max-fix)
                     (xl-fail x ,+dxilxl-why-room+)
                     (setf (aref (xl-fix-ins x) k) ins
                           (aref (xl-fix-arg x) k) arg
                           (aref (xl-fix-tg x) k) tg
                           (xl-nfix x) (+ k 1))))
               nil)

             (defun xl-patch-branches (x)
               (declare (type xl-xl x))
               (let ((args (isa.dxil::dxm-ins-args (xl-m x))))
                 (dotimes (k (xl-nfix x))
                   (let ((ins (aref (xl-fix-ins x) k))
                         (arg (aref (xl-fix-arg x) k))
                         (tg  (aref (xl-fix-tg x) k)))
                     (declare (type u32 ins tg) (type u8 arg))
                     (setf (aref args (+ (* ins isa.dxil::+dxil-arg-stride+) arg))
                           (aref (xl-bb-map x) tg)))))
               nil)

             (defun xl-emit-br-tg (x tg)
               (declare (type xl-xl x) (type u32 tg))
               (let ((m (xl-m x)))
                 (isa.dxil:dxil-emit-br m 0)
                 (when (= (isa.dxil:dxm-overflow m) 0)
                   (xl-add-fixup x (- (isa.dxil::dxm-ins-n m) 1) 0 tg)))
               nil)

             (defun xl-emit-br-cond-tgs (x cond t-tg f-tg)
               (declare (type xl-xl x) (type u32 cond t-tg f-tg))
               (let ((m (xl-m x)))
                 (isa.dxil:dxil-emit-br-cond m cond 0 0)
                 (when (= (isa.dxil:dxm-overflow m) 0)
                   (let ((ins (- (isa.dxil::dxm-ins-n m) 1)))
                     (xl-add-fixup x ins 0 t-tg)
                     (xl-add-fixup x ins 1 f-tg))))
               nil)

             (defun xl-emit-cascade-step (x lhs rhs tg last-p next-tg)
               "Emit one icmp.eq / br-cond comparison step in a dispatch or switch cascade."
               (declare (type xl-xl x) (type u32 lhs rhs tg next-tg) (type u1 last-p))
               (let* ((m (xl-m x))
                      (cmp (isa.dxil:dxil-emit-cmp2 m isa.dxil::+icmp-eq+ isa.dxil:+ty-i1+
                                                    lhs (isa.dxil:dxil-const-i32 m rhs)))
                      (cur-bb (isa.dxil:dxil-begin-block m)))
                 (declare (type isa.dxil:dxil-module m) (type u32 cmp cur-bb))
                 (if (/= last-p 0)
                     (xl-emit-br-cond-tgs x cmp tg next-tg)
                     (progn
                       (isa.dxil:dxil-emit-br-cond m cmp 0 (+ cur-bb 1))
                       (when (= (isa.dxil:dxm-overflow m) 0)
                         (xl-add-fixup x (- (isa.dxil::dxm-ins-n m) 1) 0 tg)))))
               nil)

             (defun xl-emit-dispatch-cascade (x blk-v n)
               "Emit icmp.eq / br-cond cascade dispatching SSA block index BLK-V to guest blocks 0..N-1."
               (declare (type xl-xl x) (type u32 blk-v n))
               (dotimes (k n)
                 (xl-emit-cascade-step x blk-v k k (if (= (+ k 1) n) 1 0) n))
               nil)

             (defun xl-emit-block (x b n)
               (declare (type xl-xl x) (type u32 b n))
               (let ((m (xl-m x)) (e (aref (xl-b-end x) b)))
                 (declare (type isa.dxil:dxil-module m) (type u32 e))
                 (when (= (xl-dry x) 0)
                   (setf (aref (xl-bb-map x) b) (isa.dxil:dxil-begin-block m)))
                 ,@(gpuxlf-block-body-forms
                    bytes skip '(xl-const-i32 x (xl-other x e))
                    :tail
                    `((when (= (xl-dry x) 0)
                        (cond ((= tm ,+xlt-none+) (xl-emit-br-tg x next))
                              ((= tm ,+xlt-goto+) (xl-emit-br-tg x (aref (xl-i-block x) (aref (xl-i-a x) e))))
                              ((= tm ,+xlt-cond+) (xl-emit-br-cond-tgs x (xl-cnd x) (aref (xl-i-block x) (aref (xl-i-a x) e)) next))
                              ((= tm ,+xlt-cexit+) (xl-emit-br-cond-tgs x (xl-cnd x) (xl-exitb x) next))
                              ((= tm ,+xlt-pop+)
                               (let ((tgv (xl-dyn-pop x (if (= (aref (xl-i-c x) e) 1) 0 (xl-cnd x))
                                                      (aref (xl-i-a x) e) next)))
                                 (xl-emit-dispatch-cascade x tgv (xl-exitb x))))
                              ((= tm ,+xlt-switch+)
                               (let ((first (aref (xl-i-vals x) e))
                                     (nc (aref (xl-i-nvals x) e)))
                                 (declare (type u32 first nc))
                                 (if (= nc 0)
                                     (xl-emit-br-tg x next)
                                     (dotimes (k nc)
                                       (let* ((addr (aref (xl-vals x) (+ first k)))
                                              (rv (aref (xl-rvals x) (+ first k)))
                                              (tg (aref (xl-i-block x) (xl-index addr n))))
                                         (declare (type u32 addr rv tg))
                                         (xl-emit-cascade-step x (logand (xl-sel x) #xBFFFFFFF) rv tg
                                                               (if (= (+ k 1) nc) 1 0) next))))))
                              (t (xl-emit-br-tg x (xl-exitb x)))))))))

             (defun xl-flow (x n entry)
               (declare (type xl-xl x) (type u32 n entry))
               (setf (xl-dynamic x) 0 (xl-cnd x) 0 (xl-sel x) 0 (xl-nfix x) 0)
               (dotimes (k ,(max size 1)) (setf (aref (xl-dkind x) k) 0 (aref (xl-dtarget x) k) 0))
               (xl-discover x n entry)
               (when (and (= (xl-why x) 0) (= (xl-restart x) 1))
                 (setf (xl-dynamic x) 1 (xl-any-dynamic x) 1)
                 (xl-discover x n entry))
               (when (= (xl-why x) 0) (xl-number-blocks x n entry))
               (when (= (xl-why x) 0)
                 (let ((nb (xl-exitb x)) (m (xl-m x)))
                   (declare (type u32 nb) (type isa.dxil:dxil-module m))
                   (dotimes (b nb)
                     (when (= (xl-why x) 0)
                       (xl-emit-block x b n)))
                   (when (and (= (xl-dry x) 0) (= (xl-why x) 0))
                     (setf (aref (xl-bb-map x) nb) (isa.dxil:dxil-begin-block m))
                     (xl-patch-branches x)
                     (if (< (+ (xl-cur-part x) 1) (xl-parts x))
                         (isa.dxil:dxil-emit-br m (+ (isa.dxil:dxil-begin-block m) 1))
                         (progn
                           (if (= (xl-harness x) 1)
                               (xl-harness-fini x)
                               (progn (xl-discard-end x) (xl-outputs x)))
                           (isa.dxil:dxil-emit-ret-void m))))))
               nil))))
         flow)))))
