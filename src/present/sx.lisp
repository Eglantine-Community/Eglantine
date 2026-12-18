;;;; sx.lisp - integer shader expressions: Lisp forms written as SPIR-V instructions when a shader is built.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The presenter's compute shaders (raster.lisp) are integer arithmetic on
;;;; 32-bit and 64-bit signed values; SX writes such a form as the SPIR-V
;;;; instructions that compute it, into the module *PRESENT-SPV* (shader.lisp),
;;;; at expansion time: the form becomes a nest of SPV-OP calls that run when
;;;; the shader is built, each returning its result id.
;;;;
;;;;   (sx (+ (* a 3) (ash b -4)))        ; a, b: Lisp variables holding ids of i32 values
;;;;   (sx (if (< x 0) 0 x))              ; OpSelect: both arms are computed
;;;;   (sx (let ((d (- x x0))) (* d d)))  ; a value named once
;;;;   (sx (ash (* (i64 a) (i64 b)) -32)) ; a 64-bit product's high word, still an i64
;;;;
;;;; Forms: integers (i32 constants), symbols (ids), + - * (two's complement),
;;;; logand logior logxor lognot, (ash x k) with a literal K (left, or right
;;;; arithmetic), (shl x n) (shr x n) (lsr x n) by an id, (truncate a b) and
;;;; (rem a b) (Lisp's: the quotient towards zero, the remainder of the
;;;; dividend's sign; B must not be 0), comparisons < <= > >= = /= (bool),
;;;; and or not, (if c a b), min max (clamp x lo hi), let, (param k) a word
;;;; of the dispatch's parameters (an id, or a keyword named by
;;;; DEFINE-SX-PARAMS), (up k) word K of the upload chunk the parameters lie
;;;; in (bulk data: RASTER.LISP's PRESENT-RASTER-BLOCK-DATA), (mem x y) a
;;;; texel of the rasterizer's memory (both wrapped to its size), and the
;;;; forms DEFINE-SX defines in these terms. A form whose head is none of
;;;; these is evaluated as Lisp: it must give an id.
;;;;
;;;; Widths: a value is an i32 or an i64, as the form that made it; an
;;;; operation on both widens the i32 (sign-extended) and gives an i64, so a
;;;; form computes what Lisp computes on the same integers as long as no value
;;;; leaves its width (an i32 product of two i32 wraps; widen first). (i64 x)
;;;; sign-extends (a literal: a 64-bit constant), (u64 x) zero-extends an i32,
;;;; (i32 x) keeps an i64's low 32 bits. The width of each id is kept while the
;;;; shader is built (SX-KIND), so ids made outside SX are i32. 64-bit values
;;;; need a device with shaderInt64: the capability and the type are declared
;;;; at their first use, so a shader without them is the same module as before;
;;;; asked of a device without it, the module is left incomplete (said once)
;;;; and gives no pipeline.
;;;;
;;;; Floats, for the GPUs whose reference interpolates in floats (the GS
;;;; in an HLE build, docs/gfx.md): (f32 x) and (f64 x) convert an integer
;;;; (signed) or the other float, or are a constant of a literal; (bits-f32
;;;; x) takes an i32's bits as a float; f+ f- f* f/ (the wider float of the
;;;; two; +, - and * not contracted into fused multiply-adds, so each rounds
;;;; once as on the CPU; f/ is Vulkan's, 2.5 ULP), f< f<= f> f>= f= (bool),
;;;; (fmax a b), (fabs x), (ffloor x), and (floor-i32 x) (floor-i64 x): the
;;;; floor as an integer. 64-bit floats need shaderFloat64, as i64 needs
;;;; shaderInt64. An operation that mixes an integer and a float, other than
;;;; these conversions, leaves the module incomplete (said once).
;;;;
;;;; The memory's texels are 16 or 32 bits (*SX-MEM-BITS*: RASTER.LISP's
;;;; PRESENT-RASTER-MEMORY). In a 32-bit memory SX-MEM-AND and SX-MEM-OR
;;;; change a word atomically: two invocations that each own some of its bits
;;;; (the two 16-bit pixels of a GS word) write them without losing either.

(in-package :present)

(declaim (type u32 *sx-void* *sx-i32* *sx-u32* *sx-bool* *sx-f32* *sx-v2i* *sx-v3u* *sx-v4u* *sx-v4f*
               *sx-p-param* *sx-params* *sx-mem-type* *sx-mem* *sx-mem-image* *sx-out-type* *sx-out*
               *sx-gid* *sx-mem-w* *sx-mem-h* *sx-mem-bits* *sx-i64* *sx-u64* *sx-up* *sx-p-texel* *sx-said*
               *sx-f64* *sx-glsl* *sx-main-fn-ty*
               *sx-p-priv-i32* *sx-p-priv-u32* *sx-terminated* *sx-if-top* *sx-loop-top*)
         (type u8 *sx-wrote-mem* *sx-wrote-out*))
(defparameter *sx-wrote-mem* 0 "1 when current SX shader writes binding 0 (mem)")
(defparameter *sx-wrote-out* 0 "1 when current SX shader writes binding 2 (out)")
(defparameter *sx-void* 0)
(defparameter *sx-i32* 0)
(defparameter *sx-u32* 0)
(defparameter *sx-bool* 0)
(defparameter *sx-f32* 0)
(defparameter *sx-v2i* 0)
(defparameter *sx-v3u* 0)
(defparameter *sx-v4u* 0)
(defparameter *sx-v4f* 0)
(defparameter *sx-p-param* 0)       ; pointer to an i32 of the parameters
(defparameter *sx-params* 0)        ; the parameters: binding 1
(defparameter *sx-mem-type* 0)      ; the rasterizer's memory, binding 0: R16ui or R32ui
(defparameter *sx-mem* 0)
(defparameter *sx-mem-image* 0)     ; loaded in the function
(defparameter *sx-out-type* 0)      ; the output picture, binding 2: Rgba8
(defparameter *sx-out* 0)           ; loaded where a pixel is written, so only the shader that
                                    ; shows reads binding 2, which is set once that picture exists
(defparameter *sx-gid* 0)           ; GlobalInvocationId
(defparameter *sx-mem-w* 1024)      ; the memory's size: powers of two
(defparameter *sx-mem-h* 512)
(defparameter *sx-mem-bits* 16)     ; its texels' bits: 16 or 32
;; made at their first use in a module (0 until then): the 64-bit types, the upload chunk (binding 3),
;; a pointer to a texel of the memory (atomics)
(defparameter *sx-i64* 0)
(defparameter *sx-u64* 0)
(defparameter *sx-up* 0)
(defparameter *sx-p-texel* 0)
(defparameter *sx-f64* 0)
(defparameter *sx-glsl* 0)          ; the GLSL.std.450 import (Floor, FAbs, FMax)
(defparameter *sx-said* 0)          ; 1 once SX-INCOMPLETE said why a module was not built
(defparameter *sx-main-fn-ty* 0)
(defparameter *sx-p-priv-i32* 0)
(defparameter *sx-p-priv-u32* 0)
(defparameter *sx-terminated* 0)
(defparameter *sx-if-top* 0)
(defparameter *sx-loop-top* 0)

;; the width of each id of the module being built: 0 i32, 1 i64, 2 bool, 3 f32, 4 f64 (ids past the
;; table: the module is left incomplete)
(defconstant +sx-kinds+ 65536)
(declaim (type (simple-array (unsigned-byte 8) (65536)) *sx-kinds*))
(defvar *sx-kinds* (make-array 65536 :element-type '(unsigned-byte 8) :initial-element 0))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *sx-param-names* nil "((keyword . word index) ...): DEFINE-SX-PARAMS")
  (defvar *sx-expanders* nil "((name lambda-list body) ...): DEFINE-SX")
  ;; operations of two integers: the narrower one widened, the result of the width of both
  (defparameter *sx-binary*
    '((+ . OpIAdd) (- . OpISub) (* . OpIMul) (logand . OpBitwiseAnd) (logior . OpBitwiseOr)
      (logxor . OpBitwiseXor) (truncate . OpSDiv) (rem . OpSRem)))
  ;; shifts: the result of the shifted value's width, the count of any
  (defparameter *sx-shift*
    '((shl . OpShiftLeftLogical) (shr . OpShiftRightArithmetic) (lsr . OpShiftRightLogical)))
  (defparameter *sx-compare*
    '((< . OpSLessThan) (<= . OpSLessThanEqual) (> . OpSGreaterThan) (>= . OpSGreaterThanEqual)
      (= . OpIEqual) (/= . OpINotEqual)))
  (defparameter *sx-float-binary* '((f+ . OpFAdd) (f- . OpFSub) (f* . OpFMul) (f/ . OpFDiv)))
  (defparameter *sx-float-compare*
    '((f< . OpFOrdLessThan) (f<= . OpFOrdLessThanEqual) (f> . OpFOrdGreaterThan) (f>= . OpFOrdGreaterThanEqual)
      (f= . OpFOrdEqual)))

  (defun sx-binop (op a b)
    "the form of OP on the ids of forms A and B, both at the wider of their widths;
     when OpSRem is banned by the build's driver table, emit a - OpSDiv(a, b) * b"
    (if (and (eq op 'OpSRem) (driver-banned :spirv "OpSRem"))
        `(sx-rem-sdiv ,a ,b)
        (let ((x (gensym "A")) (y (gensym "B")) (k (gensym "K")))
          `(let* ((,x ,a) (,y ,b) (,k (sx-join ,x ,y)))
             (sx-note (isa.spirv:spv-op *present-spv* ,op (sx-type ,k) :new (sx-as ,k ,x) (sx-as ,k ,y)) ,k)))))

  (defun sx-shift (op a n)
    (let ((x (gensym "A")) (k (gensym "K")))
      `(let* ((,x ,a) (,k (sx-kind ,x)))
         (sx-note (isa.spirv:spv-op *present-spv* ,op (sx-type ,k) :new ,x ,n) ,k))))

  (defun sx-unop (op a)
    (let ((x (gensym "A")) (k (gensym "K")))
      `(let* ((,x ,a) (,k (sx-kind ,x)))
         (sx-note (isa.spirv:spv-op *present-spv* ,op (sx-type ,k) :new ,x) ,k))))

  (defun sx-compile (f)
    (cond
      ((integerp f) `(sx-const ,(if (>= f #x80000000) (- f #x100000000) f)))
      ((symbolp f) f)
      ((not (consp f)) (error "sx: ~S is not an expression" f))
      (t
       (let ((head (car f)) (args (cdr f)))
         (cond
           ((and (eq head '-) (null (cdr args))) (sx-unop 'OpSNegate (sx-compile (car args))))
           ((assoc head *sx-binary*)
            (let ((op (cdr (assoc head *sx-binary*))))
              (reduce (lambda (acc x) (sx-binop op acc (sx-compile x))) (cdr args)
                      :initial-value (sx-compile (car args)))))
           ((assoc head *sx-shift*)
            (sx-shift (cdr (assoc head *sx-shift*)) (sx-compile (first args)) (sx-compile (second args))))
           ((eq head 'lognot) (sx-unop 'OpNot (sx-compile (car args))))
           ((eq head 'ash)
            (let ((k (second args)))
              (unless (integerp k) (error "sx: (ash x k) wants a literal k, not ~S" k))
              (cond ((= k 0) (sx-compile (car args)))
                    ((> k 0) (sx-shift 'OpShiftLeftLogical (sx-compile (car args)) `(sx-const ,k)))
                    (t (sx-shift 'OpShiftRightArithmetic (sx-compile (car args)) `(sx-const ,(- k)))))))
           ((assoc head *sx-compare*)
            (let ((x (gensym "A")) (y (gensym "B")) (k (gensym "K")))
              `(let* ((,x ,(sx-compile (first args))) (,y ,(sx-compile (second args))) (,k (sx-join ,x ,y)))
                 (sx-note (isa.spirv:spv-op *present-spv* ,(cdr (assoc head *sx-compare*)) *sx-bool* :new
                                            (sx-as ,k ,x) (sx-as ,k ,y))
                          2))))
           ((member head '(and or))
            (let ((op (if (eq head 'and) 'OpLogicalAnd 'OpLogicalOr)))
              (reduce (lambda (acc x)
                        `(sx-note (isa.spirv:spv-op *present-spv* ,op *sx-bool* :new ,acc ,(sx-compile x)) 2))
                      (cdr args) :initial-value (sx-compile (car args)))))
           ((eq head 'not) `(sx-note (isa.spirv:spv-op *present-spv* OpLogicalNot *sx-bool* :new ,(sx-compile (car args))) 2))
           ((eq head 'if)
            (let ((c (gensym "C")) (x (gensym "A")) (y (gensym "B")) (k (gensym "K")))
              `(let* ((,c ,(sx-compile (first args))) (,x ,(sx-compile (second args))) (,y ,(sx-compile (third args)))
                      (,k (sx-join ,x ,y)))
                 (sx-note (isa.spirv:spv-op *present-spv* OpSelect (sx-type ,k) :new ,c (sx-as ,k ,x) (sx-as ,k ,y))
                          ,k))))
           ((member head '(min max))
            (let ((x (gensym "X")) (y (gensym "Y")) (k (gensym "K")) (a (gensym "A")) (b (gensym "B")))
              `(let* ((,x ,(sx-compile (first args))) (,y ,(sx-compile (second args))) (,k (sx-join ,x ,y))
                      (,a (sx-as ,k ,x)) (,b (sx-as ,k ,y)))
                 (sx-note (isa.spirv:spv-op *present-spv* OpSelect (sx-type ,k) :new
                                            (isa.spirv:spv-op *present-spv* ,(if (eq head 'min) 'OpSLessThan 'OpSGreaterThan)
                                                              *sx-bool* :new ,a ,b)
                                            ,a ,b)
                          ,k))))
           ((eq head 'clamp) (sx-compile `(max (min ,(first args) ,(third args)) ,(second args))))
           ((eq head 'let)
            `(let* ,(mapcar (lambda (b) (list (first b) (sx-compile (second b)))) (first args))
               ,@(butlast (cdr args))
               ,(sx-compile (car (last (cdr args))))))
           ((assoc head *sx-float-binary*)
            (let ((x (gensym "A")) (y (gensym "B")) (k (gensym "K")))
              `(let* ((,x ,(sx-compile (first args))) (,y ,(sx-compile (second args))) (,k (sx-fjoin ,x ,y)))
                 (sx-exact (sx-note (isa.spirv:spv-op *present-spv* ,(cdr (assoc head *sx-float-binary*)) (sx-type ,k) :new
                                                      (sx-as ,k ,x) (sx-as ,k ,y))
                                    ,k)
                           ,(if (eq head 'f/) 0 1)))))
           ((assoc head *sx-float-compare*)
            (let ((x (gensym "A")) (y (gensym "B")) (k (gensym "K")))
              `(let* ((,x ,(sx-compile (first args))) (,y ,(sx-compile (second args))) (,k (sx-fjoin ,x ,y)))
                 (sx-note (isa.spirv:spv-op *present-spv* ,(cdr (assoc head *sx-float-compare*)) *sx-bool* :new
                                            (sx-as ,k ,x) (sx-as ,k ,y))
                          2))))
           ((member head '(f32 f64))
            (if (or (integerp (first args)) (floatp (first args)))
                (if (eq head 'f32)
                    `(sx-constf (f32-bits (float ,(first args) 1.0)))
                    `(sx-constd (f64-bits (float ,(first args) 1.0d0))))
                `(sx-tofloat ,(if (eq head 'f32) 3 4) ,(sx-compile (first args)))))
           ((eq head 'bits-f32) `(sx-note (isa.spirv:spv-op *present-spv* OpBitcast *sx-f32* :new ,(sx-compile (first args))) 3))
           ((eq head 'fmax) `(sx-glsl2 (isa.spirv::glsl-inst FMax) ,(sx-compile (first args)) ,(sx-compile (second args))))
           ((eq head 'fabs) `(sx-glsl1 (isa.spirv::glsl-inst FAbs) ,(sx-compile (first args))))
           ((eq head 'ffloor) `(sx-glsl1 (isa.spirv::glsl-inst Floor) ,(sx-compile (first args))))
           ((eq head 'floor-i32) `(sx-floor-int 0 ,(sx-compile (first args))))
           ((eq head 'floor-i64) `(sx-floor-int 1 ,(sx-compile (first args))))
           ((eq head 'i64)
            (if (integerp (first args))
                `(sx-const64 ,(ldb (byte 64 0) (first args)))
                `(sx-as 1 ,(sx-compile (first args)))))
           ((eq head 'u64) `(sx-zext ,(sx-compile (first args))))
           ((eq head 'i32) `(sx-as 0 ,(sx-compile (first args))))
           ((eq head 'param)
            (if (keywordp (first args))
                `(sx-param (sx-const ,(or (cdr (assoc (first args) *sx-param-names*))
                                          (error "sx: no parameter ~S" (first args)))))
                `(sx-param ,(sx-compile (first args)))))
           ((eq head 'up) `(sx-up ,(sx-compile (first args))))
           ((assoc head *sx-expanders*)
            (destructuring-bind (params body) (cdr (assoc head *sx-expanders*))
              (sx-compile (sublis (mapcar #'cons params args) body))))
           ((eq head 'mem) `(sx-mem-read ,(sx-compile (first args)) ,(sx-compile (second args))))
           (t f)))))))

;; (define-sx name (args) form): a form of SX written in SX, its arguments substituted (pure forms:
;; an argument used twice is computed twice; bind it with LET first)
(defmacro define-sx (name params form)
  `(eval-when (:compile-toplevel :load-toplevel :execute)
     (setq *sx-expanders* (cons '(,name ,params ,form) (remove ',name *sx-expanders* :key #'car)))
     ',name))

;; (define-sx-params :a :b ...): the parameter words' names, from word 0; (n :name) skips to N
(defmacro define-sx-params (&rest names)
  (let ((k 0) (out nil))
    (dolist (n names)
      (if (consp n)
          (progn (setq k (first n)) (push (cons (second n) k) out) (incf k))
          (progn (push (cons n k) out) (incf k))))
    `(eval-when (:compile-toplevel :load-toplevel :execute)
       (setq *sx-param-names* (append ',(nreverse out) *sx-param-names*))
       nil)))

(defmacro sx-param-index (name)
  "the word index of parameter NAME"
  (or (cdr (assoc name *sx-param-names*)) (error "no shader parameter ~S" name)))

(defmacro sx (form)
  "the SPIR-V for the integer expression FORM (see the header) -> its id"
  (sx-compile form))

(defconstant +sx-consts+ 4096)
(declaim (type (simple-array (unsigned-byte 32) (4096)) *sx-cval* *sx-cid*))
(defvar *sx-cval* (make-array 4096 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *sx-cid* (make-array 4096 :element-type '(unsigned-byte 32) :initial-element 0)) ; 0: free

(defun sx-const (v)
  "an i32 constant: one id a value in a module (a table of the module's constants, open addressing), so a
   large shader's types section holds each value once"
  (declare (type s32 v))
  (let* ((u (wrap 32 v)) (i (logand (wrap 32 (* u #x9E3779B1)) (- +sx-consts+ 1))) (n 0))
    (declare (type u32 u i n))
    (loop
      (cond ((= (aref *sx-cid* i) 0)
             (let ((id (isa.spirv:spv-op *present-spv* OpConstant *sx-i32* :new u)))
               (setf (aref *sx-cval* i) u (aref *sx-cid* i) id)
               (return id)))
            ((= (aref *sx-cval* i) u) (return (aref *sx-cid* i)))
            ((= n +sx-consts+)
             ;; the table full: a constant of its own
             (return (isa.spirv:spv-op *present-spv* OpConstant *sx-i32* :new u)))
            (t (setq i (logand (+ i 1) (- +sx-consts+ 1)) n (+ n 1)))))))

;;; ---- widths ------------------------------------------------------------------------------------

(defun sx-incomplete (why)
  "leave the module incomplete (SPV-FINISH gives 0: no pipeline), saying WHY the first time"
  (declare (type u8 why))
  (setf (isa.spirv::spvm-overflow *present-spv*) 1)
  (when (= *sx-said* 0)
    (setq *sx-said* 1)
    (host-write-string
     (case why
       (0 "present: a shader asked for 64-bit integers, which this device does not take (no shaderInt64): not built")
       (1 "present: a shader has more ids than sx's width table holds (65536): not built")
       (2 "present: a shader changes words of a 16-bit memory atomically, which Vulkan does only on 32-bit texels: not built")
       (3 "present: a shader asked for 64-bit floats, which this device does not take (no shaderFloat64): not built")
       (t "present: a shader mixes an integer and a float with no conversion between them: not built")))
    (host-newline))
  nil)

(defun sx-note (id kind)
  "ID is of width KIND (0 i32, 1 i64, 2 bool) -> ID"
  (declare (type u32 id) (type u8 kind))
  (if (< id +sx-kinds+)
      (setf (aref *sx-kinds* id) kind)
      (sx-incomplete 1))
  id)

(defun sx-kind (id)
  "the width of ID: 0 i32 (any id SX did not make), 1 i64, 2 bool"
  (declare (type u32 id))
  (if (< id +sx-kinds+) (aref *sx-kinds* id) 0))

(defun sx-join (a b)
  "the width of an operation on ids A and B: bool when both are, i64 when either is, else i32; for two
   floats (a select) the wider float"
  (declare (type u32 a b))
  (let ((ka (sx-kind a)) (kb (sx-kind b)))
    (cond ((and (= ka 2) (= kb 2)) 2)
          ((and (>= ka 3) (>= kb 3)) (if (or (= ka 4) (= kb 4)) 4 3))
          ((or (= ka 1) (= kb 1)) 1)
          (t 0))))

(defun sx-i64-type ()
  "the i64 type, declared (with the Int64 capability) at its first use -> its id, 0 without shaderInt64"
  (when (= *sx-i64* 0)
    (if (= (host-vkp-shader-int64) 0)
        (sx-incomplete 0)
        (let ((m *present-spv*))
          (isa.spirv:spv-op m OpCapability 'Int64)
          (setq *sx-i64* (isa.spirv:spv-op m OpTypeInt :new 64 1)
                *sx-u64* (isa.spirv:spv-op m OpTypeInt :new 64 0)))))
  *sx-i64*)

(defun sx-type (kind)
  "the type id of width KIND (0 i32, 1 i64, 2 bool, 3 f32, 4 f64, 5 u32)"
  (declare (type u8 kind))
  (case kind (1 (sx-i64-type)) (2 *sx-bool*) (3 *sx-f32*) (4 (sx-f64-type)) (5 *sx-u32*) (t *sx-i32*)))

(defun sx-as (kind id)
  "ID at width KIND (0 i32, 1 i64): an i32 sign-extended, an i64's low 32 bits; a bool as it is"
  (declare (type u8 kind) (type u32 id))
  (let ((k (sx-kind id)))
    (cond ((or (= k kind) (= k 2) (= kind 2)) id)
          ((or (>= k 3) (>= kind 3))
           (if (and (>= k 3) (>= kind 3))
               (sx-tofloat kind id)
               (progn (sx-incomplete 4) id)))
          ((= kind 1) (sx-note (isa.spirv:spv-op *present-spv* OpSConvert (sx-i64-type) :new id) 1))
          (t (sx-note (isa.spirv:spv-op *present-spv* OpSConvert *sx-i32* :new id) 0)))))

(defmacro sx-op-banned-p (name)
  "t if SPIR-V instruction NAME is banned by the build's driver table, a compile-time constant"
  (and (driver-banned :spirv name) t))

(defun sx-rem-sdiv (a b)
  "signed remainder a - OpSDiv(a, b) * b at the wider width of A and B (when OpSRem is banned)"
  (declare (type u32 a b))
  (let* ((k (sx-join a b)) (ty (sx-type k))
         (sa (sx-as k a)) (sb (sx-as k b))
         (q (isa.spirv:spv-op *present-spv* OpSDiv ty :new sa sb))
         (p (isa.spirv:spv-op *present-spv* OpIMul ty :new q sb)))
    (sx-note (isa.spirv:spv-op *present-spv* OpISub ty :new sa p) k)))

(defun sx-const64 (v)
  "an i64 constant of the 64 bits V"
  (declare (type u64 v))
  (sx-note (isa.spirv:spv-op *present-spv* OpConstant (sx-i64-type) :new (:u64 v)) 1))

(defun sx-f64-type ()
  "the f64 type, declared (with the Float64 capability) at its first use -> its id, 0 without shaderFloat64"
  (when (= *sx-f64* 0)
    (if (= (host-vkp-shader-float64) 0)
        (sx-incomplete 3)
        (progn (isa.spirv:spv-op *present-spv* OpCapability 'Float64)
               (setq *sx-f64* (isa.spirv:spv-op *present-spv* OpTypeFloat :new 64)))))
  *sx-f64*)

(defun sx-float-p (id) (declare (type u32 id)) (>= (sx-kind id) 3))

(defun sx-fjoin (a b)
  "the width of a float operation on A and B: f64 when either is, else f32; an integer among them leaves the
   module incomplete"
  (declare (type u32 a b))
  (unless (and (sx-float-p a) (sx-float-p b))
    (sx-incomplete 4))
  (if (or (= (sx-kind a) 4) (= (sx-kind b) 4)) 4 3))

(defun sx-exact (id contract)
  "ID, decorated NoContraction unless CONTRACT is 0 (a float + - * that rounds once, as the CPU's)"
  (declare (type u32 id contract))
  (unless (= contract 0)
    (isa.spirv:spv-op *present-spv* OpDecorate id 'NoContraction))
  id)

(defun sx-constf (bits)
  "an f32 constant of the 32 bits BITS"
  (declare (type u32 bits))
  (sx-note (isa.spirv:spv-op *present-spv* OpConstant *sx-f32* :new bits) 3))

(defun sx-constd (bits)
  "an f64 constant of the 64 bits BITS"
  (declare (type u64 bits))
  (sx-note (isa.spirv:spv-op *present-spv* OpConstant (sx-f64-type) :new (:u64 bits)) 4))

(defun sx-tofloat (kind id)
  "ID as the float of width KIND (3 f32, 4 f64): an integer converted (signed), a float widened or narrowed"
  (declare (type u8 kind) (type u32 id))
  (let ((k (sx-kind id)) (ty (if (= kind 4) (sx-f64-type) *sx-f32*)))
    (cond ((= k kind) id)
          ((>= k 3) (sx-note (isa.spirv:spv-op *present-spv* OpFConvert ty :new id) kind))
          (t (sx-note (isa.spirv:spv-op *present-spv* OpConvertSToF ty :new id) kind)))))

(defun sx-glsl ()
  "the GLSL.std.450 import, made at its first use"
  (when (= *sx-glsl* 0)
    (setq *sx-glsl* (isa.spirv:spv-op *present-spv* OpExtInstImport :new "GLSL.std.450")))
  *sx-glsl*)

(defun sx-glsl1 (inst x)
  "GLSL.std.450's INST of the float X"
  (declare (type u32 inst x))
  (let ((k (sx-kind x)))
    (unless (>= k 3) (sx-incomplete 4))
    (sx-note (isa.spirv:spv-op *present-spv* OpExtInst (sx-type k) :new (sx-glsl) inst x) k)))

(defun sx-glsl2 (inst a b)
  "GLSL.std.450's INST of the floats A and B"
  (declare (type u32 inst a b))
  (let ((k (sx-fjoin a b)))
    (sx-note (isa.spirv:spv-op *present-spv* OpExtInst (sx-type k) :new (sx-glsl) inst (sx-as k a) (sx-as k b)) k)))

(defun sx-floor-int (wide x)
  "the floor of the float X as an i32 (WIDE 0) or an i64 (1)"
  (declare (type u8 wide) (type u32 x))
  (let ((f (sx-glsl1 (isa.spirv::glsl-inst Floor) x)))
    (if (= wide 1)
        (sx-note (isa.spirv:spv-op *present-spv* OpConvertFToS (sx-i64-type) :new f) 1)
        (sx-note (isa.spirv:spv-op *present-spv* OpConvertFToS *sx-i32* :new f) 0))))

(defun sx-zext (id)
  "the i32 ID zero-extended to an i64 (an i64 as it is)"
  (declare (type u32 id))
  (if (= (sx-kind id) 1)
      id
      (let ((t64 (sx-i64-type)))
        (sx-note (isa.spirv:spv-op *present-spv* OpBitcast t64 :new
                                   (isa.spirv:spv-op *present-spv* OpUConvert *sx-u64* :new
                                                     (isa.spirv:spv-op *present-spv* OpBitcast *sx-u32* :new id)))
                 1))))

;;; ---- bulk data: the upload chunk (binding 3) ----------------------------------------------------

(defun sx-up (k)
  "word K (an i32 id) of the upload chunk the dispatch's parameters lie in, as an i32"
  (declare (type u32 k))
  (when (= *sx-up* 0)
    (let* ((m *present-spv*)
           (rt (isa.spirv:spv-op m OpTypeRuntimeArray :new *sx-i32*))
           (st (isa.spirv:spv-op m OpTypeStruct :new rt))
           (pst (isa.spirv:spv-op m OpTypePointer :new 'Uniform st)))
      (setq *sx-up* (isa.spirv:spv-op-in m :types OpVariable pst :new 'Uniform))
      (isa.spirv:spv-op m OpDecorate rt 'ArrayStride 4)
      (isa.spirv:spv-op m OpMemberDecorate st 0 'Offset 0)
      (isa.spirv:spv-op m OpDecorate st 'BufferBlock)
      (isa.spirv:spv-op m OpDecorate *sx-up* 'NonWritable)
      (isa.spirv:spv-op m OpDecorate *sx-up* 'DescriptorSet 0)
      (isa.spirv:spv-op m OpDecorate *sx-up* 'Binding 3)))
  (isa.spirv:spv-op *present-spv* OpLoad *sx-i32* :new
                    (isa.spirv:spv-op *present-spv* OpAccessChain *sx-p-param* :new *sx-up* (sx-const 0) k)))

(defun sx-param (k)
  "word K (an i32 id) of the dispatch's parameters"
  (declare (type u32 k))
  (isa.spirv:spv-op *present-spv* OpLoad *sx-i32* :new
                    (isa.spirv:spv-op *present-spv* OpAccessChain *sx-p-param* :new *sx-params* (sx-const 0) k)))

(defun sx-mem-read (x y)
  "the texel at (X, Y) of the memory, both wrapped to its size, as an i32 (its bits)"
  (declare (type u32 x y))
  (let* ((xx (sx (logand x (sx-const (- *sx-mem-w* 1))))) (yy (sx (logand y (sx-const (- *sx-mem-h* 1)))))
         (c (isa.spirv:spv-op *present-spv* OpCompositeConstruct *sx-v2i* :new xx yy))
         (v (isa.spirv:spv-op *present-spv* OpImageRead *sx-v4u* :new *sx-mem-image* c)))
    (isa.spirv:spv-op *present-spv* OpBitcast *sx-i32* :new
                      (isa.spirv:spv-op *present-spv* OpCompositeExtract *sx-u32* :new v 0))))

(defun sx-mem-write (x y v)
  "the texel V at (X, Y) of the memory (in range)"
  (declare (type u32 x y v))
  (let* ((c (isa.spirv:spv-op *present-spv* OpCompositeConstruct *sx-v2i* :new x y))
         (u (isa.spirv:spv-op *present-spv* OpBitcast *sx-u32* :new v))
         (texel (isa.spirv:spv-op *present-spv* OpCompositeConstruct *sx-v4u* :new u u u u)))
    (setq *sx-wrote-mem* 1)
    (isa.spirv:spv-op *present-spv* OpImageWrite *sx-mem-image* c texel)
    nil))

(defun sx-texel-pointer (x y)
  "a pointer to the word at (X, Y) of a 32-bit memory (in range), for an atomic"
  (declare (type u32 x y))
  (let ((m *present-spv*))
    (when (= *sx-p-texel* 0)
      (setq *sx-p-texel* (isa.spirv:spv-op m OpTypePointer :new 'Image *sx-u32*)))
    (when (/= *sx-mem-bits* 32)
      (sx-incomplete 2))
    (isa.spirv:spv-op m OpImageTexelPointer *sx-p-texel* :new *sx-mem*
                      (isa.spirv:spv-op m OpCompositeConstruct *sx-v2i* :new x y) (sx-const 0))))

(defun sx-mem-and (x y v)
  "the word at (X, Y) of a 32-bit memory (in range) ANDed with V, atomically"
  (declare (type u32 x y v))
  (let ((p (sx-texel-pointer x y)))
    ;; scope Device (1), semantics Relaxed (0): the dispatch's barrier orders it with what follows
    (setq *sx-wrote-mem* 1)
    (isa.spirv:spv-op *present-spv* OpAtomicAnd *sx-u32* :new p (sx-const 1) (sx-const 0)
                      (isa.spirv:spv-op *present-spv* OpBitcast *sx-u32* :new v))
    nil))

(defun sx-mem-or (x y v)
  "the word at (X, Y) of a 32-bit memory (in range) ORed with V, atomically"
  (declare (type u32 x y v))
  (let ((p (sx-texel-pointer x y)))
    (setq *sx-wrote-mem* 1)
    (isa.spirv:spv-op *present-spv* OpAtomicOr *sx-u32* :new p (sx-const 1) (sx-const 0)
                      (isa.spirv:spv-op *present-spv* OpBitcast *sx-u32* :new v))
    nil))

(defun sx-out-write (x y r g b)
  "the output picture's pixel (X, Y): 8-bit channels R G B, opaque"
  (declare (type u32 x y r g b))
  (setq *sx-wrote-out* 1)
  (let* ((c (isa.spirv:spv-op *present-spv* OpCompositeConstruct *sx-v2i* :new x y))
         (k (isa.spirv:spv-op *present-spv* OpConstant *sx-f32* :new (f32-bits (/ 1.0 255.0))))
         (one (isa.spirv:spv-op *present-spv* OpConstant *sx-f32* :new (f32-bits 1.0)))
         (fr (isa.spirv:spv-op *present-spv* OpFMul *sx-f32* :new
                               (isa.spirv:spv-op *present-spv* OpConvertSToF *sx-f32* :new r) k))
         (fg (isa.spirv:spv-op *present-spv* OpFMul *sx-f32* :new
                               (isa.spirv:spv-op *present-spv* OpConvertSToF *sx-f32* :new g) k))
         (fb (isa.spirv:spv-op *present-spv* OpFMul *sx-f32* :new
                               (isa.spirv:spv-op *present-spv* OpConvertSToF *sx-f32* :new b) k))
         (texel (isa.spirv:spv-op *present-spv* OpCompositeConstruct *sx-v4f* :new fr fg fb one)))
    (isa.spirv:spv-op *present-spv* OpImageWrite (isa.spirv:spv-op *present-spv* OpLoad *sx-out-type* :new *sx-out*)
                      c texel)
    nil))

(defun sx-gid (k)
  "component K (0 x, 1 y) of the invocation's global id, as an i32"
  (declare (type u32 k))
  (isa.spirv:spv-op *present-spv* OpBitcast *sx-i32* :new
                    (isa.spirv:spv-op *present-spv* OpCompositeExtract *sx-u32* :new
                                      (isa.spirv:spv-op *present-spv* OpLoad *sx-v3u* :new *sx-gid*) k)))

(defun sx-begin ()
  "a compute shader's module: types, the three bindings (binding 3, the upload chunk, at its first use),
   the entry, its first block -> the function's id (for SX-END)"
  (let ((m *present-spv*))
    (present-spv-clear m)
    (sx-reset-tables)
    (setq *sx-wrote-mem* 0 *sx-wrote-out* 0)
    (isa.spirv:spv-op m OpCapability 'Shader)
    (isa.spirv:spv-op m OpCapability 'StorageImageExtendedFormats)
    (isa.spirv:spv-op m OpMemoryModel 'Logical 'GLSL450)
    (let ((main (isa.spirv::spv-id m)))
      (setq *sx-void* (isa.spirv:spv-op m OpTypeVoid :new)
            *sx-i32* (isa.spirv:spv-op m OpTypeInt :new 32 1)
            *sx-u32* (isa.spirv:spv-op m OpTypeInt :new 32 0)
            *sx-bool* (isa.spirv:spv-op m OpTypeBool :new)
            *sx-f32* (isa.spirv:spv-op m OpTypeFloat :new 32))
      (setq *sx-v2i* (isa.spirv:spv-op m OpTypeVector :new *sx-i32* 2)
            *sx-v3u* (isa.spirv:spv-op m OpTypeVector :new *sx-u32* 3)
            *sx-v4u* (isa.spirv:spv-op m OpTypeVector :new *sx-u32* 4)
            *sx-v4f* (isa.spirv:spv-op m OpTypeVector :new *sx-f32* 4))
      (let* ((fn (isa.spirv:spv-op m OpTypeFunction :new *sx-void*))
             (rt (isa.spirv:spv-op m OpTypeRuntimeArray :new *sx-i32*))
             (st (isa.spirv:spv-op m OpTypeStruct :new rt))
             (pst (isa.spirv:spv-op m OpTypePointer :new 'Uniform st))
             (pgid (isa.spirv:spv-op m OpTypePointer :new 'Input *sx-v3u*)))
        (setq *sx-p-param* (isa.spirv:spv-op m OpTypePointer :new 'Uniform *sx-i32*)
              *sx-mem-type* (if (= *sx-mem-bits* 32)
                                (isa.spirv:spv-op m OpTypeImage :new *sx-u32* (isa.spirv::spv-enum Dim "2D") 0 0 0 2 'R32ui)
                                (isa.spirv:spv-op m OpTypeImage :new *sx-u32* (isa.spirv::spv-enum Dim "2D") 0 0 0 2 'R16ui))
              *sx-out-type* (isa.spirv:spv-op m OpTypeImage :new *sx-f32* (isa.spirv::spv-enum Dim "2D") 0 0 0 2 'Rgba8))
        (let ((pmem (isa.spirv:spv-op m OpTypePointer :new 'UniformConstant *sx-mem-type*))
              (pout (isa.spirv:spv-op m OpTypePointer :new 'UniformConstant *sx-out-type*)))
          (setq *sx-params* (isa.spirv:spv-op-in m :types OpVariable pst :new 'Uniform)
                *sx-mem* (isa.spirv:spv-op-in m :types OpVariable pmem :new 'UniformConstant)
                *sx-out* (isa.spirv:spv-op-in m :types OpVariable pout :new 'UniformConstant)
                *sx-gid* (isa.spirv:spv-op-in m :types OpVariable pgid :new 'Input)))
        (isa.spirv:spv-op m OpDecorate rt 'ArrayStride 4)
        (isa.spirv:spv-op m OpMemberDecorate st 0 'Offset 0)
        (isa.spirv:spv-op m OpDecorate st 'BufferBlock)
        (isa.spirv:spv-op m OpDecorate *sx-mem* 'DescriptorSet 0)
        (isa.spirv:spv-op m OpDecorate *sx-mem* 'Binding 0)
        (isa.spirv:spv-op m OpDecorate *sx-params* 'DescriptorSet 0)
        (isa.spirv:spv-op m OpDecorate *sx-params* 'Binding 1)
        (isa.spirv:spv-op m OpDecorate *sx-out* 'DescriptorSet 0)
        (isa.spirv:spv-op m OpDecorate *sx-out* 'Binding 2)
        (isa.spirv:spv-op m OpDecorate *sx-gid* 'BuiltIn 'GlobalInvocationId)
        (isa.spirv:spv-op m OpEntryPoint 'GLCompute main "main" *sx-gid*)
        (isa.spirv:spv-op m OpExecutionMode main 'LocalSize 8 8 1)
        (isa.spirv:spv-op m OpFunction *sx-void* main 'None fn)
        (isa.spirv:spv-op m OpLabel :new)
        (setq *sx-mem-image* (isa.spirv:spv-op m OpLoad *sx-mem-type* :new *sx-mem*)))
      main)))

(defun sx-when-begin (cond)
  "the instructions that follow run only where COND (a bool id) holds, until SX-WHEN-END -> its merge label"
  (declare (type u32 cond))
  (let* ((m *present-spv*) (then (isa.spirv::spv-id m)) (merge (isa.spirv::spv-id m)))
    (isa.spirv:spv-op m OpSelectionMerge merge 'None)
    (isa.spirv:spv-op m OpBranchConditional cond then merge)
    (isa.spirv:spv-op m OpLabel then)
    merge))

(defun sx-when-end (merge)
  (declare (type u32 merge))
  (isa.spirv:spv-op *present-spv* OpBranch merge)
  (isa.spirv:spv-op *present-spv* OpLabel merge)
  nil)

(defun sx-end ()
  "the end of the shader's function"
  (isa.spirv:spv-op *present-spv* OpReturn)
  (isa.spirv:spv-op *present-spv* OpFunctionEnd)
  nil)

;;; ---- mutable Private variables and structured control flow in SX -------------------------------

(declaim (type (simple-array (unsigned-byte 32) (64)) *sx-if-else* *sx-if-merge* *sx-if-term*
                *sx-loop-hdr* *sx-loop-cond* *sx-loop-body* *sx-loop-cont* *sx-loop-merge*))
(defvar *sx-if-else* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *sx-if-merge* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *sx-if-term* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *sx-loop-hdr* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *sx-loop-cond* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *sx-loop-body* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *sx-loop-cont* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *sx-loop-merge* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))

(defun sx-reset-tables ()
  "clear module-scoped constant, width, type, and control-flow tables"
  (dotimes (i +sx-kinds+) (setf (aref *sx-kinds* i) 0))
  (dotimes (i +sx-consts+) (setf (aref *sx-cid* i) 0))
  (setq *sx-i64* 0 *sx-u64* 0 *sx-up* 0 *sx-p-texel* 0 *sx-f32* 0 *sx-f64* 0 *sx-glsl* 0
        *sx-main-fn-ty* 0 *sx-p-priv-i32* 0 *sx-p-priv-u32* 0 *sx-terminated* 0 *sx-if-top* 0 *sx-loop-top* 0)
  nil)

(defun sx-cast (kind id)
  "convert ID to KIND (0 i32 or 5 u32) via OpBitcast when needed"
  (declare (type u8 kind) (type u32 id))
  (let ((k (sx-kind id)))
    (cond ((= k kind) id)
          ((or (= kind 2) (= k 2)) id)
          (t (sx-note (isa.spirv:spv-op *present-spv* OpBitcast (sx-type kind) :new id) kind)))))

(defun sx-priv-ptr (kind)
  (declare (type u8 kind))
  (cond ((= kind 5)
         (when (= *sx-p-priv-u32* 0)
           (setq *sx-p-priv-u32* (isa.spirv:spv-op *present-spv* OpTypePointer :new 'Private *sx-u32*)))
         *sx-p-priv-u32*)
        (t
         (when (= *sx-p-priv-i32* 0)
           (setq *sx-p-priv-i32* (isa.spirv:spv-op *present-spv* OpTypePointer :new 'Private *sx-i32*)))
         *sx-p-priv-i32*)))

(defun sx-private (kind)
  "a variable of width KIND (0 i32, 5 u32) at the module's scope, Private (one an invocation), so a value
   stored in a branch is read after its merge -> its id"
  (declare (type u8 kind))
  (isa.spirv:spv-op-in *present-spv* :types OpVariable (sx-priv-ptr kind) :new 'Private))

(defun sx-load (kind ptr)
  (declare (type u8 kind) (type u32 ptr))
  (sx-note (isa.spirv:spv-op *present-spv* OpLoad (sx-type kind) :new ptr) kind))

(defun sx-store (ptr kind val)
  (declare (type u32 ptr val) (type u8 kind))
  (isa.spirv:spv-op *present-spv* OpStore ptr (sx-cast kind val))
  0)

(defun sx-ctl-if (cond)
  (declare (type u32 cond))
  (let* ((m *present-spv*)
         (i *sx-if-top*)
         (then (isa.spirv::spv-id m))
         (else (isa.spirv::spv-id m))
         (merge (isa.spirv::spv-id m)))
    (declare (type u32 i then else merge))
    (setf (aref *sx-if-else* i) else (aref *sx-if-merge* i) merge (aref *sx-if-term* i) 0
          *sx-if-top* (+ i 1))
    (isa.spirv:spv-op m OpSelectionMerge merge 'None)
    (isa.spirv:spv-op m OpBranchConditional cond then else)
    (isa.spirv:spv-op m OpLabel then)
    (setq *sx-terminated* 0)))

(defun sx-ctl-else ()
  (let* ((m *present-spv*)
         (i (- *sx-if-top* 1))
         (else (aref *sx-if-else* i))
         (merge (aref *sx-if-merge* i)))
    (declare (type u32 i else merge))
    (setf (aref *sx-if-term* i) *sx-terminated*)
    (when (= *sx-terminated* 0) (isa.spirv:spv-op m OpBranch merge))
    (isa.spirv:spv-op m OpLabel else)
    (setq *sx-terminated* 0)))

(defun sx-ctl-end ()
  (let* ((m *present-spv*)
         (i (- *sx-if-top* 1))
         (merge (aref *sx-if-merge* i))
         (then-term (aref *sx-if-term* i))
         (else-term *sx-terminated*))
    (declare (type u32 i merge then-term else-term))
    (setq *sx-if-top* i)
    (when (= else-term 0) (isa.spirv:spv-op m OpBranch merge))
    (isa.spirv:spv-op m OpLabel merge)
    (cond ((and (= then-term 1) (= else-term 1))
           (isa.spirv:spv-op m OpUnreachable)
           (setq *sx-terminated* 1))
          (t (setq *sx-terminated* 0)))))

(defun sx-loop-enter ()
  (let* ((m *present-spv*)
         (i *sx-loop-top*)
         (hdr (isa.spirv::spv-id m))
         (cond (isa.spirv::spv-id m))
         (body (isa.spirv::spv-id m))
         (cont (isa.spirv::spv-id m))
         (merge (isa.spirv::spv-id m)))
    (declare (type u32 i hdr cond body cont merge))
    (setf (aref *sx-loop-hdr* i) hdr (aref *sx-loop-cond* i) cond (aref *sx-loop-body* i) body
          (aref *sx-loop-cont* i) cont (aref *sx-loop-merge* i) merge *sx-loop-top* (+ i 1))
    (when (= *sx-terminated* 0) (isa.spirv:spv-op m OpBranch hdr))
    (isa.spirv:spv-op m OpLabel hdr)
    (isa.spirv:spv-op m OpLoopMerge merge cont 'None)
    (isa.spirv:spv-op m OpBranch cond)
    (isa.spirv:spv-op m OpLabel cond)
    (setq *sx-terminated* 0)))

(defun sx-loop-cond (test)
  (declare (type u32 test))
  (let* ((m *present-spv*)
         (i (- *sx-loop-top* 1))
         (body (aref *sx-loop-body* i))
         (merge (aref *sx-loop-merge* i)))
    (declare (type u32 i body merge))
    (when (= *sx-terminated* 0) (isa.spirv:spv-op m OpBranchConditional test body merge))
    (isa.spirv:spv-op m OpLabel body)
    (setq *sx-terminated* 0)))

(defun sx-loop-cont ()
  (let* ((m *present-spv*)
         (i (- *sx-loop-top* 1))
         (cont (aref *sx-loop-cont* i)))
    (declare (type u32 i cont))
    (when (= *sx-terminated* 0) (isa.spirv:spv-op m OpBranch cont))
    (isa.spirv:spv-op m OpLabel cont)
    (setq *sx-terminated* 0)))

(defun sx-loop-exit ()
  (let* ((m *present-spv*)
         (i (- *sx-loop-top* 1))
         (hdr (aref *sx-loop-hdr* i))
         (merge (aref *sx-loop-merge* i)))
    (declare (type u32 i hdr merge))
    (setq *sx-loop-top* i)
    (when (= *sx-terminated* 0) (isa.spirv:spv-op m OpBranch hdr))
    (isa.spirv:spv-op m OpLabel merge)
    (setq *sx-terminated* 0)))
