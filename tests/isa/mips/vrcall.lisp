;;;; vrcall.lisp - the VR4300's call effects (DEFCALL) held to their bodies: every place a body reads or writes is declared.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; VR4300-TRANSLATE (mmu4k.lisp) and VR4300-PC-TARGET (vrdefs.lisp) are
;;;; calls in the instructions' bodies that isel and fnprove do not read:
;;;; their DEFCALL declares what each reads and writes (src/core/call.lisp).
;;;; Here each body, and every function of the description it calls, is
;;;; walked (its Lisp definition, %FN-LAMBDA, its macros expanded as this
;;;; build expands them, MACROLET's local ones too; every path, but a COND
;;;; clause whose test expands to nil, the other build's): each state slot
;;;; or register file it reads ((mips-SLOT cpu), or a variable bound to
;;;; one) and writes (SETF of one, of an element of one), each read or
;;;; write of memory, each host function it calls (listed: a gap's name on
;;;; the kit's output, which DEFCALL has no key for). A place the body
;;;; reads or writes that its declaration does not name is undeclared, and
;;;; the test fails; a declared place this build's body leaves alone is
;;;; listed (the other build's). The near miss: translate's body against
;;;; pc-target's declaration, which names none of its TLB, is refused.
;;;; Run in the LLE build (mips_vrcall) and the HLE build (mips_vrcall_hle,
;;;; vrhle.lisp): BUILD-CASE expands each body to its side.

(in-package :isa.mips)

(defvar *vc-fails* 0)

(defun vc-slot-of (sym)
  "the state slot SYM accesses ((mips-SLOT cpu)), or nil"
  (and (symbolp sym)
       (let ((n (symbol-name sym)))
         (and (> (length n) 5) (string= "MIPS-" (subseq n 0 5))
              (find (subseq n 5) (mapcar #'first (core::struct-slot-specs 'mips))
                    :key #'symbol-name :test #'string=)))))

(defun vc-env (defs)
  "the macro environment of the MACROLET definition lists DEFS, outermost first"
  (eval (reduce (lambda (d inner) `(macrolet ,d ,inner)) defs
                :from-end t :initial-value '(%vc-env))))

(defmacro %vc-env (&environment e) `',e)

(defun vc-body (fn)
  "-> (values reads writes memory hosts): what FN's body does, the functions of the description it calls
   followed, each list of names sorted"
  (let ((reads nil) (writes nil) (memory nil) (hosts nil) (seen nil))
    (labels ((local-p (sym defs) (some (lambda (d) (assoc sym d)) defs))
             (macro-p (sym defs) (and (symbolp sym) (or (local-p sym defs) (macro-function sym))))
             (slot-form (x) (and (consp x) (vc-slot-of (car x)) (eq (second x) 'cpu) (vc-slot-of (car x))))
             (place (p defs vars)
               ;; a place SETF writes: a slot, an element of one (its index read), a variable bound to one
               ;; (VARS: ((variable . slot) ...)), a macro's; any other variable is the body's own
               (cond ((slot-form p) (pushnew (slot-form p) writes))
                     ((and (symbolp p) (assoc p vars)) (pushnew (cdr (assoc p vars)) writes))
                     ((symbolp p))
                     ((and (consp p) (eq (car p) 'aref))
                      (place (second p) defs vars) (dolist (y (cddr p)) (walk y defs vars)))
                     ((and (consp p) (macro-p (car p) defs)) (place (macroexpand-1 p (vc-env defs)) defs vars))
                     (t (error "vrcall: a place it cannot read: ~S" p))))
             (walk (x defs vars)
               (cond ((atom x))
                     ((member (car x) '(quote declare)))
                     ((eq (car x) 'macrolet)
                      (let ((d (append defs (list (second x))))) (dolist (y (cddr x)) (walk y d vars))))
                     ;; a binding is no call: its form is read, and a variable bound to a slot is that slot
                     ((member (car x) '(let let*))
                      (let ((inner vars))
                        (dolist (b (second x))
                          (when (consp b)
                            (walk (second b) defs (if (eq (car x) 'let*) inner vars))
                            (when (slot-form (second b)) (push (cons (first b) (slot-form (second b))) inner))))
                        (dolist (y (cddr x)) (walk y defs inner))))
                     ;; a clause whose test is nil (expanded: the other build's BUILD-CASE side) never runs
                     ((eq (car x) 'cond)
                      (dolist (c (cdr x))
                        (let ((test (if (and (consp (car c)) (macro-p (car (car c)) defs))
                                        (macroexpand (car c) (vc-env defs))
                                        (car c))))
                          (loop while (and (consp test) (eq (car test) 'progn) (= (length test) 2))
                                do (setq test (second test)))
                          (when test (walk test defs vars) (dolist (y (cdr c)) (walk y defs vars))))))
                     ((member (car x) '(setf setq))
                      (loop for (p v) on (cdr x) by #'cddr do (place p defs vars) (walk v defs vars)))
                     ((and (eq (car x) 'function) (consp (second x)) (eq (car (second x)) 'setf))
                      (pushnew (vc-slot-of (second (second x))) writes))
                     ((not (symbolp (car x))) (dolist (y x) (walk y defs vars)))
                     ((slot-form x) (pushnew (slot-form x) reads))
                     ((macro-p (car x) defs) (walk (macroexpand-1 x (vc-env defs)) defs vars))
                     (t
                      (let ((n (symbol-name (car x))))
                        (cond ((member n '("MEM-READ" "WMEM-READ" "SMEM-READ") :test #'string=) (pushnew :read memory))
                              ((member n '("MEM-WRITE" "WMEM-WRITE" "SMEM-WRITE") :test #'string=) (pushnew :write memory))
                              ((member (car x) core::*ctil-hosts* :key #'car) (pushnew (car x) hosts))
                              ;; a function of the description: its body, once
                              ((and (eq (symbol-package (car x)) (find-package :isa.mips)) (fboundp (car x))
                                    (not (member (car x) seen)))
                               (push (car x) seen)
                               (let ((def (core::%fn-lambda (car x))))
                                 (unless def (error "vrcall: ~S has no definition to read" (car x)))
                                 (dolist (y (cdr def)) (walk y defs nil))))))
                      (dolist (y (cdr x)) (walk y defs vars))))))
      (push fn seen)
      (dolist (y (cdr (core::%fn-lambda fn))) (walk y nil nil)))
    (flet ((names (l) (sort (mapcar (lambda (s) (string-downcase (symbol-name s))) l) #'string<)))
      (values (names reads) (names writes) (names memory) (names hosts)))))

(defun vc-declared (info dir)
  "the slots and register files INFO (a DEFCALL's) declares it reads (DIR :read) or writes (:write)"
  (sort (mapcar (lambda (s) (string-downcase (symbol-name s)))
                (if (eq dir :read)
                    (append (core:call-reads-slots info) (core:call-reads-regs info))
                    (append (core:call-writes-slots info) (core:call-writes-regs info))))
        #'string<))

(defun vc-check (fn decl)
  "FN's body against the declaration of DECL's DEFCALL: -> the places undeclared, ((dir name) ...)"
  (let ((info (core:find-call decl t)))
    (multiple-value-bind (reads writes memory hosts) (vc-body fn)
      (let* ((dr (vc-declared info :read)) (dw (vc-declared info :write))
             (bad (append (loop for r in reads unless (member r dr :test #'string=) collect (list :read r))
                          (loop for w in writes unless (member w dw :test #'string=) collect (list :write w))
                          (and (member "read" memory :test #'string=) (not (core:call-reads-memory-p info))
                               (list (list :read "memory")))
                          (and (member "write" memory :test #'string=) (not (core:call-writes-memory-p info))
                               (list (list :write "memory"))))))
        (format t "~(~A~)~:[, against ~(~A~)'s declaration~;~*~]~%" fn (eq fn decl) decl)
        (format t "  declared reads:  ~{~A~^ ~}~%  declared writes: ~{~A~^ ~}~%" dr dw)
        (format t "  body reads:  ~:[none~;~:*~{~A~^ ~}~]~%  body writes: ~:[none~;~:*~{~A~^ ~}~]~%" reads writes)
        (format t "  body memory: ~:[none~;~:*~{~A~^ ~}~]; host calls: ~:[none~;~:*~{~A~^ ~}~]~%" memory hosts)
        (format t "  declared, not in this build's body: reads ~:[none~;~:*~{~A~^ ~}~], writes ~:[none~;~:*~{~A~^ ~}~]~%"
                (remove-if (lambda (r) (member r reads :test #'string=)) dr)
                (remove-if (lambda (w) (member w writes :test #'string=)) dw))
        (format t "  undeclared: ~:[none~;~:*~{~{~(~A~) ~A~}~^, ~}~]~%" bad)
        bad))))

(format t "build: ~:[LLE~;HLE~]~%" (build-has :hle))
(dolist (fn '(vr4300-translate vr4300-pc-target))
  (when (vc-check fn fn) (incf *vc-fails*)))
;; the near miss: a declaration that leaves out what the body reads and writes is refused
(unless (vc-check 'vr4300-translate 'vr4300-pc-target)
  (format t "  WRONG: translate's TLB reads pass pc-target's declaration~%")
  (incf *vc-fails*))
(format t "vr4300 call effects: ~D wrong~%" *vc-fails*)
(unless (= *vc-fails* 0) (error "vr4300 call effects: ~D wrong" *vc-fails*))
