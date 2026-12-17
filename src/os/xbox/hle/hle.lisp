;;;; hle.lisp - the HLE of the console's DLLs: functions by (DLL, name) and by (DLL, ordinal), Windows x64 ABI.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;;   (defxhle "xmem.dll" "XMemFree" :ret :void :args ((address :addr) (attributes :u64)) body...)
;;;;   (defxhle ("xgameruntime.dll" "xmem.dll") "XMemAlloc" body...)
;;;;
;;;; declares the function NAME of the DLL (or of each DLL of a list: one
;;;; function exported by several) with its prototype in the shared grammar
;;;; of hooks (src/core/hook.lisp: :ret, :args, :variadic, :effects, :via,
;;;; :install), and defines its HLE. A form with no :ret takes the
;;;; prototype of the table (src/os/xbox/gen/exports.lisp, tools/xgdkgen:
;;;; the documented signatures [BLACKWALL]), which a later file must not
;;;; contradict. The body runs when the guest calls the function, each
;;;; argument bound where the Windows x64 ABI passes it (:win64, [MSX64ABI]:
;;;; argument I in RCX, RDX, R8, R9 or XMM0-XMM3 for I < 4, else the Ith
;;;; eightbyte above the return address, the home space being the first
;;;; four), an integer as a u64 (a uN zero-extended, an iN sign-extended,
;;;; core's HOOK-U64-ARG as the Orbis HLE reads it), a float as the bits of
;;;; its register's low element. A stack argument is read only when the body
;;;; names it. The body's value is the result: an integer's in RAX (also for
;;;; :void), a float's bits in XMM0. The hooks are installed by :import (the
;;;; IAT slot bound to the function's thunk, pe.lisp) as :thunk: the
;;;; platform's only ways yet.
;;;;
;;;; (defxdll "dll" (NAME ORDINAL . PROTO) ...): the table's form. Each
;;;; export is a function of the HLE: with no defxhle body it is a stub (a
;;;; defxhle-todo), which says its name at its first call and returns 0 (in
;;;; RAX: S_OK for an HRESULT). (defxhle-todo "dll" "name" ...) names a
;;;; function outside the table that has no body yet.
;;;;
;;;; The keys (pe.lisp): an import by name is found by the key of (DLL,
;;;; name), one by ordinal by the key of (DLL, ordinal) when the table gives
;;;; the ordinal. The last file of the area calls (define-xbox-dispatch):
;;;; HLE-RESOLVE (key -> index, a binary search of the sorted keys),
;;;; HLE-DLL-P, HLE-CALL (index -> run it), HLE-NAME, the call counts. This
;;;; area is detachable: without it the loader binds every import of a
;;;; console DLL to an unknown thunk (pe.lisp's hooks).

(in-package :os.xbox)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defstruct (xhle (:conc-name xh-)) dll name ordinal proto sym body todo index)
  (defvar *xhle-defs* nil "the HLE functions, newest first")
  (defvar *xdll-table* nil "((dll name ordinal proto) ...): the table's exports, as its forms give them")

  (defun dll= (a b) (string= (string-downcase a) (string-downcase b)))

  (defun xh-same-p (d dll name) (and (dll= (xh-dll d) dll) (string= (xh-name d) name)))

  (defun xhle-find (dll name) (find-if (lambda (d) (xh-same-p d dll name)) *xhle-defs*))

  (defun xdll-proto (dll name)
    (fourth (find-if (lambda (e) (and (dll= (first e) dll) (string= (second e) name))) *xdll-table*)))

  (defun xhle-proto (dll name plist)
    "PLIST's prototype checked and declared (*hook-decls*, ABI :win64) -> the plist"
    (let ((where (format nil "~A!~A" dll name)))
      (hook-check-proto where plist)
      (hook-check-via where plist '(:import) :import)
      (hook-declare name (list* :abi :win64 :dll dll :ret (getf plist :ret) :args (getf plist :args)
                               :variadic (or (getf plist :variadic) 0) :effects (or (getf plist :effects) :any)
                               :via :import :install (hook-check-install where plist '(:thunk) :thunk) (hook-clobbers-given plist)))
      plist))

  (defun xhle-register (dll name ordinal proto todo)
    "the function NAME of DLL, made or found; a body (TODO nil) replaces a stub, never the reverse"
    (let ((old (xhle-find dll name)))
      (cond (old
             (when (and ordinal (null (xh-ordinal old))) (setf (xh-ordinal old) ordinal))
             (when (and proto (null (xh-proto old))) (setf (xh-proto old) proto))
             (unless todo (setf (xh-todo old) nil))
             old)
            (t (let ((d (make-xhle :dll dll :name name :ordinal ordinal :proto proto :todo todo
                                   :sym (intern (format nil "HLE/~A/~A" (string-upcase dll) (string-upcase name))
                                                :os.xbox))))
                 (push d *xhle-defs*)
                 d)))))

  (defun xhle-names-p (sym form)
    (cond ((eq form sym) t) ((consp form) (or (xhle-names-p sym (car form)) (xhle-names-p sym (cdr form)))) (t nil)))

  (defun xhle-arg-at (type place)
    (ecase (first place)
      (:gpr (hook-u64-arg type `(gpr ,(x64-reg-of-place place))))
      (:xmm `(wrap ,(if (eq type :f32) 32 64) (xmm ,(second place))))
      (:stack (let ((x `(mem-read 64 (+ (gpr 4) ,(+ 8 (* 8 (second place)))) :le)))
                (if (hook-float-p type) `(wrap ,(if (eq type :f32) 32 64) ,x) (hook-u64-arg type x)))))))

(defmacro defxdll (dll &rest entries)
  "the table's exports of DLL: each (NAME ORDINAL . PROTO), recorded; the dispatch makes their stubs"
  (dolist (e entries)
    (destructuring-bind (name ordinal &rest proto) e
      (push (list dll name ordinal proto) *xdll-table*)))
  nil)

(defmacro defxhle (dlls name &rest proto-and-body)
  (multiple-value-bind (plist body) (hook-split proto-and-body)
    (let* ((dlls (if (listp dlls) dlls (list dlls)))
           (plist (if (getf plist :ret) plist (append (xdll-proto (first dlls) name) plist))))
      (unless (getf plist :ret)
        (error "defxhle ~A!~A: no :ret, and the table has no prototype for it" (first dlls) name))
      (dolist (dll dlls) (xhle-proto dll name plist))
      (let* ((sym (intern (format nil "HLE/~A" (string-upcase name)) :os.xbox))
             (args (getf plist :args)) (ret (getf plist :ret))
             (bound (loop for a in args for place in (hook-layout :win64 args)
                          unless (and (eq (first place) :stack) (not (xhle-names-p (first a) body)))
                            collect (list (first a) (xhle-arg-at (second a) place))))
             (vars (mapcar #'first bound)))
        (dolist (dll dlls)
          (let ((d (xhle-register dll name nil plist nil)))
            (setf (xh-body d) sym)))
        `(defun ,sym ()
           (let ,bound
             (declare (type u64 ,@vars) (ignorable ,@vars))
             ,(cond ((eq ret :f32) `(setf (xmm 0) (wrap 32 (progn ,@body))))
                    ((eq ret :f64) `(setf (xmm 0) (wrap 64 (progn ,@body))))
                    ((eq ret :void) `(progn ,@body nil))
                    (t `(let ((v (wrap 64 (progn ,@body))))
                          (when (= *cpu-rip-set* 0) (setf (gpr 0) v)))))
             nil))))))

;; each NAME of NAMES, a string, may be followed by the plist of its prototype
(defmacro defxhle-todo (dll &rest names)
  (loop while names
        do (let ((n (pop names)) (plist nil))
             (loop while (and names (keywordp (first names)))
                   do (setq plist (append plist (list (pop names) (pop names)))))
             (when plist (xhle-proto dll n plist))
             (xhle-register dll n nil plist t)))
  nil)

;;; ---- the dispatch, generated once every function is loaded ------------------------------------
;;; Every export of the table that no defxhle defined becomes a stub. The functions are numbered in
;;; the order (DLL, name), their thunks +thunk-base+ + 16 * index (pe.lisp), at most +hle-max+.

(declaim (type u8 *hle-log*))
(defparameter *hle-log* 0)       ; 1: every HLE call

(defmacro define-xbox-dispatch ()
  ;; the table's exports, each a stub unless defined, with its prototype declared
  (dolist (e (reverse *xdll-table*))
    (destructuring-bind (dll name ordinal proto) e
      (let ((d (xhle-find dll name)))
        (unless (and d (xh-body d))
          (when proto (xhle-proto dll name proto)))
        (xhle-register dll name ordinal proto t))))
  (let* ((defs (sort (copy-list *xhle-defs*)
                     (lambda (a b) (let ((x (string-downcase (xh-dll a))) (y (string-downcase (xh-dll b))))
                                     (or (string< x y) (and (string= x y) (string< (xh-name a) (xh-name b))))))))
         (n (max 1 (length defs)))
         (keys nil) (dll-keys nil))
    (when (> (length defs) +hle-max+)
      (error "~D HLE functions: more than the ~D thunks (pe.lisp's +hle-max+)" (length defs) +hle-max+))
    (loop for d in defs for i from 0
          do (setf (xh-index d) i)
             (push (cons (import-key-of (xh-dll d) (xh-name d)) i) keys)
             (when (xh-ordinal d) (push (cons (ordinal-key-of (xh-dll d) (xh-ordinal d)) i) keys))
             (pushnew (dll-key-of (xh-dll d)) dll-keys))
    (setq keys (sort keys #'< :key #'car) dll-keys (sort dll-keys #'<))
    (loop for (a b) on keys
          when (and b (= (car a) (car b)))
            do (error "the HLE keys of ~A and ~A collide" (nth (cdr a) defs) (nth (cdr b) defs)))
    `(progn
       (defconstant hle-function-count ,(length defs))
       (defconstant hle-key-count ,(length keys))
       (declaim (type (simple-array u64 (,n)) *hle-calls*)
                (type (simple-array u64 (,(length keys))) *hle-key-sorted*)
                (type (simple-array u32 (,(length keys))) *hle-key-index*)
                (type (simple-array u64 (,(length dll-keys))) *hle-dll-keys*)
                (type (simple-array u8 (,n)) *hle-todo*))
       (defparameter *hle-calls* (make-array ,n :element-type 'u64 :initial-element 0))
       (defparameter *hle-key-sorted* (make-array ,(length keys) :element-type 'u64 :initial-contents ',(mapcar #'car keys)))
       (defparameter *hle-key-index* (make-array ,(length keys) :element-type 'u32 :initial-contents ',(mapcar #'cdr keys)))
       (defparameter *hle-dll-keys* (make-array ,(length dll-keys) :element-type 'u64 :initial-contents ',dll-keys))
       ;; 1: a stub
       (defparameter *hle-todo*
         (make-array ,n :element-type 'u8 :initial-contents ',(or (mapcar (lambda (d) (if (xh-body d) 0 1)) defs) '(0))))
       (defun hle-resolve (key)
         (declare (type u64 key))
         (let ((lo 0) (hi hle-key-count) (r -1))
           (declare (type u32 lo hi) (type (signed-byte 32) r))
           (loop while (< lo hi)
                 do (let* ((mid (floor (+ lo hi) 2)) (x (aref *hle-key-sorted* mid)))
                      (cond ((= x key) (setq r (aref *hle-key-index* mid) lo hi))
                            ((< x key) (setq lo (+ mid 1)))
                            (t (setq hi mid)))))
           r))
       (defun hle-dll-p (dllh)
         (declare (type u64 dllh))
         (let ((r 0))
           (declare (type u8 r))
           (dotimes (i ,(length dll-keys)) (when (= (aref *hle-dll-keys* i) dllh) (setq r 1)))
           (= r 1)))
       (defun hle-boot ()
         (dotimes (i ,n) (setf (aref *hle-calls* i) 0))
         (hle-state-reset)
         nil)
       (defun hle-name (index)
         (declare (type u32 index))
         (case index
           ,@(mapcar (lambda (d) `(,(xh-index d) (host-write-string ,(format nil "~A!~A" (xh-dll d) (xh-name d)))))
                     defs)
           (otherwise (host-write-string "?")))
         nil)
       (defun hle-call (index)
         (declare (type u32 index))
         (when (< index hle-function-count) (setf (aref *hle-calls* index) (wrap 64 (+ (aref *hle-calls* index) 1))))
         (when (or (= *hle-log* 1) (>= *fmt-verbose* 3))
           (host-write-string "hle: ") (hle-name index) (host-write-string " (")
           (host-write-hex (gpr ,(x64-arg-reg 0)) 1) (host-write-string ", ") (host-write-hex (gpr ,(x64-arg-reg 1)) 1)
           (host-write-string ", ") (host-write-hex (gpr ,(x64-arg-reg 2)) 1) (host-write-string ", ")
           (host-write-hex (gpr ,(x64-arg-reg 3)) 1)
           (host-write-string ") from ") (host-write-hex (mem-read 64 (gpr 4) :le) 1) (host-newline))
         (if (and (< index hle-function-count) (= (aref *hle-todo* index) 1))
             (progn
               (setq *hle-todo-calls* (+ *hle-todo-calls* 1))
               (when (and (= (aref *hle-calls* index) 1) (>= *fmt-verbose* 1))
                 (host-write-string "hle: TODO ") (hle-name index) (host-newline))
               (setf (gpr 0) 0))
             (case index
               ,@(mapcar (lambda (d) `(,(xh-index d) (,(xh-body d))))
                         (remove-if-not #'xh-body defs))
               (otherwise nil)))
         (hle-after-call)
         nil)
       (defun hle-write-calls ()
         (dotimes (i hle-function-count)
           (let ((c (aref *hle-calls* i)))
             (when (> c 0)
               (say-on 0 "calls " (udec c) " ") (hle-name i) (host-newline))))
         nil))))
