;;;; x86meas.lisp - an x86-64 cost model measured on this host, from the description's own encodings.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; ucas's tables (tools/costgen) have the cores that someone transcribed. A newer core (Zen 5 here) has
;;;; no rows there. This tool measures the latency and the reciprocal throughput of each cost class
;;;; (src/isa/x86/cost/xclass.lisp) on the host, and writes a model from them. It lists no instruction by
;;;; hand: it takes the forms of each class from the description (X86-FORM-CLASS), and their bytes from
;;;; the emitter (X86-EMIT). It runs in two steps under ctil --eval, with the x86 description loaded
;;;; (tools/x86meas/README.md):
;;;;
;;;;   --set x86meas=gen --set x86meas-base=MODEL --set x86meas-out=bench.c
;;;;       writes a C program: for each form, a latency chain and a throughput block of its bytes;
;;;;   --set x86meas=model --set x86meas-base=MODEL --set x86meas-in=results.lisp
;;;;     --set x86meas-name=NAME --set x86meas-doc=TEXT --set x86meas-out=NAME.lisp
;;;;       writes the model: BASE's rows, with the latency and the reciprocal throughput that the run
;;;;       measured in place of BASE's, and the source :x.
;;;;
;;;; A form is measured when all its explicit operands are registers (gpr, vec or kreg) or immediates,
;;;; its only implicit operand is the constant 1, it writes one explicit operand at most, its vector
;;;; length is 128 or 256 bits (the classes' :x and :y), and BASE's core has its CPUID features. The
;;;; classes that need memory, a branch target or a wait are not measured (*XM-UNMEASURED*): their rows
;;;; stay BASE's. The uops, the ports and the core's widths (dispatch, ROB) stay BASE's: a timing does
;;;; not give them.
;;;;
;;;; The latency chain: instruction K writes register A or B (K even or odd) and reads the other in its
;;;; first source of the destination's type, so that each instruction waits for the one before it. Its
;;;; other sources are two constant registers, never the same one twice (XOR A, B, B would be a zero
;;;; idiom that breaks the chain). A form with no such source and a read-write destination chains
;;;; through the destination. A :w destination does not, even when the body reads it to merge: the core
;;;; breaks that dependency (VMOVD r32, xmm), so the chain would time the throughput. A form with neither has no latency here. The throughput block: 12
;;;; destinations in turn (5 for a mask register), and only constant sources. A form that both reads
;;;; and writes the flags has no throughput here: the flags would chain it.

(in-package :isa.x86)

(defparameter *xm-unmeasured*
  '(:br :load :store :lock :pause :rdtsc :rdtscp :lfence :mwaitx :ldmxcsr :stmxcsr :libm :div32 :div64 :shiftcl
    :vmaskld :vmaskst :vload :vstore :vgatherd :vgatherq :vbcastg)
  "the classes that need memory, a branch target, a wait or a fixed register: BASE's rows")

(defparameter *xm-forms-per-class* 3 "how many forms of a class and width are measured; the model takes the median")
(defparameter *xm-flags* '(cf pf af zf sf of df))

;; register numbers: (latency A B C1 C2) (throughput destinations C1 C2). rsp (4) is never used, and r15
;; counts the loop; k0 is not used, as an EVEX form reads it as "no mask"
(defparameter *xm-regs*
  '((gpr (0 1 2 3) ((0 1 2 3 5 6 7 8 9 10 11 12) 13 14))
    (vec (0 1 2 3) ((0 1 2 3 4 5 6 7 8 9 10 11) 12 13))
    (kreg (1 2 3 4) ((1 2 3 4 5) 6 7))))

(defun xm-access (o) (fifth o))
(defun xm-features (base) (getf (costm-props (find-cost-model base)) :features))

(defun xm-reads-p (body syms)
  "does BODY read one of SYMS: one in a place that is not the target of a SETQ or PSETQ"
  (cond ((symbolp body) (and (member body syms) t))
        ((atom body) nil)
        ((member (car body) '(setq psetq))
         (do ((tail (cdr body) (cddr tail)) (r nil)) ((null tail) r)
           (when (xm-reads-p (second tail) syms) (setq r t))))
        (t (some (lambda (x) (xm-reads-p x syms)) body))))

(defun xm-reads-flags-p (body) (xm-reads-p body *xm-flags*))



(defun xm-writes-flags-p (body)
  (multiple-value-bind (written all) (x86-body-symbols body nil nil)
    (declare (ignore all))
    (and (intersection written *xm-flags*) t)))

(defun xm-operand-ok-p (o)
  (if (eq (second o) :fixed)
      (eq (third o) 'one)
      (and (member (second o) '(:reg :rm :vvvv :imm :is4 :opreg))
           (member (third o) '(gpr vec kreg imm)))))

(defun xm-implicit-p (f)
  "does form F's body name a general register: an implicit operand (one-operand IMUL's RAX and RDX)"
  (multiple-value-bind (written all) (x86-body-symbols (x86f-body f) nil nil)
    (declare (ignore written))
    (and (intersection all *x86-gpr-names*) t)))

(defun xm-form-ok-p (f base)
  (let ((ops (x86f-operands f)))
    (and (every #'xm-operand-ok-p ops)
         (not (xm-implicit-p f))
         (<= (count-if (lambda (o) (member (xm-access o) '(:w :rw))) (remove-if-not #'x86-explicit-p ops)) 1)
         (<= (count-if (lambda (o) (eq (second o) :imm)) ops) 1)
         (member (x86f-vlen f) '(0 128 256))
         (x86-form-runs-p f base))))

(defun xm-vex-p (f)
  (let ((e (aref *x86-enc* (x86f-index f))))
    (or (= (x86e vex e) 1) (= (x86e evex e) 1))))

(defun xm-forms (base)
  "((class width form ...) ...): up to *XM-FORMS-PER-CLASS* forms of each measured class and width. On a core
   with AVX the VEX and EVEX forms come first: a recompiler for it emits those"
  (let ((out nil)
        (forms (x86-form-list)))
    (when (member "avx" (xm-features base) :test #'string=)
      (setq forms (append (remove-if-not #'xm-vex-p forms) (remove-if #'xm-vex-p forms))))
    (dolist (f forms)
      (multiple-value-bind (class width) (x86-form-class f)
        (when (and class (not (member class *xm-unmeasured*)) (xm-form-ok-p f base))
          (let ((row (assoc-if (lambda (k) (and (eq (first k) class) (eq (second k) width))) out)))
            (cond ((null row) (push (list (list class width) f) out))
                  ((< (length (cdr row)) *xm-forms-per-class*) (setf (cdr row) (append (cdr row) (list f)))))))))
    (reverse out)))

(defun xm-dest (f)
  "form F's destination: its first explicit operand, when the body sets it (VCOMISD's first operand is :w in
   the description, and the body writes only the flags)"
  (let ((o (first (remove-if-not #'x86-explicit-p (x86f-operands f)))))
    (and o (member (xm-access o) '(:w :rw)) (not (eq (second o) :imm))
         (member (first o) (x86-body-symbols (x86f-body f) nil nil))
         o)))

(defun xm-sources (f dest)
  (remove-if (lambda (o) (or (eq o dest) (member (second o) '(:imm :fixed))))
             (remove-if-not #'x86-explicit-p (x86f-operands f))))

(defun xm-plan (f mode k)
  "an alist (operand . register number) for instruction K of MODE (:lat or :tp), or nil: no chain"
  (let* ((dest (xm-dest f))
         (type (and dest (third dest)))
         (srcs (xm-sources f dest))
         (same (remove-if-not (lambda (o) (eq (third o) type)) srcs))
         (regs (cdr (assoc type *xm-regs*)))
         (plan nil) (flip 0))
    (flet ((const (o)
             (let ((r (cdr (assoc (third o) *xm-regs*))))
               (setq flip (- 1 flip))
               (if (= flip 1) (second (second r)) (third (second r))))))
      (ecase mode
        (:lat
         (unless dest (return-from xm-plan nil))
         (let ((a (first (first regs))) (b (second (first regs))))
           (cond (same
                  (push (cons dest (if (evenp k) a b)) plan)
                  (push (cons (first same) (if (evenp k) b a)) plan)
                  (dolist (o (rest same)) (push (cons o (if (= (setq flip (- 1 flip)) 1) (third (first regs)) (fourth (first regs)))) plan)))
                 ((eq (xm-access dest) :rw) (push (cons dest a) plan))
                 (t (return-from xm-plan nil)))
           (dolist (o srcs) (unless (assoc o plan) (push (cons o (const o)) plan)))))
        (:tp
         (when dest
           (let ((ds (first (second regs))))
             (push (cons dest (nth (mod k (length ds)) ds)) plan)))
         (dolist (o srcs) (push (cons o (const o)) plan))))
      plan)))

(defun xm-bytes (f plan buf)
  "the bytes of form F with PLAN's registers, as a list"
  (let ((reg 0) (rm 0) (vvvv 0) (imm 0))
    (dolist (o (x86f-operands f))
      (let ((n (or (cdr (assoc o plan)) 0)))
        (case (second o)
          (:reg (setq reg n))
          ((:rm :opreg) (setq rm n))
          (:vvvv (setq vvvv n))
          (:is4 (setq imm (logior imm (ash n 4))))
          (:imm (setq imm (logior imm 1))))))
    (let ((end (x86-emit buf 0 (x86f-index f) reg rm vvvv imm)) (l nil))
      (dotimes (i end) (push (aref buf i) l))
      (nreverse l))))

(defun xm-block (f mode n buf)
  "N instructions of MODE, as a list of byte lists; nil when F has no chain of MODE"
  (let ((out nil))
    (dotimes (k n (nreverse out))
      (let ((plan (xm-plan f mode k)))
        (when (and (eq mode :lat) (null plan)) (return-from xm-block nil))
        (push (xm-bytes f plan buf) out)))))

(defparameter *xm-lat-n* 64 "instructions in one pass of the latency loop")
(defparameter *xm-tp-n* 60 "of the throughput loop: 12 destinations 5 times (5 masks 12 times)")

(defun xm-write-fn (s name insns avx avx512)
  "an assembly function NAME (iterations in rdi, the constants' 64 bytes in rsi) that runs INSNS in a loop"
  (format s "__asm__(\".text\\n.p2align 6\\n~A:\\n\"~%" name)
  (format s "  \"push %rbx\\npush %rbp\\npush %r12\\npush %r13\\npush %r14\\npush %r15\\nmov %rdi, %r15\\n\"~%")
  (dotimes (i 16)
    (format s "  \"~A (%rsi), %~A~D\\n\"~%" (if avx "vmovdqu" "movdqu") (if avx "ymm" "xmm") i))
  (when avx512
    (format s "  \"mov $-1, %eax\\n\"~%")
    (loop for k from 1 to 7 do (format s "  \"kmovw %eax, %k~D\\n\"~%" k)))
  (dolist (r '("rax" "rcx" "rdx" "rbx" "rbp" "rsi" "rdi" "r8" "r9" "r10" "r11" "r12" "r13" "r14"))
    (format s "  \"mov $1, %~A\\n\"~%" r))
  (format s "  \".p2align 6\\n1:\\n\"~%")
  (dolist (b insns)
    (format s "  \".byte ~{0x~(~2,'0X~)~^,~}\\n\"~%" b))
  (format s "  \"dec %r15\\njnz 1b\\n~A\"~%" (if avx "vzeroupper\\n" ""))
  (format s "  \"pop %r15\\npop %r14\\npop %r13\\npop %r12\\npop %rbp\\npop %rbx\\nret\\n\");~%"))

(defun xm-gen (base out)
  (let* ((buf (make-array 32 :element-type '(unsigned-byte 8) :initial-element 0))
         (features (xm-features base))
         (avx (and (member "avx" features :test #'string=) t))
         (avx512 (and (member "avx512f" features :test #'string=) t))
         (rows (xm-forms base))
         (forms nil))
    (dolist (row rows)
      (dolist (f (cdr row)) (push (list (first (car row)) (second (car row)) f) forms)))
    (setq forms (nreverse forms))
    (with-open-file (s out :direction :output :if-exists :supersede)
      (format s "/* generated by tools/x86meas/x86meas.lisp from the x86-64 description, base model ~A: do not edit */~%"
              (string-downcase (string base)))
      (format s "#include \"harness.h\"~%")
      (let ((i 0))
        (dolist (x forms)
          (let* ((f (third x))
                 (lat (xm-block f :lat *xm-lat-n* buf))
                 (tp (and (not (and (xm-reads-flags-p (x86f-body f)) (xm-writes-flags-p (x86f-body f))))
                          (xm-block f :tp (if (eq (third (xm-dest f)) 'kreg) 60 *xm-tp-n*) buf))))
            (when lat (xm-write-fn s (format nil "xm_lat_~D" i) lat avx avx512)
              (format s "void xm_lat_~D(long, const void *);~%" i))
            (when tp (xm-write-fn s (format nil "xm_tp_~D" i) tp avx avx512)
              (format s "void xm_tp_~D(long, const void *);~%" i))
            (setf (cdr (last x)) (list (and lat t) (and tp t)))
            (incf i))))
      (format s "const struct xm_form xm_forms[] = {~%")
      (let ((i 0))
        (dolist (x forms)
          (format s "  {\"~(~A~)\", \"~(~A~)\", \"~A\", ~A, ~A, ~D, ~D},~%"
                  (first x) (second x) (x86f-name (third x))
                  (if (fourth x) (format nil "xm_lat_~D" i) "0")
                  (if (fifth x) (format nil "xm_tp_~D" i) "0")
                  *xm-lat-n* *xm-tp-n*)
          (incf i)))
      (format s "};~%const int xm_nforms = ~D;~%const int xm_avx = ~D;~%" (length forms) (if avx 1 0)))
    (format t "x86meas: ~D forms of ~D classes and widths written to ~A~%" (length forms) (length rows) out)))

;;; ---- the model ----------------------------------------------------------------------------------

(defun xm-median (l)
  (let* ((s (sort (copy-list l) #'<)) (n (length s)))
    (if (oddp n) (nth (floor n 2) s) (* 0.5 (+ (nth (- (floor n 2) 1) s) (nth (floor n 2) s))))))

(defun xm-round (x)
  "X to 0.01, and to a whole number when it is within 0.05 of one"
  (let ((r (round x)))
    (if (< (abs (- x r)) 0.05) r (* 0.01 (round (* 100 x))))))

(defun xm-num (x)
  (if (integerp x) (format nil "~D" x) (string-right-trim "." (string-right-trim "0" (format nil "~,2F" x)))))

(defun xm-print (s x)
  "X as the model files write it: keywords and symbols in lower case, strings as they are"
  (cond ((null x) (format s "nil"))
        ((keywordp x) (format s ":~(~A~)" (symbol-name x)))
        ((symbolp x) (format s "~(~A~)" (symbol-name x)))
        ((stringp x) (format s "~S" x))
        ((numberp x) (format s "~A" (xm-num x)))
        (t (format s "(")
           (let ((first t))
             (dolist (e x) (unless first (format s " ")) (setq first nil) (xm-print s e)))
           (format s ")"))))

(defun xm-model (base in name doc out)
  "BASE's rows, with the median of IN's measurements of each class and width"
  (let* ((m (find-cost-model base))
         (results (%read-file-forms in))
         (measured 0) (rows-out nil))
    ;; results: (class width "form" lat-or-nil tp-or-nil)
    (dolist (c (mapcar #'car *x86-cost-classes*))
      (let ((widths (gethash c (core::costm-classes m))))
        (when widths
          (push (cons c (mapcar (lambda (w)
                                  (let* ((e (cdr w))
                                         (rs (remove-if-not (lambda (r) (and (eq (first r) c) (eq (second r) (car w)))) results))
                                         (lats (remove nil (mapcar #'fourth rs)))
                                         (tps (remove nil (mapcar #'fifth rs)))
                                         (lat (if lats (xm-round (xm-median lats)) (cost-lat e)))
                                         (tp (if tps (xm-round (xm-median tps)) (cost-rtp e))))
                                    (when (or lats tps) (incf measured))
                                    (list (car w) lat tp (cost-uops e) (cost-ports e)
                                          (cond ((and lats tps) :x) (lats :xl) (tps :xt) (t (cost-src e))))))
                                widths))
                rows-out))))
    (setq rows-out (nreverse rows-out))
    (with-open-file (s out :direction :output :if-exists :supersede)
      (format s ";;;; ~(~A~).lisp - x86-64 cost model ~(~A~), ~A (generated, do not edit).~%" name name doc)
      (format s ";;;; SPDX-License-Identifier: GPL-3.0-or-later~%;;;;~%")
      (format s ";;;; Generated by tools/x86meas/x86meas.lisp: ~(~A~)'s rows (src/isa/x86/cost/~(~A~).lisp), with the~%" base base)
      (format s ";;;; latency and the reciprocal throughput measured on this host, from the description's own~%")
      (format s ";;;; encodings (tools/x86meas/README.md), in place of its, in ~D of its ~D rows. Uops, ports and~%"
              measured (reduce #'+ (mapcar (lambda (r) (length (cdr r))) rows-out)))
      (format s ";;;; the core's widths stay ~(~A~)'s. Regenerate with tools/x86meas/run.sh.~%;;;;~%" base)
      (format s ";;;; A row: (class (width latency reciprocal-throughput uops \"ports\" source) ...), cycles;~%")
      (format s ";;;; sources as in ~(~A~).lisp, and, measured on this host by tools/x86meas:~%" base)
      (format s ";;;;   :x   the latency and the reciprocal throughput~%")
      (format s ";;;;   :xl  the latency; the reciprocal throughput is ~(~A~)'s (a form that reads and writes the flags)~%" base)
      (format s ";;;;   :xt  the reciprocal throughput; the latency is ~(~A~)'s (no chain of one register type)~%~%" base)
      (format s "(in-package :isa.x86)~%~%")
      (let ((props (copy-list (costm-props m))))
        (remf props :ucas)
        (setf (getf props :alias) (string-downcase (string name)))
        (format s "(defcostmodel ~(~A~) :isa :x86 :role :cpu :unit :cycle~%  :doc ~S~%  :props " name doc)
        (xm-print s props)
        (format s "~%  :rows~%  ("))
      (let ((first t))
        (dolist (r rows-out)
          (unless first (format s "~%   "))
          (setq first nil)
          (format s "(")
          (xm-print s (car r))
          (dolist (w (cdr r))
            (format s " ")
            (xm-print s w))
          (format s ")")))
      (format s "))~%"))
    (format t "x86meas: ~D of the rows measured, written to ~A~%" measured out)))

(let ((step (%setting "x86meas")) (base (%setting "x86meas-base")))
  (cond ((equal step "gen") (xm-gen (intern (string-upcase base) :isa.x86) (%setting "x86meas-out")))
        ((equal step "model")
         (xm-model (intern (string-upcase base) :isa.x86) (%setting "x86meas-in")
                   (intern (string-upcase (%setting "x86meas-name")) :isa.x86) (%setting "x86meas-doc")
                   (%setting "x86meas-out")))
        (t (error "x86meas: --set x86meas=gen or x86meas=model"))))
