;;;; dex.lisp - Android DEX 035..040 binary loader, Dalvik bytecode executor, and
;;;; declarative defjava-* class/method registry for src/os/android/java/*.lisp.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Two sources feed the same data-oriented class/method tables:
;;;;   1. Binary classes.dex files (from an APK or staging memory) parsed via DEX-LOAD-BYTES:
;;;;      header, string_ids, type_ids, proto_ids, method_ids, class_defs, class_data_item,
;;;;      and code_item; executed by DEX-EXEC-METHOD (Dalvik 039 arithmetic/const/move/branch/ret).
;;;;   2. Declarative (defjava-class / defjava-field / defjava / defjava-todo) forms generated
;;;;      by tools/dexpar/jsrc.java under src/os/android/java/*.lisp.

(in-package :os.android)

(defconstant +dex-max-classes+  2048)
(defconstant +dex-max-methods+  20480)
(defconstant +dex-max-steps+    65536)

;; Compile-time canonical FNV-1a hash helpers (strip optional leading 'L' and trailing ';'
;; on class descriptors so "Lcom/example/Foo;" and JNI "com/example/Foo" hash identically).
(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun dex-fnv32-string (s &optional (start 0) (end (length s)))
    (let ((h #x811C9DC5))
      (loop for i from start below end do
        (setq h (logand (* (logxor h (char-code (char s i))) #x01000193) #xFFFFFFFF)))
      h))
  (defun dex-class-fnv32-string (s)
    (let* ((n (length s))
           (start (if (and (>= n 2) (char= (char s 0) #\L) (char= (char s (- n 1)) #\;)) 1 0))
           (end (if (= start 1) (- n 1) n)))
      (dex-fnv32-string s start end)))
  (defun dex-access-mask (kw-list)
    (let ((m 0))
      (dolist (k kw-list m)
        (cond ((eq k :public) (setq m (logior m #x0001)))
              ((eq k :private) (setq m (logior m #x0002)))
              ((eq k :protected) (setq m (logior m #x0004)))
              ((eq k :static) (setq m (logior m #x0008)))
              ((eq k :final) (setq m (logior m #x0010)))
              ((eq k :abstract) (setq m (logior m #x0400)))
              ((eq k :constructor) (setq m (logior m #x10000))))))))

(declaim (type u32 *dex-class-count* *dex-field-count* *dex-method-count* *dex-todo-count*
                   *dex-uleb-next* *dex-str-ea* *dex-str-len* *dex-loaded*)
         (type (simple-array (unsigned-byte 32) (2048))
               *dex-cls-hash* *dex-cls-super* *dex-cls-flags*)
         (type (simple-array (unsigned-byte 32) (20480))
               *dex-mth-cls* *dex-mth-name-hash* *dex-mth-sig-hash*
               *dex-mth-flags* *dex-mth-code-ea* *dex-mth-code-units*)
         (type (simple-array (unsigned-byte 16) (20480))
               *dex-mth-regs* *dex-mth-ins*)
         (type (simple-array (unsigned-byte 32) (64)) *dex-vreg*))

(defparameter *dex-loaded* 0)
(defparameter *dex-class-count* 0)
(defparameter *dex-field-count* 0)
(defparameter *dex-method-count* 0)
(defparameter *dex-todo-count* 0)
(defparameter *dex-uleb-next* 0)
(defparameter *dex-str-ea* 0)
(defparameter *dex-str-len* 0)

(defparameter *dex-cls-hash* (make-array 2048 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *dex-cls-super* (make-array 2048 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *dex-cls-flags* (make-array 2048 :element-type '(unsigned-byte 32) :initial-element 0))

(defparameter *dex-mth-cls* (make-array 20480 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *dex-mth-name-hash* (make-array 20480 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *dex-mth-sig-hash* (make-array 20480 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *dex-mth-flags* (make-array 20480 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *dex-mth-code-ea* (make-array 20480 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *dex-mth-code-units* (make-array 20480 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *dex-mth-regs* (make-array 20480 :element-type '(unsigned-byte 16) :initial-element 0))
(defparameter *dex-mth-ins* (make-array 20480 :element-type '(unsigned-byte 16) :initial-element 0))
(defparameter *dex-vreg* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))

(defun dex-reset ()
  "Clear the DEX/Java class, field, and method registries."
  (setq *dex-loaded* 0
        *dex-class-count* 0
        *dex-field-count* 0
        *dex-method-count* 0
        *dex-todo-count* 0)
  nil)

(defun dex-register-class-hash (cls-hash super-hash flags)
  "Register a class by canonical FNV-1a hash -> 0-based class index, or existing index."
  (declare (type u32 cls-hash super-hash flags))
  (dotimes (i *dex-class-count*)
    (when (= (aref *dex-cls-hash* i) cls-hash)
      (when (and (= (aref *dex-cls-super* i) 0) (/= super-hash 0))
        (setf (aref *dex-cls-super* i) super-hash))
      (when (/= flags 0)
        (setf (aref *dex-cls-flags* i) flags))
      (return-from dex-register-class-hash i)))
  (when (>= *dex-class-count* +dex-max-classes+)
    (return-from dex-register-class-hash 0))
  (let ((idx *dex-class-count*))
    (declare (type u32 idx))
    (setf (aref *dex-cls-hash* idx) cls-hash
          (aref *dex-cls-super* idx) super-hash
          (aref *dex-cls-flags* idx) flags)
    (setq *dex-class-count* (+ idx 1))
    idx))

(defun dex-register-method-hash (cls-idx name-hash sig-hash flags regs ins code-ea code-units)
  "Register a method under CLS-IDX -> 1-based jmethodID, or 0 if table is full."
  (declare (type u32 cls-idx name-hash sig-hash flags code-ea code-units)
           (type u16 regs ins))
  (when (>= *dex-method-count* +dex-max-methods+)
    (return-from dex-register-method-hash 0))
  (let ((idx *dex-method-count*))
    (declare (type u32 idx))
    (setf (aref *dex-mth-cls* idx) cls-idx
          (aref *dex-mth-name-hash* idx) name-hash
          (aref *dex-mth-sig-hash* idx) sig-hash
          (aref *dex-mth-flags* idx) flags
          (aref *dex-mth-regs* idx) regs
          (aref *dex-mth-ins* idx) ins
          (aref *dex-mth-code-ea* idx) code-ea
          (aref *dex-mth-code-units* idx) code-units)
    (setq *dex-method-count* (+ idx 1))
    (+ idx 1)))

(defun dex-find-class-hash (cls-hash)
  "Look up a class by canonical FNV-1a hash -> 0-based index, or -1."
  (declare (type u32 cls-hash))
  (dotimes (i *dex-class-count* -1)
    (when (= (aref *dex-cls-hash* i) cls-hash)
      (return-from dex-find-class-hash i))))

(defun dex-class-hash-wmem (va)
  "Canonical FNV-1a hash of a NUL-terminated class name at guest wide VA (strips optional L...;)."
  (declare (type u64 va))
  (when (= va 0) (return-from dex-class-hash-wmem 0))
  (let ((len 0))
    (declare (type u32 len))
    (loop
      (when (>= len 255) (return))
      (when (= (wmem-read 8 (+ va len)) 0) (return))
      (setq len (+ len 1)))
    (let* ((strip (and (>= len 2)
                       (= (wmem-read 8 va) 76) ; 'L'
                       (= (wmem-read 8 (+ va (- len 1))) 59))) ; ';'
           (start (if strip 1 0))
           (end (if strip (- len 1) len))
           (h #x811C9DC5))
      (declare (type u32 start end h))
      (let ((i start))
        (declare (type u32 i))
        (loop while (< i end) do
          (setq h (wrap 32 (* (logxor h (wmem-read 8 (+ va i))) #x01000193))
                i (+ i 1))))
      h)))

(defun dex-class-hash-stage (ea len)
  "Canonical FNV-1a hash of a class descriptor at 32-bit staging EA (LEN bytes, strips L...;)."
  (declare (type u32 ea len))
  (let* ((strip (and (>= len 2)
                     (= (mem-read 8 ea) 76) ; 'L'
                     (= (mem-read 8 (wrap 32 (+ ea (- len 1)))) 59))) ; ';'
         (start (if strip 1 0))
         (end (if strip (- len 1) len))
         (h #x811C9DC5))
    (declare (type u32 start end h))
    (let ((i start))
      (declare (type u32 i))
      (loop while (< i end) do
        (setq h (wrap 32 (* (logxor h (mem-read 8 (wrap 32 (+ ea i)))) #x01000193))
              i (+ i 1))))
    h))

(defun dex-find-class-wmem (va)
  "Look up guest NUL-terminated class name at wide VA -> 0-based class index, or -1."
  (declare (type u64 va))
  (if (= va 0) -1 (dex-find-class-hash (dex-class-hash-wmem va))))

(defun dex-find-method-hash (cls-idx name-hash sig-hash static-only)
  "Find method in class CLS-IDX (walking superclass links) -> 1-based jmethodID, or 0."
  (declare (type u32 cls-idx name-hash sig-hash) (type u8 static-only))
  (let ((cur cls-idx)
        (depth 0))
    (declare (type u32 cur depth))
    (loop
      (when (or (>= depth 16) (>= cur *dex-class-count*)) (return 0))
      (dotimes (i *dex-method-count*)
        (when (and (= (aref *dex-mth-cls* i) cur)
                   (= (aref *dex-mth-name-hash* i) name-hash)
                   (= (aref *dex-mth-sig-hash* i) sig-hash)
                   (or (= static-only 0) (/= (logand (aref *dex-mth-flags* i) #x0008) 0)))
          (return-from dex-find-method-hash (+ i 1))))
      (let ((sup (aref *dex-cls-super* cur)))
        (declare (type u32 sup))
        (when (= sup 0) (return 0))
        (let ((next (dex-find-class-hash sup)))
          (declare (type s32 next))
          (when (< next 0) (return 0))
          (setq cur (wrap 32 next) depth (+ depth 1)))))))

(defun dex-find-method-wmem (cls-idx name-va sig-va static-only)
  "Find method in CLS-IDX by NUL-terminated NAME-VA and SIG-VA in wide guest memory -> jmethodID or 0."
  (declare (type u32 cls-idx) (type u64 name-va sig-va) (type u8 static-only))
  (when (or (= name-va 0) (= sig-va 0)) (return-from dex-find-method-wmem 0))
  (dex-find-method-hash cls-idx (wmem-fnv32-cstr name-va) (wmem-fnv32-cstr sig-va) static-only))

;;; ---- Declarative defjava-* macros for src/os/android/java/*.lisp --------------------------

(defmacro defjava-class (desc &key super access &allow-other-keys)
  "Register a Java class descriptor from src/os/android/java/*.lisp."
  `(progn
     (dex-register-class-hash ,(dex-class-fnv32-string desc)
                              ,(if super (dex-class-fnv32-string super) 0)
                              ,(dex-access-mask access))
     nil))

(defmacro defjava-field (class-desc name field-desc &rest rest)
  "Register a Java field declaration from src/os/android/java/*.lisp."
  (declare (ignore class-desc name field-desc rest))
  `(progn
     (setq *dex-field-count* (+ *dex-field-count* 1))
     nil))

(defmacro defjava (class-desc name sig &rest rest)
  "Register a Java method declaration from src/os/android/java/*.lisp."
  (let ((access nil)
        (tail rest))
    (loop while (and (consp tail) (keywordp (car tail))) do
      (when (eq (car tail) :access) (setq access (cadr tail)))
      (setq tail (cddr tail)))
    `(let ((cidx (dex-register-class-hash ,(dex-class-fnv32-string class-desc) 0 0)))
       (declare (type u32 cidx))
       (dex-register-method-hash cidx ,(dex-fnv32-string name) ,(dex-fnv32-string sig)
                                 ,(dex-access-mask access) 0 0 0 0)
       nil)))

(defmacro defjava-todo (class-desc name sig &rest rest)
  "Register an unimplemented/native Java method stub from src/os/android/java/*.lisp."
  (let ((access nil)
        (tail rest))
    (loop while (and (consp tail) (keywordp (car tail))) do
      (when (eq (car tail) :access) (setq access (cadr tail)))
      (setq tail (cddr tail)))
    `(let ((cidx (dex-register-class-hash ,(dex-class-fnv32-string class-desc) 0 0)))
       (declare (type u32 cidx))
       (setq *dex-todo-count* (+ *dex-todo-count* 1))
       (dex-register-method-hash cidx ,(dex-fnv32-string name) ,(dex-fnv32-string sig)
                                 ,(dex-access-mask access) 0 0 0 0)
       nil)))

;;; ---- Binary DEX 035..040 parser (staged in 32-bit core memory) ----------------------------

(defun dex-r8 (ea) (declare (type u32 ea)) (mem-read 8 ea))
(defun dex-r16 (ea) (declare (type u32 ea)) (mem-read 16 ea :le))
(defun dex-r32 (ea) (declare (type u32 ea)) (mem-read 32 ea :le))

(defun dex-read-uleb128 (ea end)
  "Decode an unsigned LEB128 integer at EA (< END), updating *dex-uleb-next*."
  (declare (type u32 ea end))
  (let ((res 0) (shift 0) (p ea))
    (declare (type u32 res shift p))
    (dotimes (i 5)
      (when (>= p end) (return))
      (let ((b (dex-r8 p)))
        (declare (type u8 b))
        (setq res (logior res (ash (logand b #x7F) shift))
              p (+ p 1)
              shift (+ shift 7))
        (when (= (logand b #x80) 0) (return))))
    (setq *dex-uleb-next* p)
    res))

(defun dex-load-string (base size str-off str-count idx)
  "Resolve DEX string_ids[IDX] -> sets *dex-str-ea* and *dex-str-len*, returns 1 on success."
  (declare (type u32 base size str-off str-count idx))
  (when (>= idx str-count) (return-from dex-load-string 0))
  (let ((data-off (dex-r32 (wrap 32 (+ base str-off (* idx 4))))))
    (declare (type u32 data-off))
    (when (>= data-off size) (return-from dex-load-string 0))
    (dex-read-uleb128 (wrap 32 (+ base data-off)) (wrap 32 (+ base size)))
    (let ((p *dex-uleb-next*)
          (end (wrap 32 (+ base size)))
          (len 0))
      (declare (type u32 p end len))
      (loop
        (when (or (>= (+ p len) end) (>= len 511) (= (dex-r8 (wrap 32 (+ p len))) 0))
          (return))
        (setq len (+ len 1)))
      (setq *dex-str-ea* p *dex-str-len* len)
      1)))

(defun dex-type-string (base size str-off str-count type-off type-count type-idx)
  "Resolve DEX type_ids[TYPE-IDX] -> sets *dex-str-ea* and *dex-str-len*, returns 1 on success."
  (declare (type u32 base size str-off str-count type-off type-count type-idx))
  (when (>= type-idx type-count) (return-from dex-type-string 0))
  (let ((sidx (dex-r32 (wrap 32 (+ base type-off (* type-idx 4))))))
    (declare (type u32 sidx))
    (dex-load-string base size str-off str-count sidx)))

(defun dex-proto-sig-hash (base size str-off str-count type-off type-count proto-off proto-count proto-idx)
  "Build JNI method signature '(param-types...)ret-type' for proto_ids[PROTO-IDX] -> FNV-1a hash."
  (declare (type u32 base size str-off str-count type-off type-count proto-off proto-count proto-idx))
  (when (>= proto-idx proto-count) (return-from dex-proto-sig-hash 0))
  (let* ((pe (wrap 32 (+ base proto-off (* proto-idx 12))))
         (ret-type (dex-r32 (wrap 32 (+ pe 4))))
         (params-off (dex-r32 (wrap 32 (+ pe 8))))
         (h #x811C9DC5))
    (declare (type u32 pe ret-type params-off h))
    ;; '('
    (setq h (wrap 32 (* (logxor h 40) #x01000193)))
    (when (and (/= params-off 0) (<= (+ params-off 4) size))
      (let ((pcount (min (dex-r32 (wrap 32 (+ base params-off))) 32)))
        (declare (type u32 pcount))
        (dotimes (k pcount)
          (when (<= (+ params-off 4 (* (+ k 1) 2)) size)
            (let ((tidx (dex-r16 (wrap 32 (+ base params-off 4 (* k 2))))))
              (declare (type u32 tidx))
              (when (= (dex-type-string base size str-off str-count type-off type-count tidx) 1)
                (dotimes (j *dex-str-len*)
                  (setq h (wrap 32 (* (logxor h (dex-r8 (wrap 32 (+ *dex-str-ea* j)))) #x01000193))))))))))
    ;; ')'
    (setq h (wrap 32 (* (logxor h 41) #x01000193)))
    (when (= (dex-type-string base size str-off str-count type-off type-count ret-type) 1)
      (dotimes (j *dex-str-len*)
        (setq h (wrap 32 (* (logxor h (dex-r8 (wrap 32 (+ *dex-str-ea* j)))) #x01000193)))))
    h))

(defun dex-register-encoded-methods (base size str-off str-count type-off type-count
                                     proto-off proto-count mth-off mth-count cls-idx count)
  "Parse COUNT encoded_method items starting at *dex-uleb-next* and register them under CLS-IDX."
  (declare (type u32 base size str-off str-count type-off type-count
                     proto-off proto-count mth-off mth-count cls-idx count))
  (let ((midx 0)
        (end (wrap 32 (+ base size))))
    (declare (type u32 midx end))
    (dotimes (i count)
      (let* ((diff (dex-read-uleb128 *dex-uleb-next* end))
             (flags (dex-read-uleb128 *dex-uleb-next* end))
             (code-off (dex-read-uleb128 *dex-uleb-next* end)))
        (declare (type u32 diff flags code-off))
        (setq midx (+ midx diff))
        (when (< midx mth-count)
          (let* ((me (wrap 32 (+ base mth-off (* midx 8))))
                 (pidx (dex-r16 (wrap 32 (+ me 2))))
                 (nidx (dex-r32 (wrap 32 (+ me 4))))
                 (nh 0)
                 (sh (dex-proto-sig-hash base size str-off str-count type-off type-count
                                         proto-off proto-count pidx))
                 (regs 0) (ins 0) (cea 0) (cunits 0))
            (declare (type u32 me pidx nidx nh sh cea cunits) (type u16 regs ins))
            (when (= (dex-load-string base size str-off str-count nidx) 1)
              (setq nh (apk-fnv32-stage *dex-str-ea* *dex-str-len*)))
            (when (and (/= code-off 0) (<= (+ code-off 16) size))
              (let ((ci (wrap 32 (+ base code-off))))
                (declare (type u32 ci))
                (setq regs (dex-r16 ci)
                      ins (dex-r16 (wrap 32 (+ ci 2)))
                      cunits (dex-r32 (wrap 32 (+ ci 12)))
                      cea (wrap 32 (+ ci 16)))
                (when (> (+ code-off 16 (* cunits 2)) size)
                  (setq cea 0 cunits 0))))
            (dex-register-method-hash cls-idx nh sh flags regs ins cea cunits))))))
  nil)

(defun dex-load-bytes (base size)
  "Parse a DEX 035..040 binary at 32-bit staging BASE (SIZE bytes) and register its classes & methods.
   Returns fmt-ok (0) on success, or fmt-e-format on invalid header."
  (declare (type u32 base size))
  (when (< size 112) (return-from dex-load-bytes fmt-e-format))
  ;; Magic: "dex\n0" + version digits + NUL, header_size=112, endian=#x12345678
  (when (or (/= (dex-r32 base) #x0A786564) ; "dex\n" LE
            (/= (dex-r8 (wrap 32 (+ base 4))) 48) ; '0'
            (/= (dex-r8 (wrap 32 (+ base 7))) 0)
            (/= (dex-r32 (wrap 32 (+ base 36))) 112)
            (/= (dex-r32 (wrap 32 (+ base 40))) #x12345678))
    (return-from dex-load-bytes fmt-e-format))
  (let ((file-sz (dex-r32 (wrap 32 (+ base 32))))
        (str-count (dex-r32 (wrap 32 (+ base 56))))
        (str-off (dex-r32 (wrap 32 (+ base 60))))
        (type-count (dex-r32 (wrap 32 (+ base 64))))
        (type-off (dex-r32 (wrap 32 (+ base 68))))
        (proto-count (dex-r32 (wrap 32 (+ base 72))))
        (proto-off (dex-r32 (wrap 32 (+ base 76))))
        (mth-count (dex-r32 (wrap 32 (+ base 88))))
        (mth-off (dex-r32 (wrap 32 (+ base 92))))
        (cls-count (dex-r32 (wrap 32 (+ base 96))))
        (cls-off (dex-r32 (wrap 32 (+ base 100)))))
    (declare (type u32 file-sz str-count str-off type-count type-off
                       proto-count proto-off mth-count mth-off cls-count cls-off))
    (when (or (> file-sz size)
              (> (+ str-off (* str-count 4)) size)
              (> (+ type-off (* type-count 4)) size)
              (> (+ proto-off (* proto-count 12)) size)
              (> (+ mth-off (* mth-count 8)) size)
              (> (+ cls-off (* cls-count 32)) size))
      (return-from dex-load-bytes fmt-e-format))
    (let ((end (wrap 32 (+ base size))))
      (declare (type u32 end))
      (dotimes (i (min cls-count 512))
        (let* ((cd (wrap 32 (+ base cls-off (* i 32))))
               (c-type (dex-r32 cd))
               (c-flags (dex-r32 (wrap 32 (+ cd 4))))
               (sup-type (dex-r32 (wrap 32 (+ cd 8))))
               (data-off (dex-r32 (wrap 32 (+ cd 24))))
               (ch 0) (sh 0))
          (declare (type u32 cd c-type c-flags sup-type data-off ch sh))
          (when (= (dex-type-string base size str-off str-count type-off type-count c-type) 1)
            (setq ch (dex-class-hash-stage *dex-str-ea* *dex-str-len*)))
          (when (and (/= sup-type #xFFFFFFFF)
                     (= (dex-type-string base size str-off str-count type-off type-count sup-type) 1))
            (setq sh (dex-class-hash-stage *dex-str-ea* *dex-str-len*)))
          (when (/= ch 0)
            (let ((cidx (dex-register-class-hash ch sh c-flags)))
              (declare (type u32 cidx))
              (when (and (/= data-off 0) (< data-off size))
                (setq *dex-uleb-next* (wrap 32 (+ base data-off)))
                (let* ((sf (dex-read-uleb128 *dex-uleb-next* end))
                       (ifld (dex-read-uleb128 *dex-uleb-next* end))
                       (dm (dex-read-uleb128 *dex-uleb-next* end))
                       (vm (dex-read-uleb128 *dex-uleb-next* end)))
                  (declare (type u32 sf ifld dm vm))
                  ;; Skip static_fields and instance_fields (2 ULEB128s each)
                  (dotimes (k (+ sf ifld))
                    (dex-read-uleb128 *dex-uleb-next* end)
                    (dex-read-uleb128 *dex-uleb-next* end)
                    (setq *dex-field-count* (+ *dex-field-count* 1)))
                  (dex-register-encoded-methods base size str-off str-count type-off type-count
                                                proto-off proto-count mth-off mth-count cidx dm)
                  (dex-register-encoded-methods base size str-off str-count type-off type-count
                                                proto-off proto-count mth-off mth-count cidx vm))))))))
    (setq *dex-loaded* 1)
    fmt-ok))

;;; ---- Compact Dalvik 039 bytecode executor (arithmetic/const/move/branch/return) -----------

(defun dex-sext4 (v)
  (declare (type u32 v))
  (let ((n (logand v #xF)))
    (declare (type u32 n))
    (if (>= n 8) (wrap 32 (- n 16)) n)))

(defun dex-sext8 (v)
  (declare (type u32 v))
  (let ((n (logand v #xFF)))
    (declare (type u32 n))
    (if (>= n 128) (wrap 32 (- n 256)) n)))

(defun dex-sext16 (v)
  (declare (type u32 v))
  (let ((n (logand v #xFFFF)))
    (declare (type u32 n))
    (if (>= n 32768) (wrap 32 (- n 65536)) n)))

(defun dex-s32-lt (a b)
  (declare (type u32 a b))
  (< (logxor a #x80000000) (logxor b #x80000000)))

(defun dex-sdiv32 (a b)
  (declare (type u32 a b))
  (when (= b 0) (return-from dex-sdiv32 0))
  (let* ((sa (if (>= a #x80000000) (- a #x100000000) a))
         (sb (if (>= b #x80000000) (- b #x100000000) b)))
    (declare (type s64 sa sb))
    (wrap 32 (truncate sa sb))))

(defun dex-srem32 (a b)
  (declare (type u32 a b))
  (when (= b 0) (return-from dex-srem32 0))
  (let* ((sa (if (>= a #x80000000) (- a #x100000000) a))
         (sb (if (>= b #x80000000) (- b #x100000000) b)))
    (declare (type s64 sa sb))
    (wrap 32 (rem sa sb))))

(defun dex-ashr32 (a sh)
  (declare (type u32 a sh))
  (let ((s (logand sh 31))
        (sa (if (>= a #x80000000) (- a #x100000000) a)))
    (declare (type u32 s) (type s64 sa))
    (wrap 32 (ash sa (- s)))))

(defun dex-exec-method (mid a0 a1 a2)
  "Execute Dalvik bytecode method MID (1-based jmethodID) with up to 3 i32 args -> u64 result."
  (declare (type u32 mid) (type u64 a0 a1 a2))
  (when (or (= mid 0) (> mid *dex-method-count*)) (return-from dex-exec-method 0))
  (let* ((idx (- mid 1))
         (cea (aref *dex-mth-code-ea* idx))
         (cunits (aref *dex-mth-code-units* idx))
         (regs (min (aref *dex-mth-regs* idx) 64))
         (ins (min (aref *dex-mth-ins* idx) regs)))
    (declare (type u32 idx cea cunits regs ins))
    (when (or (= cea 0) (= cunits 0)) (return-from dex-exec-method 0))
    (dotimes (i regs) (setf (aref *dex-vreg* i) 0))
    ;; Dalvik calling convention: incoming arguments live in the last INS registers
    (let ((base (- regs ins)))
      (declare (type u32 base))
      (when (>= ins 1) (setf (aref *dex-vreg* base) (wrap 32 a0)))
      (when (>= ins 2) (setf (aref *dex-vreg* (+ base 1)) (wrap 32 a1)))
      (when (>= ins 3) (setf (aref *dex-vreg* (+ base 2)) (wrap 32 a2))))
    (let ((pc 0) (steps 0))
      (declare (type u32 pc steps))
      (loop
        (when (or (>= pc cunits) (>= steps +dex-max-steps+)) (return 0))
        (setq steps (+ steps 1))
        (let* ((u0 (dex-r16 (wrap 32 (+ cea (* pc 2)))))
               (op (logand u0 #xFF))
               (aa (ash u0 -8))
               (va (logand aa #xF))
               (vb (ash aa -4)))
          (declare (type u32 u0 op aa va vb))
          (case op
            (#x00 (setq pc (+ pc 1))) ; nop
            (#x01 (setf (aref *dex-vreg* va) (aref *dex-vreg* vb)) (setq pc (+ pc 1))) ; move vA, vB
            (#x0E (return 0)) ; return-void
            (#x0F ; return vAA (sign-extended i32 -> u64)
             (let ((r (aref *dex-vreg* aa)))
               (declare (type u32 r))
               (return (wrap 64 (if (>= r #x80000000) (- r #x100000000) r)))))
            (#x12 ; const/4 vA, #+B
             (setf (aref *dex-vreg* va) (dex-sext4 vb))
             (setq pc (+ pc 1)))
            (#x13 ; const/16 vAA, #+BBBB
             (setf (aref *dex-vreg* aa) (dex-sext16 (dex-r16 (wrap 32 (+ cea (* (+ pc 1) 2))))))
             (setq pc (+ pc 2)))
            (#x14 ; const vAA, #+BBBBBBBB
             (setf (aref *dex-vreg* aa) (dex-r32 (wrap 32 (+ cea (* (+ pc 1) 2)))))
             (setq pc (+ pc 3)))
            (#x28 ; goto +AA
             (setq pc (wrap 32 (+ pc (dex-sext8 aa)))))
            (#x29 ; goto/16 +AAAA
             (setq pc (wrap 32 (+ pc (dex-sext16 (dex-r16 (wrap 32 (+ cea (* (+ pc 1) 2)))))))))
            ((#x32 #x33 #x34 #x35 #x36 #x37) ; if-eq/ne/lt/ge/gt/le vA, vB, +CCCC
             (let* ((x (aref *dex-vreg* va))
                    (y (aref *dex-vreg* vb))
                    (off (dex-sext16 (dex-r16 (wrap 32 (+ cea (* (+ pc 1) 2))))))
                    (take (case op
                            (#x32 (= x y)) (#x33 (/= x y))
                            (#x34 (dex-s32-lt x y)) (#x35 (not (dex-s32-lt x y)))
                            (#x36 (dex-s32-lt y x)) (t (not (dex-s32-lt y x))))))
               (declare (type u32 x y off))
               (setq pc (if take (wrap 32 (+ pc off)) (+ pc 2)))))
            ((#x38 #x39 #x3A #x3B #x3C #x3D) ; if-eqz/nez/ltz/gez/gtz/lez vAA, +BBBB
             (let* ((x (aref *dex-vreg* aa))
                    (off (dex-sext16 (dex-r16 (wrap 32 (+ cea (* (+ pc 1) 2))))))
                    (take (case op
                            (#x38 (= x 0)) (#x39 (/= x 0))
                            (#x3A (>= x #x80000000)) (#x3B (< x #x80000000))
                            (#x3C (and (/= x 0) (< x #x80000000)))
                            (t (or (= x 0) (>= x #x80000000))))))
               (declare (type u32 x off))
               (setq pc (if take (wrap 32 (+ pc off)) (+ pc 2)))))
            (#x7B (setf (aref *dex-vreg* va) (wrap 32 (- 0 (aref *dex-vreg* vb)))) (setq pc (+ pc 1))) ; neg-int
            (#x7C (setf (aref *dex-vreg* va) (wrap 32 (lognot (aref *dex-vreg* vb)))) (setq pc (+ pc 1))) ; not-int
            ((#x90 #x91 #x92 #x93 #x94 #x95 #x96 #x97 #x98 #x99 #x9A) ; 3-reg int binops
             (let* ((u1 (dex-r16 (wrap 32 (+ cea (* (+ pc 1) 2)))))
                    (r1 (aref *dex-vreg* (logand u1 #xFF)))
                    (r2 (aref *dex-vreg* (ash u1 -8)))
                    (res (case op
                           (#x90 (wrap 32 (+ r1 r2)))
                           (#x91 (wrap 32 (- r1 r2)))
                           (#x92 (wrap 32 (* r1 r2)))
                           (#x93 (dex-sdiv32 r1 r2))
                           (#x94 (dex-srem32 r1 r2))
                           (#x95 (logand r1 r2))
                           (#x96 (logior r1 r2))
                           (#x97 (logxor r1 r2))
                           (#x98 (wrap 32 (ash r1 (logand r2 31))))
                           (#x99 (dex-ashr32 r1 r2))
                           (t (ash r1 (- (logand r2 31)))))))
               (declare (type u32 u1 r1 r2 res))
               (setf (aref *dex-vreg* aa) res)
               (setq pc (+ pc 2))))
            ((#xB0 #xB1 #xB2 #xB3 #xB4 #xB5 #xB6 #xB7 #xB8 #xB9 #xBA) ; 2addr int binops
             (let* ((r1 (aref *dex-vreg* va))
                    (r2 (aref *dex-vreg* vb))
                    (res (case op
                           (#xB0 (wrap 32 (+ r1 r2)))
                           (#xB1 (wrap 32 (- r1 r2)))
                           (#xB2 (wrap 32 (* r1 r2)))
                           (#xB3 (dex-sdiv32 r1 r2))
                           (#xB4 (dex-srem32 r1 r2))
                           (#xB5 (logand r1 r2))
                           (#xB6 (logior r1 r2))
                           (#xB7 (logxor r1 r2))
                           (#xB8 (wrap 32 (ash r1 (logand r2 31))))
                           (#xB9 (dex-ashr32 r1 r2))
                           (t (ash r1 (- (logand r2 31)))))))
               (declare (type u32 r1 r2 res))
               (setf (aref *dex-vreg* va) res)
               (setq pc (+ pc 1))))
            ((#xD0 #xD1 #xD2 #xD3 #xD4 #xD5 #xD6 #xD7) ; lit16 int binops
             (let* ((r1 (aref *dex-vreg* vb))
                    (imm (dex-sext16 (dex-r16 (wrap 32 (+ cea (* (+ pc 1) 2))))))
                    (res (case op
                           (#xD0 (wrap 32 (+ r1 imm)))
                           (#xD1 (wrap 32 (- imm r1)))
                           (#xD2 (wrap 32 (* r1 imm)))
                           (#xD3 (dex-sdiv32 r1 imm))
                           (#xD4 (dex-srem32 r1 imm))
                           (#xD5 (logand r1 imm))
                           (#xD6 (logior r1 imm))
                           (t (logxor r1 imm)))))
               (declare (type u32 r1 imm res))
               (setf (aref *dex-vreg* va) res)
               (setq pc (+ pc 2))))
            ((#xD8 #xD9 #xDA #xDB #xDC #xDD #xDE #xDF #xE0 #xE1 #xE2) ; lit8 int binops
             (let* ((u1 (dex-r16 (wrap 32 (+ cea (* (+ pc 1) 2)))))
                    (r1 (aref *dex-vreg* (logand u1 #xFF)))
                    (imm (dex-sext8 (ash u1 -8)))
                    (res (case op
                           (#xD8 (wrap 32 (+ r1 imm)))
                           (#xD9 (wrap 32 (- imm r1)))
                           (#xDA (wrap 32 (* r1 imm)))
                           (#xDB (dex-sdiv32 r1 imm))
                           (#xDC (dex-srem32 r1 imm))
                           (#xDD (logand r1 imm))
                           (#xDE (logior r1 imm))
                           (#xDF (logxor r1 imm))
                           (#xE0 (wrap 32 (ash r1 (logand imm 31))))
                           (#xE1 (dex-ashr32 r1 imm))
                           (t (ash r1 (- (logand imm 31)))))))
               (declare (type u32 u1 r1 imm res))
               (setf (aref *dex-vreg* aa) res)
               (setq pc (+ pc 2))))
            (t (return 0))))))))
