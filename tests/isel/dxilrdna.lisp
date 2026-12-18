;;;; dxilrdna.lisp - DXIL through grv onto RDNA 2: each DXIL operation proved on grv's kinds (grvop.lisp),
;;;; lowered by grvrdna.lisp, decoded back by rdna-decode, and executed on rdnaexec.lisp.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(defun dxilrdna-decode-bad (n)
  (let ((pc 0) (bad 0))
    (loop while (< pc n)
          do (let* ((lo (aref *rd-code* pc))
                    (hi (if (< (+ pc 1) n) (aref *rd-code* (+ pc 1)) 0))
                    (op (isa.rdna:rdna-decode lo hi))
                    (dw (isa.rdna:rdna-insn-dwords lo hi)))
               (when (< op 0) (incf bad))
               (incf pc (max 1 dw))))
    bad))

(defun dxilrdna-proved (specs what)
  "every operation of SPECS ((op rkind okinds) ...) has a proved plan on grv's kinds and lowers to RDNA 2"
  (let ((miss nil) (refused nil) (bad-dec 0))
    (dolist (s specs)
      (destructuring-bind (op rkind okinds) s
        (let ((plan (grv-op-plan (dxil-op-lambda op rkind okinds) rkind okinds)))
          (if (null plan)
              (push s miss)
              (let ((args (loop for k in okinds for i from 0 collect (intern (format nil "IN~D" i) :isel))))
                (grv-reset)
                (let ((*grv-group-log2* 0))
                  (eval (grv-ops-form (list (list 'res op rkind okinds args)) #'dxil-op-lambda 0))
                  (let ((n (grvrdna-compile)))
                    (if (= n 0)
                        (push (list op rkind okinds *grvrdna-why* *grvrdna-why-kind*) refused)
                        (incf bad-dec (dxilrdna-decode-bad n))))))))))
    (dolist (s (nreverse miss)) (format t "FAIL dxil->grv ~A: ~S~%" what s))
    (dolist (s (nreverse refused)) (format t "FAIL grv->rdna ~A: ~S~%" what s))
    (when (or miss refused (> bad-dec 0))
      (error "isel_dxilrdna: ~A miss=~D refused=~D bad-decode=~D" what (length miss) (length refused) bad-dec))
    (format t "dxil->grv->rdna ~A: ~D/~D proved by SAT and lowered (0 refused, 0 bad decode)~%"
            what (length specs) (length specs))))

(dxilrdna-proved *dxil-guest-int-ops* "int")
(dxilrdna-proved *dxil-guest-float-ops* "float")

(defun dxilrdna-run (n inputs)
  "execute N dwords from *RD-CODE* on rdnaexec with binding 0 holding INPUTS -> output word at slot (length inputs)"
  (isa.rdna:rdna-exec-reset-mem)
  (isa.rdna:rdna-exec-set-nprog n)
  (dotimes (i n) (isa.rdna:rdna-exec-prog-put i (aref *rd-code* i)))
  (let ((ka #x00200000) (buf #x01000000))
    (isa.rdna:rdna-exec-map-va ka 256)
    (isa.rdna:rdna-exec-map-va buf 256)
    (isa.rdna:rdna-exec-mem-write64 ka buf)
    (loop for v in inputs for i from 0
          do (isa.rdna:rdna-exec-mem-write32 (+ buf (* 4 i)) v))
    (let* ((wave (isa.rdna:make-rdna))
           (st (isa.rdna:rdna-exec-dispatch-w32 wave 0 1 ka 100000)))
      (unless (= st isa.rdna:+rdna-exec-ended+)
        (error "isel_dxilrdna: rdnaexec stopped status ~D bad-op ~D" st isa.rdna:*rdna-exec-bad-op*))
      (isa.rdna:rdna-exec-mem-read32 (+ buf (* 4 (length inputs)))))))

(defun dxilrdna-eval (ops inputs)
  "evaluate DXIL SSA OPS on INPUTS using dxil-op-lambda -> u32 result word (bool as 0/1)"
  (let ((env nil) (next inputs) (last 0))
    (dolist (o ops last)
      (destructuring-bind (dst op rkind okinds args) o
        (let* ((lam (dxil-op-lambda op rkind okinds))
               (vals (mapcar (lambda (a k)
                               (let ((v (cond ((integerp a) a)
                                              ((assoc a env) (cdr (assoc a env)))
                                              (t (let ((x (pop next))) (push (cons a x) env) x)))))
                                 (if (eq k :bool) (if (= v 0) 0 1) (ldb (byte 32 0) v))))
                             args okinds)))
          (setq last (ldb (byte 32 0) (apply (eval lam) vals)))
          (push (cons dst last) env))))))

(defmacro say-kernel (title ops cases)
  `(progn
     (grv-reset)
     (let ((*grv-group-log2* 0))
       (grv-ops ,ops dxil-op-lambda)
       (let ((n (grvrdna-compile)))
         (when (= n 0)
           (error "isel_dxilrdna: ~A refused (why ~D, kind ~D)" ,title *grvrdna-why* *grvrdna-why-kind*))
         (let ((bad (dxilrdna-decode-bad n)))
           (unless (= bad 0) (error "isel_dxilrdna: ~A bad decode ~D" ,title bad)))
         (dolist (ins ',cases)
           (let ((got (dxilrdna-run n ins)) (want (dxilrdna-eval ',ops ins)))
             (unless (= got want)
               (error "isel_dxilrdna: ~A inputs ~S -> ~8,'0X, want ~8,'0X" ,title ins got want))))
         (format t "~A: ~D dwords, ~D VGPRs, ~D cases ok~%" ,title n *grvrdna-vgprs* (length ',cases))))))

(say-kernel "add, then xor 1000"
  ((t0 "add" :u32 (:u32 :u32) (a b)) (t1 "xor" :u32 (:u32 :u32) (t0 1000)))
  ((5 7) (#xFFFFFFFF 1)))

(say-kernel "fmad"
  ((t0 "fmad" :f32 (:f32 :f32 :f32) (a b c)))
  ((#x40000000 #x40400000 #x40800000)))

(say-kernel "icmp.ult"
  ((t0 "icmp.ult" :bool (:u32 :u32) (a b)))
  ((5 7) (7 5) (5 5)))

;; End-to-end: bit counts, bitfields, floats, ordered compare, select (ops old dxilrdna.lisp lacked)
(say-kernel "dxil-e2e"
  ((r1 "add" :u32 (:u32 :u32) (a b))
   (r2 "bfrev" :u32 (:u32) (r1))
   (r3 "countbits" :u32 (:u32) (r2))
   (r4 "firstbithi" :u32 (:u32) (r3))
   (r5 "ubfe" :u32 (:u32 :u32 :u32) (r1 4 8))
   (r6 "bfi" :u32 (:u32 :u32 :u32 :u32) (8 4 r4 r5))
   (f1 "fadd" :f32 (:f32 :f32) (x y))
   (f2 "fabs" :f32 (:f32) (f1))
   (f3 "fmad" :f32 (:f32 :f32 :f32) (f2 f1 #x40400000))
   (b1 "fcmp.ord" :bool (:f32 :f32) (f3 f1))
   (r7 "select" :u32 (:bool :u32 :u32) (b1 r6 r1)))
  ((#x12345670 #x00000008 #x3F800000 #x40000000)
   (#x12345670 #x00000008 #x7FC00000 #x40000000)))
