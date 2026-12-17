;; The SPU's double-precision arithmetic on x86-64 with the FPSCR's flags kept (no build model, as an lle
;; build keeps them; src/isa/spu/float.lisp's SPU-DP-WRITE): the covers the flags need, then each
;; instruction's plans with 8 samples of the whole state and each write proved, and plans the proofs
;; must refute. isel_spux86 covers the same instructions within the whole table.
(in-package :isel)

(defun double-plan-nodes (plan)
  "the form nodes of PLAN, one for each read"
  (if (and (consp plan) (eq (car plan) :op)) (cons plan (mapcan #'double-plan-nodes (cddddr plan))) nil))

;; 1. What the flags of a slice need from the cover, each expression covered as dfa's writes are: both
;;    slices' flags side by side (FPSCR words 1 and 2, a 64-bit value at bit 64 beside one below it),
;;    a denormal operand (its bits' test an AND), an overflow of a sum of flushed operands (the flush a
;;    value of its operand's width), and an invalid operation (its operands' classes, tests under OR, of
;;    one test for a conversion); and a flushed constant left in a lane's body
(let* ((isa 'isa.spu::spu) (host (isel-host :x86)) (sl (guest-slots isa)) (fl (guest-files isa))
       (ra '(:reg isa.spu::ra)) (rb '(:reg isa.spu::rb)) (hi `(ash ,ra -64)) (lo `(wrap 64 ,rb))
       (*print-pretty* nil))
  (with-isel-host (host)
    (let* ((*static-p* #'static-p) (*uwidth-leaf* (guest-uwidth-leaf-for isa :slots sl))
           (*pure-fns* (guest-readers isa)) (*prove-isa* isa)
           (*port-cover-memo* (make-hash-table :test 'equal))
           (mine nil) (source *tile-source*)
           (*tile-source* (lambda () (or mine (setq mine (guest-tiles isa source :slots sl :files fl
                                                                        :narrow (host-entry host :narrow-tiles nil))))))
           (insn (find-insn isa 'isa.spu::dfa)) (*field-widths* (guest-field-widths isa insn))
           (*uwidth-memo* (make-hash-table :test 'equal)) (*synth-cache* (make-hash-table :test 'equal))
           (*static-memo* (make-hash-table :test 'eq)))
      (dolist (c (list (list "two slices' flags into words 1 and 2" :v128
                             `(logior (ash (logand ,hi 255) 64) (ash (logand ,lo 255) 32)))
                       (list "a denormal operand" :i64 `(if (fsubnormal-p :f64 ,hi) #x100 0))
                       (list "an overflow of flushed operands" :i64
                             `(if (/= (logand (fflags fadd :f64 :rne (fdaz :f64 ,hi) (fdaz :f64 ,lo) :tiny :before) 4) 0)
                                  #x2000 0))
                       (list "an invalid operation" :i64
                             `(if (/= (logand (fflags fadd :f64 :rne ,hi ,lo :tiny :before) 1) 0) #x400 0))
                       (list "an invalid conversion to a single" :i64
                             `(if (/= (logand (fflags fcvt :f32 :f64 :rne (fdaz :f64 ,hi) :tiny :before) 1) 0) #x400 0))))
        (destructuring-bind (what kind expr) c
          (let ((e (static-split (simp `(wrap ,(if (eq kind :v128) 128 64) ,expr)))))
            (multiple-value-bind (cost plan) (cover e kind nil (make-hash-table :test 'equal))
              (declare (ignore cost))
              ;; the plan's last form, and how many forms it computes (each once)
              (format t "~A: ~:[no cover~;~:*~(~A~), ~D forms~]~%" what (and plan (eq (car plan) :op) (second plan))
                      (length (remove-duplicates (double-plan-nodes plan) :test #'eq)))))))
      ;; a flush has its operand's width, and a constant flushed in a lane's body (VMX's vrefp divides 1.0
      ;; so) reads nothing: no scalar of the registers to lift into a splat, it stays in the lanes
      (format t "a flushed constant in a lane's body, lifted out of it: ~(~S~)~%"
              (second (multiple-value-list
                       (x86-lift-scalars (list 32 '(%l) '(fdiv :f32 :rne (fdaz :f32 1065353216) (fdaz :f32 %l))
                                               (list '(:reg isa.spu::ra))))))))))

;; 2. the instructions: plans, 8 samples, each write proved; fesd and frds, whose values have no cover in an
;;    hle build either, after them
(defparameter *double-names* (list 'isa.spu::dfa 'isa.spu::dfs 'isa.spu::dfm 'isa.spu::dfma 'isa.spu::dfms
                                    'isa.spu::dfnms 'isa.spu::dfnma 'isa.spu::fesd 'isa.spu::frds))
(defparameter *double-tilings* (auto-pair-tilings-of 'isa.spu::spu :x86 *double-names*))
(print-auto-pair-tilings 'isa.spu::spu :x86 :samples 8 :names *double-names*)
(print-auto-pair-proofs "spu -> x86-64" 'isa.spu::spu :x86 :names *double-names*)

;; 3. one instruction's plan against another's meaning: each must be refuted
(dolist (m '((isa.spu::dfa . isa.spu::dfm) (isa.spu::dfm . isa.spu::dfa) (isa.spu::dfma . isa.spu::dfnma)
             (isa.spu::dfms . isa.spu::dfnms)))
  (let ((v (second (assoc (car m) *double-tilings*))))
    (format t "~(~A~)'s plan as ~(~A~): ~(~A~)~%" (car m) (cdr m)
            (and v (car (prove-guest-variant 'isa.spu::spu (isel-host :x86) (cdr m) v))))))
