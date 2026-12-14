;;;; callplan.lisp - a graphics API's calls as instructions, planned by inverting their meanings: SceGxm's, Direct3D 8's.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A graphics API whose calls set a state (SceGxm on the Vita, Direct3D 8 on Windows 98) is an ISA:
;;;; a call's arguments are its operands, its meaning what it does to the API's state, and the API's
;;;; derive gives that state as the abstract graphics state (gfx.lisp). One description for both roles:
;;;; a guest's HLE runs the bodies; a presenter on that API as a host asks for gfx places and values, and
;;;; the planner here finds the calls whose meaning gives them. Nothing maps a mode to an argument by hand,
;;;; and nothing here knows an API: each declares itself (DEFCALLAPI) and its calls (DEFAPICMD).
;;;;
;;;;   (defcallapi gxm :title "SceGxm" :package :isa.gxm :state sgx :place-prefix "SGX-" :fn-prefix "GXM-"
;;;;               :make make-sgx :derive gxm-derive :gfx sgx-gfx :host-call gxm-host-call)
;;;;   (defapicmd gxm set-cull-mode "sceGxmSetCullMode" ((mode (enum 0 1 2))) (setf (sgx-cull g) mode))
;;;;
;;;; A parameter's domain is what the call accepts:
;;;;
;;;;   u32 f32                   any value
;;;;   (enum v ...)              one of the enumeration's values
;;;;   (field pos width)         an enumeration whose values are k << pos
;;;;   (fields (pos width) ...)  a word of fields
;;;;
;;;; A body writes the state G through its places ((<prefix>x g), (aref (<prefix>x g) i)), not through a
;;;; local that holds an array: the planner saves and restores what a body writes from them. A body that
;;;; calls a gfx operation (GFX-DRAW) makes it, with the parameters it passes as constants fixed.
;;;;
;;;; The planner (CALL-STATE-PLAN), for each wanted place not yet holding its value:
;;;;
;;;;   1. a parameter's variables, from its domain: an enumeration one variable of its values, a
;;;;      (field pos width) one of k << pos, each field of a (fields ...) one, u32 and f32 a number
;;;;   2. the variables a wanted place depends on: those whose change changes it, found by running
;;;;      the call on the state and deriving (CALL-PROBE; the state put back after), also with one
;;;;      other variable changed
;;;;   3. the values: the free variables enumerated when they have at most 4096 combinations, and
;;;;      in each at most one number solved as an affine function (probed at two points, checked)
;;;;   4. a parameter that only indexes an array (an attribute's, a stream's) is tried at each value
;;;;
;;;; A gfx operation is made by the call whose body calls it (CALL-OP-PLAN); that call's own arguments
;;;; (a draw's topology, index type, count) are solved the same way. DEFINE-API-CALLS plans a sequence
;;;; when a presenter is built and bakes its arguments as affine forms of run-time values.

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defstruct (call-api (:conc-name callapi-))
    name title package state place-prefix fn-prefix make derive gfx host-call
    (cmds nil)      ; its calls (DEFAPICMD), in definition order
    (planned nil))  ; ((name prep calls) ...): the calls DEFINE-API-CALLS planned, at the bases

  (defstruct (call-cmd (:conc-name callcmd-))
    api name c-name fn params body doc
    save put now   ; the functions DEFAPICMD makes from BODY: below
    index)         ; the parameters BODY uses only to index an array (an attribute's, a stream's)

  (defvar *call-apis* nil "the APIs whose calls are described (DEFCALLAPI)")

  (defun find-call-api (name)
    (or (find (symbol-name name) *call-apis* :key (lambda (a) (symbol-name (callapi-name a))) :test #'string=)
        (error "no API ~S (DEFCALLAPI)" name)))

  (defun find-call-cmd (api name)
    (let ((a (if (call-api-p api) api (find-call-api api))))
      (or (find (symbol-name name) (callapi-cmds a) :key (lambda (c) (symbol-name (callcmd-name c))) :test #'string=)
          (error "no ~A call ~S (DEFAPICMD)" (callapi-name a) name))))

  (defun call-word-p (x name)
    "is X the symbol NAME in any package? A domain is read in its API's package (ENUM, FIELD, FIELDS, F32)"
    (and (symbolp x) (string= (symbol-name x) name)))

  (defun call-f32-p (d) (call-word-p d "F32"))

  (defun call-domain-type (d)
    (if (call-f32-p d) 'single-float 'u32))

  (defun call-body-stores (api body)
    "((place value) ...): the SETF pairs of BODY whose place is the state's (an accessor of G with the
     API's prefix, or an AREF of one)"
    (let ((out nil) (prefix (callapi-place-prefix api)))
      (labels ((state-place-p (p)
                 (and (consp p)
                      (or (and (symbolp (car p)) (eql 0 (search prefix (symbol-name (car p)))) (symbolp (second p)) (string= (symbol-name (second p)) "G"))
                          (and (eq (car p) 'aref) (state-place-p (second p))))))
               (walk (x)
                 (when (consp x)
                   (when (eq (car x) 'setf)
                     (loop for (p v) on (cdr x) by #'cddr
                           do (when (state-place-p p) (push (list p v) out))))
                   (mapc #'walk x))))
        (walk body))
      (nreverse out)))

  (defun call-body-index-params (api params body)
    "the parameters BODY uses only as an AREF's index"
    (let ((stores (call-body-stores api body)))
      (remove-if-not (lambda (p)
                       (and (some (lambda (s) (and (eq (car (first s)) 'aref) (eq (third (first s)) p))) stores)
                            (notany (lambda (s) (eq (second s) p)) stores)))
                     (mapcar #'first params))))

  (defun call-op-command-p (cmd)
    "does CMD's body make a gfx operation (a draw)?"
    (labels ((walk (x) (and (consp x) (or (find (car x) *gfx-ops* :key #'gop-fn) (some #'walk x)))))
      (walk (callcmd-body cmd)))))

(defmacro defcallapi (name &key title package state place-prefix fn-prefix make derive gfx host-call)
  "an API whose calls DEFAPICMD describes: its name in messages (TITLE), its package, its state's type (STATE), the prefix of the state's
   accessors (PLACE-PREFIX) and of its calls' functions (FN-PREFIX), the functions that make a state
   (MAKE), give it as the abstract state (DERIVE: the state; GFX: the state -> its gfx), and the macro
   that makes a planned call on the host (HOST-CALL: (host-call (command arg...)))"
  `(eval-when (:compile-toplevel :load-toplevel :execute)
     (let ((old (find ',name *call-apis* :key #'callapi-name)))
       (setq *call-apis* (append (remove ',name *call-apis* :key #'callapi-name)
                                 (list (make-call-api :name ',name :title ,(or title (symbol-name name)) :package ,package :state ',state
                                                      :place-prefix ,place-prefix :fn-prefix ,fn-prefix
                                                      :make ',make :derive ',derive :gfx ',gfx
                                                      :host-call ',host-call
                                                      :cmds (and old (callapi-cmds old)))))))))

;; (defapicmd api name "c-name" ((param domain) ...) "doc" body...) defines (<FN-PREFIX><NAME> g param...),
;; BODY on the state G, and from BODY's stores:
;;   (<FN-PREFIX><NAME>-SAVE g param...)      the values of the places BODY writes
;;   (<FN-PREFIX><NAME>-PUT g values param...) those places set back
;;   (<FN-PREFIX><NAME>-NOW g param...)       each parameter's current value: the place BODY stores it in
;;                                            as it is, else the value given
(defmacro defapicmd (api-name name c-name params &body body)
  (let* ((api (find-call-api api-name))
         (pkg (find-package (callapi-package api)))
         (g (intern "G" pkg))                    ; the state, as the bodies (read in the API's package) name it
         (doc (and (stringp (car body)) (car body)))
         (forms (if doc (cdr body) body))
         (stem (format nil "~A~A" (callapi-fn-prefix api) (symbol-name name)))
         (fn (intern stem pkg))
         (save (intern (format nil "~A-SAVE" stem) pkg))
         (put (intern (format nil "~A-PUT" stem) pkg))
         (now (intern (format nil "~A-NOW" stem) pkg))
         (names (mapcar #'first params))
         (stores (call-body-stores api forms))
         (places (remove-duplicates (mapcar #'first stores) :test #'equal :from-end t))
         (decls `(declare (ignorable ,g ,@names)
                          ,@(mapcar (lambda (p) `(type ,(call-domain-type (second p)) ,(first p))) params))))
    `(progn
       (eval-when (:compile-toplevel :load-toplevel :execute)
         (let ((a (find-call-api ',api-name)))
           (setf (callapi-cmds a)
                 (append (remove ',name (callapi-cmds a) :key #'callcmd-name)
                         (list (make-call-cmd :api ',api-name :name ',name :c-name ,c-name :fn ',fn
                                              :params ',params :body ',forms :doc ,doc :save ',save :put ',put
                                              :now ',now :index ',(call-body-index-params api params forms)))))))
       (defun ,fn (,g ,@names)
         ,@(and doc (list doc))
         (declare (type ,(callapi-state api) ,g)
                  ,@(mapcar (lambda (p) `(type ,(call-domain-type (second p)) ,(first p))) params))
         ,@forms
         nil)
       (defun ,save (,g ,@names) ,decls (list ,@places))
       (defun ,put (,g values ,@names)
         ,decls
         ,@(loop for p in places for i from 0 collect `(setf ,p (nth ,i values)))
         nil)
       (defun ,now (,g ,@names)
         ,decls
         (list ,@(mapcar (lambda (n)
                           (let ((s (find-if (lambda (v) (or (eq v n)
                                                             (and (consp v) (eq (car v) 'if) (member n (cddr v)))))
                                             stores :key #'second)))
                             (if s (first s) n)))
                         names))))))

;;; ---- the planner: build-time functions (they run when a presenter is built, never in a kit) ---------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun call-gfx-get (gfx place)
    "the value of PLACE (group [i] field) in GFX"
    (let* ((group (first place)) (field (car (last place))) (i (and (= (length place) 3) (second place)))
           (x (funcall (gfx-sym 'gfx group field) gfx)))
      (if i (aref x i) x)))

  (defun call-derive (api g)
    (funcall (callapi-derive api) g))

  (defun call-state-gfx (api g)
    (funcall (callapi-gfx api) g))

  (defun call-probe (api g cmd args place)
    "PLACE of the abstract state after CMD with ARGS on G; G as it was after"
    (let ((saved (apply (callcmd-save cmd) g args)))
      (apply (callcmd-fn cmd) g args)
      (call-derive api g)
      (prog1 (call-gfx-get (call-state-gfx api g) place)
        (apply (callcmd-put cmd) g saved args))))

  (defun call-domain-values (d)
    "the values of the finite domain D, or nil"
    (cond ((and (consp d) (call-word-p (car d) "ENUM")) (cdr d))
          ((and (consp d) (call-word-p (car d) "FIELD"))
           (loop for k below (ash 1 (third d)) collect (ash k (second d))))))

  (defun call-vars (cmd)
    "CMD's variables: (i :set values), (i :sub pos width) or (i :num type), I the parameter's position"
    (loop for p in (callcmd-params cmd) for i from 0
          unless (member (first p) (callcmd-index cmd))
            append (let ((d (second p)))
                     (cond ((call-domain-values d) (list (list i :set (call-domain-values d))))
                           ((and (consp d) (call-word-p (car d) "FIELDS"))
                            (mapcar (lambda (f) (list i :sub (first f) (second f))) (cdr d)))
                           (t (list (list i :num d)))))))

  (defun call-var-values (v)
    (ecase (second v)
      (:set (third v))
      (:sub (loop for k below (ash 1 (fourth v)) collect k))))

  (defun call-var-set (args v x)
    "ARGS with variable V at X"
    (let ((a (copy-list args)) (i (first v)))
      (setf (nth i a) (if (eq (second v) :sub) (dpb x (byte (fourth v) (third v)) (nth i a)) x))
      a))

  (defun call-var-get (args v)
    (if (eq (second v) :sub) (ldb (byte (fourth v) (third v)) (nth (first v) args)) (nth (first v) args)))

  (defun call-var-others (v x)
    "two values of V other than X, to probe it with"
    (ecase (second v)
      (:set (let ((r (remove x (third v)))) (list (first r) (car (last r)))))
      (:sub (list (logxor x 1) (logxor x (- (ash 1 (fourth v)) 1))))
      (:num (if (call-f32-p (third v)) (list (+ x 1.0) (- x 0.5)) (list (logxor x 1) (logand (+ x #x1000) #xFFFFFFFF))))))

  (defun call-deps-1 (api g cmd args place)
    (let ((base (call-probe api g cmd args place)))
      (remove-if-not (lambda (v)
                       (some (lambda (x) (and x (not (eql base (call-probe api g cmd (call-var-set args v x) place)))))
                             (call-var-others v (call-var-get args v))))
                     (call-vars cmd))))

  (defun call-deps (api g cmd args place)
    "the variables of CMD that PLACE depends on at ARGS, and at ARGS with one variable changed (a
     variable that matters only with another set: blending on, and a blend function)"
    (let ((deps (call-deps-1 api g cmd args place)))
      (dolist (v (call-vars cmd) deps)
        (dolist (x (call-var-others v (call-var-get args v)))
          (when x
            (let ((more (set-difference (call-deps-1 api g cmd (call-var-set args v x) place) deps :test #'equal)))
              (when more
                (dolist (d (cons v more)) (pushnew d deps :test #'equal)))))))))

  (defun call-var-range-p (v x)
    (if (call-f32-p (third v)) (floatp x) (and (integerp x) (<= 0 x #xFFFFFFFF))))

  (defun call-solve-num (api g cmd args v place target)
    "ARGS with the number V solved so that CMD gives TARGET, or nil: probed at P and P + 1, P from 0,
     the target itself and the middle of the range (away from a clamp), as an affine function"
    (let ((float (call-f32-p (third v))))
      (dolist (p (if float (list 0.0 (float target 1.0)) (remove-duplicates (remove-if-not #'integerp (list 0 target #x8000))))
                 nil)
        (when (call-var-range-p v p)
          (let ((y0 (call-probe api g cmd (call-var-set args v p) place))
                (y1 (call-probe api g cmd (call-var-set args v (+ p (if float 1.0 1))) place)))
            (when (and (numberp y0) (numberp y1) (/= y0 y1))
              ;; an integer solves it when the slope divides the distance (no ratio: ctil has none)
              (let* ((x (if float
                            (coerce (+ p (/ (- target y0) (- y1 y0))) 'single-float)
                            (multiple-value-bind (q r) (floor (- target y0) (- y1 y0))
                              (and (= r 0) (+ p q)))))
                     (a (and x (call-var-range-p v x) (call-var-set args v x))))
                (when (and a (eql (call-probe api g cmd a place) target))
                  (return a)))))))))

  (defun call-solve (api g cmd args place target &optional fixed also)
    "ARGS changed in PLACE's variables (not those of FIXED) so that CMD gives TARGET and keeps ALSO
     ((place value) ...) -> (values args variables), or nil: the finite variables enumerated (at most
     4096 combinations), at most one number solved in each"
    (let* ((deps (set-difference (call-deps api g cmd args place) fixed :test #'equal))
           (finite (remove :num deps :key #'second))
           (nums (remove-if-not (lambda (v) (eq (second v) :num)) deps))
           (combos (reduce #'* (mapcar (lambda (v) (length (call-var-values v))) finite))))
      (when (and deps (<= (length nums) 1) (<= combos 4096) (or (null nums) (numberp target)))
        (dotimes (k combos nil)
          (let ((a args) (rest k))
            (dolist (v finite)
              (let ((vals (call-var-values v)))
                (setq a (call-var-set a v (nth (mod rest (length vals)) vals)) rest (floor rest (length vals)))))
            (let ((a (if nums (call-solve-num api g cmd a (first nums) place target) a)))
              (when (and a (eql (call-probe api g cmd a place) target)
                         (every (lambda (w) (eql (call-probe api g cmd a (first w)) (second w))) also))
                (return (values a deps)))))))))

  (defun call-index-args (g cmd)
    "for each value of CMD's index parameters: the arguments, each other parameter at its current value"
    (let* ((params (callcmd-params cmd))
           (combos (list (mapcar (lambda (p) (or (first (call-domain-values (second p))) (if (call-f32-p (second p)) 0.0 0)))
                                 params))))
      (dolist (ix (callcmd-index cmd))
        (let ((i (position ix params :key #'first)))
          (setq combos (loop for c in combos
                             append (mapcar (lambda (x) (let ((a (copy-list c))) (setf (nth i a) x) a))
                                            (call-domain-values (second (nth i params))))))))
      (mapcar (lambda (c) (apply (callcmd-now cmd) g c)) combos)))

  (defun call-state-plan (api-name g wants)
    "the calls giving WANTS ((place value) ...) from G -> (values ((command arg...) ...) refused);
     G becomes the state after the calls. A call that gives several wants is made once: its variables
     that an earlier want chose stay as chosen, else any change that keeps the earlier wants. Every
     call keeps every earlier want, those the state met before any call included (KEPT)"
    (let ((api (find-call-api api-name)) (calls nil) (fixed nil) (refused nil) (kept nil))   ; FIXED: ((command arg...) variables want...)
      (dolist (w wants)
        (destructuring-bind (place target) w
          (call-derive api g)
          (unless (eql (call-gfx-get (call-state-gfx api g) place) target)
            (let ((found nil))
              (dolist (cmd (callapi-cmds api))
                (unless (or found (call-op-command-p cmd))
                  (dolist (args (call-index-args g cmd))
                    (unless found
                      (let* ((same (find-if (lambda (c) (and (eq (car c) (callcmd-name cmd))
                                                             (every (lambda (ix) (let ((i (position ix (callcmd-params cmd) :key #'first)))
                                                                                   (eql (nth i (cdr c)) (nth i args))))
                                                                    (callcmd-index cmd))))
                                            calls))
                             (held (and same (cadr (assoc same fixed))))
                             (before (and same (cddr (assoc same fixed)))))
                        ;; the variables earlier wants chose held; else any; every earlier want kept
                        (multiple-value-bind (a vars) (multiple-value-bind (a vars) (call-solve api g cmd args place target held kept)
                                                        (if a (values a vars) (and same (call-solve api g cmd args place target nil kept))))
                          (when a
                            (apply (callcmd-fn cmd) g a)
                            (let ((call (cons (callcmd-name cmd) a)))
                              (if same
                                  (progn (setf (cdr same) a)
                                         (setf (cdr (assoc same fixed)) (cons (union held vars :test #'equal)
                                                                              (cons w before))))
                                  (progn (push call calls) (push (list* call vars (list w)) fixed)))
                              (setq found call)))))))))
              (unless found
                (push (list place target (format nil "no ~A state call gives it (a draw gives its own: CALL-OP-PLAN)"
                                                 (callapi-title api)))
                      refused))))
          ;; a want met (by the state or a call) is kept; a refused one is not
          (unless (find place refused :key #'first :test #'equal)
            (setq kept (append kept (list w))))))
      ;; a later call may undo an earlier want
      (call-derive api g)
      (dolist (w wants)
        (unless (or (eql (call-gfx-get (call-state-gfx api g) (first w)) (second w)) (find (first w) refused :key #'first :test #'equal))
          (push (list (first w) (second w) "a later call changed it") refused)))
      (values (nreverse calls) (nreverse refused))))

  (defun call-op-plan (api-name op &optional g wants)
    "the call that makes the gfx operation OP (its body calls it) -> (values command args refused):
     with G, its arguments solved so that the call gives WANTS ((place value) ...), the draw's own
     (the topology, the index type, the count...), each argument not wanted at its current value; G
     becomes the state after the call. Without G: (values command call-form)"
    (let* ((api (find-call-api api-name))
           (fn (gfx-sym 'gfx op))
           (cmd (find-if (lambda (c)
                           (labels ((walk (x) (if (and (consp x) (eq (car x) fn)) x (and (consp x) (some #'walk x)))))
                             (walk (callcmd-body c))))
                         (callapi-cmds api))))
      (cond
        ((null cmd) nil)
        ((null g)
         (labels ((walk (x) (if (and (consp x) (eq (car x) fn)) x (and (consp x) (some #'walk x)))))
           (values (callcmd-name cmd) (walk (callcmd-body cmd)))))
        (t
         (let ((args (first (call-index-args g cmd))) (held nil) (done nil) (refused nil))
           (dolist (w wants)
             (destructuring-bind (place target) w
               (unless (eql (call-probe api g cmd args place) target)
                 (multiple-value-bind (a vars)
                     (multiple-value-bind (a vars) (call-solve api g cmd args place target held done)
                       (if a (values a vars) (call-solve api g cmd args place target nil done)))
                   (if a
                       (setq args a held (union held vars :test #'equal))
                       (push (list place target (format nil "no argument of ~(~A~) gives it" (callcmd-name cmd)))
                             refused))))
               (push w done)))
           (apply (callcmd-fn cmd) g args)
           (values (callcmd-name cmd) args (nreverse refused))))))))

;;; ---- calls planned when a presenter is built ------------------------------------------------------
;;;
;;;   (define-api-calls api name (earlier ...) prep fixed vars [op op-fixed])
;;;
;;; defines (NAME var ...), the host calls (the API's HOST-CALL) that give FIXED ((place value) ...) and
;;; VARS ((var place base second end [:op]) ...: a number at run time) on the state the EARLIER
;;; definitions' calls leave, then OP's call (a draw) with OP-FIXED and the vars marked :op, its own
;;; arguments. They are planned now: at the bases, at each var's second value (the others at their
;;; bases), and checked at the ends. An argument is the base's plus each var's change times its distance
;;; from its base; a call whose arguments are not affine in the vars, or whose command changes with them,
;;; stops the build, with the call named. PREP (a function of the planning state, or nil) sets what is a
;;; program's fact and no gfx place gives (SceGxm: an attribute's PA register, which the shader patcher
;;; reads from the GXP).

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun call-plan-state (api earlier prep)
    "a fresh state, PREP run on it and the EARLIER definitions' calls made"
    (let ((g (funcall (callapi-make api))))
      (when prep (funcall prep g))
      (dolist (name earlier g)
        (let ((e (assoc name (callapi-planned api))))
          (unless e (error "DEFINE-API-CALLS: no earlier definition ~S" name))
          (dolist (c (third e)) (apply (callcmd-fn (find-call-cmd api (car c))) g (cdr c)))))))

  (defun call-plan-at (api earlier prep fixed vars ks op op-fixed)
    "the calls for FIXED, VARS at the values KS, then OP's (with OP-FIXED and the vars marked :op)
     -> ((command arg...) ...)"
    (let* ((g (call-plan-state api earlier prep))
           (state (append fixed (loop for v in vars for k in ks unless (eq (sixth v) :op) collect (list (second v) k))))
           (own (append op-fixed (loop for v in vars for k in ks when (eq (sixth v) :op) collect (list (second v) k)))))
      (multiple-value-bind (calls refused) (call-state-plan (callapi-name api) g state)
        (when refused (error "DEFINE-API-CALLS: the planner refuses ~S" refused))
        (if op
            (multiple-value-bind (cmd args refused) (call-op-plan (callapi-name api) op g own)
              (when (or refused (null cmd)) (error "DEFINE-API-CALLS: the planner refuses ~S for ~S" refused op))
              (append calls (list (cons cmd args))))
            calls))))

  (defun call-plan-bake (api earlier prep fixed vars op op-fixed)
    "-> ((command (base-arg (delta ...)) ...) ...): each call's arguments, affine in VARS"
    (let* ((ks0 (mapcar #'third vars))
           (base (call-plan-at api earlier prep fixed vars ks0 op op-fixed))
           (moved (loop for v in vars for i from 0
                        collect (let ((ks (copy-list ks0)))
                                  (setf (nth i ks) (fourth v))
                                  (call-plan-at api earlier prep fixed vars ks op op-fixed)))))
      (dolist (m moved)
        (unless (equal (mapcar #'car m) (mapcar #'car base))
          (error "DEFINE-API-CALLS: the calls change with a var: ~S and ~S" (mapcar #'car base) (mapcar #'car m))))
      (let ((baked (loop for c in base for j from 0
                         collect (cons (car c)
                                       (loop for a in (cdr c) for k from 0
                                             collect (list a (loop for v in vars for m in moved
                                                                   collect (call-slope (- (nth k (cdr (nth j m))) a)
                                                                                       (- (fourth v) (third v)))))))))
            (ends (call-plan-at api earlier prep fixed vars (mapcar #'fifth vars) op op-fixed)))
        ;; checked at the ends
        (loop for c in baked for e in ends
              do (loop for (a ds) in (cdr c) for got in (cdr e)
                       do (let ((want (+ a (loop for v in vars for d in ds sum (call-slope-times d (- (fifth v) (third v)))))))
                            (unless (and (car c) want (= want got)
                                         (or (integerp a) (every #'call-slope-zerop ds) (floatp got)))
                              (error "DEFINE-API-CALLS: ~(~A~) is not affine in ~S (~S planned, ~S baked)"
                                     (car c) (mapcar #'first vars) got want)))))
        (values baked base))))

  (defun call-slope (num den)
    "the change NUM over DEN of a var: an integer, or (num den) reduced when DEN does not divide it (ctil
     has no ratios), or a float"
    (if (or (floatp num) (floatp den))
        (/ num den)
        (let* ((g (gcd num den)) (n (floor num g)) (d (floor den g)))
          (when (< d 0) (setq n (- n) d (- d)))
          (if (= d 1) n (list n d)))))

  (defun call-slope-zerop (d) (and (numberp d) (zerop d)))

  (defun call-slope-times (d x)
    "slope D times the integer X, or nil when a fraction is left"
    (cond ((numberp d) (* d x))
          (t (multiple-value-bind (q r) (floor (* (first d) x) (second d)) (and (= r 0) q)))))

  (defun call-baked-arg (a ds vars)
    "the run-time form of an argument: its base A and its changes DS by VARS; a slope (num den) is exact on
     the values whose change it divides (the ends are checked: CALL-PLAN-BAKE)"
    (let ((terms (loop for v in vars for d in ds
                       unless (call-slope-zerop d)
                         collect (cond ((integerp d) `(* ,d (- ,(first v) ,(third v))))
                                       ((consp d) `(floor (* ,(first d) (- ,(first v) ,(third v))) ,(second d)))
                                       (t (error "a float change ~S" d))))))
      (cond ((null terms) a)
            ((floatp a) (error "DEFINE-API-CALLS: a float argument that changes"))
            (t `(wrap 32 (+ ,a ,@terms)))))))

(defmacro define-api-calls (api-name name earlier prep fixed vars &optional op op-fixed)
  (let* ((api (find-call-api api-name))
         (prep-fn (and prep (eval prep))))
    (multiple-value-bind (baked base) (call-plan-bake api earlier prep-fn fixed vars op op-fixed)
      (setf (callapi-planned api) (cons (list name prep-fn base) (remove name (callapi-planned api) :key #'first)))
      `(progn
         (defun ,name ,(mapcar #'first vars)
           (declare (type s64 ,@(mapcar #'first vars)) (ignorable ,@(mapcar #'first vars)))
           ,@(mapcar (lambda (c) `(,(callapi-host-call api)
                                   (,(car c) ,@(mapcar (lambda (ad) (call-baked-arg (first ad) (second ad) vars))
                                                       (cdr c)))))
                     baked)
           nil)))))
