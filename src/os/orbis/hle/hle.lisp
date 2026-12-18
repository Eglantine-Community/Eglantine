;;;; hle.lisp - the HLE of the system's libraries: functions by NID, their calling convention.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;;   (defhle "libkernel" "sceKernelUsleep" :ret :i32 :args ((usec :u32)) body...)
;;;;
;;;; declares the library function of that name, whose NID is
;;;; (orbis-nid "sceKernelUsleep"), with its prototype in the shared grammar
;;;; of hooks (src/core/hook.lisp: :ret, :args, :variadic, :effects, :via),
;;;; and defines its HLE. The body runs when the guest calls it, with CPU
;;;; (the x86 state) and each argument bound where the System V x86-64 ABI
;;;; passes it (ABI :sysv-x86-64: an integer in the next of RDI, RSI, RDX, RCX,
;;;; R8, R9, a float in the next of XMM0-XMM7, the rest on the stack:
;;;; [X8664ABI] 3.2.3). An integer argument is a u64: a uN zero-extended from
;;;; its N bits, an iN sign-extended to 64 bits, a bool 0 or 1, a 64-bit one
;;;; (:u64 :i64 :usize :isize :addr) the register; an :f32 or :f64 is the bits
;;;; of its register's low element. A stack argument is read only when the
;;;; body names it. The body's value is the result: an integer's, wrapped to
;;;; 64 bits, in RAX (also for :void), a float's bits in XMM0 (the rest of the
;;;; register 0). The prototypes are AnyPS5's and KytyPS5's C++ signatures
;;;; [ANYPS5-SIGS] [KYTYPS5], mapped to the formal types by a script; a
;;;; function neither gives keeps its parameters as :u64 and a :u64 result.
;;;; The older form (defhle lib name (params) body...) binds PARAMS to the
;;;; integer registers as :u64 (the macros that make defhle forms use it).
;;;; The hooks are installed by :import (the NID thunks, link.lisp): the
;;;; default; :via :none declares a function and defines no HLE. :install
;;;; :inline marks a function compilers expand in place (memcpy, strcpy,
;;;; sqrt): a recompiler may put its HLE in place of the guest's call
;;;; (src/core/hook.lisp); until one does, it is a thunk like the others.
;;;;
;;;; (defhle-todo lib name ...) names functions known to have no HLE yet:
;;;; each logs and returns 0. A name followed by a prototype's plist,
;;;; (defhle-todo lib name :ret T :args (...)), declares its prototype too.
;;;; A function exported by several
;;;; libraries under one NID (libkernel's pthread functions are libScePosix's
;;;; too) is found by its NID whatever the library.
;;;;
;;;; This area is detachable (src/os/orbis/hle/files.cmake): the loader
;;;; and the CPU call its functions through hooks that do nothing without it.
;;;;
;;;; The machine's last file calls (define-orbis-dispatch) when every
;;;; defhle is loaded: hle-resolve (NID -> index, for link.lisp), hle-call
;;;; (index -> run it), hle-name (index -> print its name), the call counts,
;;;; all sized from the number of functions defined.
;;;; NIDs and names as shadPS4's src/core/libraries declare them [SHADPS4].

(in-package :os.orbis)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defstruct (hle-def (:conc-name hd-)) lib name nid index sym todo size init)
  (defvar *hle-defs* nil "the HLE functions, newest first")
  (defvar *hle-by-nid* (make-hash-table :test 'eql) "nid -> hle-def")
  (defvar *hle-by-sym* (make-hash-table :test 'eq) "sym -> hle-def")
  (defvar *hle-count* 0 "length of *hle-defs*")
  ;; the integer arguments' registers by number (rdi rsi rdx rcx r8 r9): System V AMD64's (src/core/abi.lisp)
  (defparameter *hle-arg-regs*
    (mapcar (lambda (r) (abi-reg-number 'sysv-x86-64 r)) (abi-args 'sysv-x86-64 :int)))

  (defun hle-def-list () (reverse *hle-defs*))

  (defun hle-nid-sym (nid)
    "the symbol of the HLE function of NID (\"#\" and its eleven characters): its name's when it is
     defined by name, HLE/NID-<hex> otherwise (a test's way to call a function by its NID)"
    (let* ((n (nid-of-string (subseq nid 1))) (d (gethash n *hle-by-nid*)))
      (if d (hd-sym d) (intern (format nil "HLE/NID-~16,'0X" n) :os.orbis))))

  (defun register-hle (lib name todo)
    ;; a NAME of "#" and eleven characters is the function's NID itself (a function whose name is
    ;; not known; its symbol HLE/NID-<hex>). A NID registered again keeps its body: a defhle-todo of a
    ;; NID defined elsewhere (another library, another file) does not undo it
    (let* ((raw (and (= (length name) 12) (char= (char name 0) #\#)))
           (nid (if raw (nid-of-string (subseq name 1)) (compute-orbis-nid name)))
           (old (gethash nid *hle-by-nid*))
           (sym (intern (if raw (format nil "HLE/NID-~16,'0X" nid) (format nil "HLE/~A" (string-upcase name)))
                        :os.orbis)))
      ;; two names that differ only in case ("CallBack", "Callback") would share a symbol: the second's NID's
      (when (and (not old) (gethash sym *hle-by-sym*))
        (setq sym (intern (format nil "HLE/NID-~16,'0X" nid) :os.orbis)))
      (if old
          (progn (unless todo (setf (hd-todo old) nil)) old)
          (let ((d (make-hle-def :lib lib :name name :nid nid :sym sym :todo todo :index *hle-count*)))
            (incf *hle-count*)
            (setf (gethash nid *hle-by-nid*) d (gethash sym *hle-by-sym*) d)
            (push d *hle-defs*)
            d)))))

(defmacro hle-arg (i) `(aref (isa.x86:x86-gprs cpu) ,(nth i *hle-arg-regs*)))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *orbis-vias* '(:import) "the ways the Orbis libraries install a hook: their NID thunks")

  (defun hle-names-p (sym form)
    "FORM names SYM somewhere"
    (cond ((eq form sym) t) ((consp form) (or (hle-names-p sym (car form)) (hle-names-p sym (cdr form)))) (t nil)))

  (defun hle-int-arg (type x)
    "the u64 of an integer argument of TYPE whose register (or stack slot) is X (core's, shared with the Xbox
     Series X|S's HLE)"
    (hook-u64-arg type x))

  (defun hle-arg-at (type place)
    (ecase (first place)
      (:gpr (hle-int-arg type `(hle-arg ,(second place))))
      (:xmm (if (eq type :f32) `(wrap 32 (hle-xmm ,(second place))) `(wrap 64 (hle-xmm ,(second place)))))
      (:stack (if (hook-float-p type)
                  (if (eq type :f32) `(wrap 32 (stack-arg ,(second place))) `(stack-arg ,(second place)))
                  (hle-int-arg type `(stack-arg ,(second place)))))))

  (defun hle-proto (lib name plist)
    "PLIST's prototype checked and declared (*hook-decls*, ABI :sysv-x86-64) -> its :via"
    (hook-check-proto name plist)
    (let ((via (hook-check-via name plist *orbis-vias* :import)))
      (hook-declare name (list* :abi :sysv-x86-64 :lib lib :ret (getf plist :ret) :args (getf plist :args)
                               :variadic (or (getf plist :variadic) 0) :effects (or (getf plist :effects) :any)
                               :via via :install (hook-check-install name plist '(:thunk :inline) :thunk) (hook-clobbers-given plist)))
      via)))

(defmacro defhle (lib name &rest proto-and-body)
  (if (keywordp (first proto-and-body))
      (multiple-value-bind (plist body) (hook-split proto-and-body)
        (unless (eq (hle-proto lib name plist) :none)
          (let* ((d (register-hle lib name nil)) (args (getf plist :args)) (ret (getf plist :ret))
                 (bound (loop for a in args for place in (hook-layout :sysv-x86-64 args)
                              unless (and (eq (first place) :stack) (not (hle-names-p (first a) body)))
                                collect (list (first a) (hle-arg-at (second a) place))))
                 (vars (mapcar #'first bound)))
            (if (or (hook-float-p ret) (some (lambda (a) (hook-float-p (second a))) args))
                ;; a float argument or result: as defhle-fp made it
                `(defun ,(hd-sym d) (cpu)
                   (declare (type isa.x86:x86 cpu) (ignorable cpu))
                   (let ,bound
                     (declare (ignorable ,@vars))
                     ,(cond ((eq ret :f32) `(setf (hle-xmm 0) (wrap 32 (progn ,@body))))
                            ((eq ret :f64) `(setf (hle-xmm 0) (wrap 64 (progn ,@body))))
                            (t `(setf (aref (isa.x86:x86-gprs cpu) 0) (wrap 64 (progn ,@body)))))
                     nil))
                `(defun ,(hd-sym d) (cpu)
                   (declare (type isa.x86:x86 cpu) (ignorable cpu))
                   (let ,bound
                     (declare (type u64 ,@vars) (ignorable ,@vars))
                     (let ((v (wrap 64 (progn ,@body))))
                       ;; a call that switched threads (thread.lisp) leaves the next thread's RAX alone
                       (when (= *cpu-rip-set* 0) (setf (aref (isa.x86:x86-gprs cpu) 0) v)))
                     nil))))))
      (let* ((params (first proto-and-body)) (body (rest proto-and-body)) (d (register-hle lib name nil)))
        (hle-proto lib name (list :ret :u64 :args (mapcar (lambda (p) (list p :u64)) params)))
        `(defun ,(hd-sym d) (cpu)
           (declare (type isa.x86:x86 cpu) (ignorable cpu))
           (let ,(loop for p in params for i from 0 collect `(,p (hle-arg ,i)))
             (declare (type u64 ,@params) (ignorable ,@params))
             (let ((v (wrap 64 (progn ,@body))))
               ;; a call that switched threads (thread.lisp) leaves the next thread's RAX alone
               (when (= *cpu-rip-set* 0) (setf (aref (isa.x86:x86-gprs cpu) 0) v)))
             nil)))))

(defmacro stack-arg (i)
  "the (I+7)th integer argument of an HLE function: on the stack above the return address"
  `(mem-read 64 (+ (aref (isa.x86:x86-gprs cpu) 4) ,(+ 8 (* 8 i))) :le))

(defmacro hle-xmm (i) `(aref (isa.x86:x86-xmm cpu) ,i))

;; (defhle-fp "libc" "atan2f" :f32 ((y :f32) (x :f32)) body...): the older form of a function of
;; floating-point parameters or result, a defhle whose :int is :u64
(defmacro defhle-fp (lib name result params &body body)
  (flet ((ty (k) (if (eq k :int) :u64 k)))
    `(defhle ,lib ,name :ret ,(ty result) :args ,(mapcar (lambda (p) (list (first p) (ty (second p)))) params)
       ,@body)))

;; each NAME of NAMES, a string, may be followed by the plist of its prototype
(defmacro defhle-todo (lib &rest names)
  (loop while names
        do (let ((n (pop names)) (plist nil))
             (loop while (and names (keywordp (first names)))
                   do (setq plist (append plist (list (pop names) (pop names)))))
             (if plist
                 (unless (eq (hle-proto lib n plist) :none) (register-hle lib n t))
                 (register-hle lib n t))))
  nil)

;; (hle-as "target"), a body: run the HLE function of TARGET (defined before) on the arguments as they
;; are -> its result. For a function whose body is another's: a C++ class's second constructor or
;; destructor (C2 and C1, D2 and D1), a function exported under two names
(defmacro hle-as (target)
  (let ((base (find (compute-orbis-nid target) *hle-defs* :key #'hd-nid)))
    (unless (and base (not (hd-todo base))) (error "hle-as: no HLE function ~A" target))
    `(progn (,(hd-sym base) cpu) (aref (isa.x86:x86-gprs cpu) 0))))

;; (defhle-object "libkernel" "__stack_chk_guard" 8 (addr) body...): a variable the library exports
;; (shadPS4's LIB_OBJ [SHADPS4]): SIZE bytes of the kernel's range, zeroed, made when the first import
;; of it is bound; BODY then fills it, ADDR its address. An import of it is its address, not a thunk
(defmacro defhle-object (lib name size (addr) &body body)
  (let ((d (register-hle lib name nil)))
    (setf (hd-size d) size (hd-init d) t)
    `(defun ,(hd-sym d) (,addr)
       (declare (type u64 ,addr) (ignorable ,addr))
       ,@body
       nil)))

;;; ---- the dispatch, generated once every defhle is loaded -------------------------------------
;;; Sized from the functions defined: HLE-FUNCTION-COUNT of them, at most +hle-max+ (the thunks' room:
;;; link.lisp's +unk-thunks+ is #x80000 bytes of 16-byte thunks from +thunk-base+). A NID is found by a
;;; binary search of the NIDs sorted (no switch of thousands of 64-bit cases); a defhle-todo has no
;;; case of its own in hle-call: a table says which are, and one path logs its name once and returns 0.

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defconstant +hle-max+ 32768))

(declaim (type u8 *hle-log*))
(defparameter *hle-log* 0)       ; 1: every HLE call

(defmacro define-orbis-dispatch ()
  (let* ((defs (hle-def-list)) (n (max 1 (length defs)))
         (sorted (sort (copy-list defs) #'< :key #'hd-nid))
         (bodies (remove-if #'hd-todo defs)))
    (when (> (length defs) +hle-max+)
      (error "~D HLE functions: more than the ~D thunks (link.lisp's +unk-thunks+)" (length defs) +hle-max+))
    `(progn
       (defconstant hle-function-count ,(length defs))
       (declaim (type (simple-array u64 (,n)) *hle-calls* *hle-obj-addr* *hle-nid-sorted*)
                (type (simple-array u32 (,n)) *hle-nid-index*) (type (simple-array u8 (,n)) *hle-todo*))
       (defparameter *hle-calls* (make-array ,n :element-type 'u64 :initial-element 0))
       (defparameter *hle-obj-addr* (make-array ,n :element-type 'u64 :initial-element 0))
       ;; the NIDs in ascending order, each with its function's index
       (defparameter *hle-nid-sorted*
         (make-array ,n :element-type 'u64 :initial-contents ',(or (mapcar #'hd-nid sorted) '(0))))
       (defparameter *hle-nid-index*
         (make-array ,n :element-type 'u32 :initial-contents ',(or (mapcar #'hd-index sorted) '(0))))
       ;; 1: a defhle-todo
       (defparameter *hle-todo*
         (make-array ,n :element-type 'u8 :initial-contents ',(or (mapcar (lambda (d) (if (hd-todo d) 1 0)) defs) '(0))))
       (defun hle-resolve (lib nid)
         (declare (type u64 lib nid) (ignorable lib))
         (let ((lo 0) (hi hle-function-count) (r -1))
           (declare (type u32 lo hi) (type (signed-byte 32) r))
           (loop while (< lo hi)
                 do (let* ((mid (floor (+ lo hi) 2)) (x (aref *hle-nid-sorted* mid)))
                      (cond ((= x nid) (setq r (aref *hle-nid-index* mid) lo hi))
                            ((< x nid) (setq lo (+ mid 1)))
                            (t (setq hi mid)))))
           r))
       (defun hle-todo-p (index)
         (declare (type u32 index))
         (and (< index hle-function-count) (= (aref *hle-todo* index) 1)))
       (defun hle-objects-reset ()
         (dotimes (i ,n) (setf (aref *hle-obj-addr* i) 0))
         nil)
       (defun hle-object-addr (index)
         (declare (type u32 index))
         (case index
           ,@(mapcar (lambda (d)
                       `(,(hd-index d)
                         (when (= (aref *hle-obj-addr* ,(hd-index d)) 0)
                           (let ((a (kmem-alloc ,(max 16 (hd-size d)) 16)))
                             (declare (type u64 a))
                             (dotimes (i ,(max 16 (hd-size d))) (mem-write 8 (+ a i) 0))
                             (setf (aref *hle-obj-addr* ,(hd-index d)) a)
                             (,(hd-sym d) a)))
                         (aref *hle-obj-addr* ,(hd-index d))))
                     (remove-if-not #'hd-init defs))
           (otherwise 0)))
       (defun hle-name (index)
         (declare (type u32 index))
         (case index
           ,@(mapcar (lambda (d) `(,(hd-index d) (host-write-string ,(format nil "~A::~A" (hd-lib d) (hd-name d)))))
                     defs)
           (otherwise (host-write-string "?")))
         nil)
       ;; a defhle-todo called: its name said at its first call, 0 its result
       (defun hle-todo-call (cpu index)
         (declare (type isa.x86:x86 cpu) (type u32 index))
         (setq *hle-todo-calls* (+ *hle-todo-calls* 1))
         (when (and (= (aref *hle-calls* index) 1) (>= *fmt-verbose* 1))
           (host-write-string "hle: TODO ") (hle-name index) (host-newline))
         (setf (aref (isa.x86:x86-gprs cpu) 0) 0)
         nil)
       (defun hle-call (cpu index)
         (declare (type isa.x86:x86 cpu) (type u32 index))
         (when (< index hle-function-count) (setf (aref *hle-calls* index) (wrap 64 (+ (aref *hle-calls* index) 1))))
         (when (or (= *hle-log* 1) (>= *fmt-verbose* 3))
           (host-write-string "hle: ") (hle-name index) (host-write-string " (")
           (host-write-hex (hle-arg 0) 1) (host-write-string ", ") (host-write-hex (hle-arg 1) 1)
           (host-write-string ", ") (host-write-hex (hle-arg 2) 1) (host-write-string ") t")
           (host-write-hex *cur-thread* 1) (host-write-string " from ")
           (host-write-hex (mem-read 64 (aref (isa.x86:x86-gprs cpu) 4) :le) 1)
           (let ((bp (aref (isa.x86:x86-gprs cpu) 5)))
             (declare (type u64 bp))
             (host-write-string " <")
             (dotimes (i 14)
               (when (and (> bp #x1000000) (< bp #x100000000))
                 (host-write-string " ") (host-write-hex (mem-read 64 (+ bp 8) :le) 1)
                 (setq bp (mem-read 64 bp :le)))))
           (host-newline))
         ;; a call made again after its wait timed out spends the flag (thread.lisp)
         (let ((seq (thread-wait-seq)) (th *cur-thread*))
           (if (hle-todo-p index)
               (hle-todo-call cpu index)
               (case index
                 ,@(mapcar (lambda (d)
                             `(,(hd-index d)
                               ,(if (hd-init d)
                                    `(say 1 ,(format nil "hle: ~A::~A is data, called" (hd-lib d) (hd-name d)))
                                    `(,(hd-sym d) cpu))))
                           bodies)
                 (otherwise nil)))
           (thread-call-done seq th))
         nil)
       (defun hle-write-calls ()
         (dotimes (i hle-function-count)
           (let ((n (aref *hle-calls* i)))
             (when (> n 0)
               (say-on 0 "calls " (udec n) " ") (hle-name i) (host-newline))))
         nil))))

;; the executable's exit function (boot.lisp's hook)
(defhle "kit" "_kit_exit" (code)
  (say 1 "orbis: the program exited (" (udec code) ")")
  (setq *cpu-stopped* 1 *exit-code* code)
  0)

(defun orbis-exit-thunk () (+ +thunk-base+ (* 16 (hle-resolve 0 (orbis-nid "_kit_exit")))))
