;;;; grvfk.lisp - tests/grv/kernels.lisp's float kernels through grvrdna.lisp, run on rdnaexec.lisp, each lane against GRV-FOLD.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The 15 float kernels (fadd ... ffract, fne) over 1000 lanes: the first 676 the pairs of 26 special words (zeros,
;;;; subnormals, the normal ends, infinities, NaNs), the rest random words. A line per kernel: its dwords, the
;;;; compares it was written with, the lanes unlike the exact meaning (GRV-FOLD's); then "rdna grvfk: PASS".
;;;;
;;;; Every kernel but fdiv must be exact on every lane. fdiv is grvrdna.lisp's own (:own in rdna.lisp, the kit's
;;;; unsafe float model): v_rcp_f32 then v_mul_f32, two roundings. rdnaexec rounds v_rcp_f32 to nearest (its
;;;; semantics, gen/sem-rdna1.lisp); the hardware's is within 1 ulp, which this run does not model. So each fdiv
;;;; lane must be that lowering's meaning, fmul(a, frcp(b)) by GRV-FOLD, and its lanes unlike the exact quotient
;;;; are counted, not hidden. The stated bound: where the exact quotient, 1/b and the lane are all normal floats,
;;;; the lane is within 2 ulps of the exact quotient (two roundings of at most half an ulp each, relative). Outside
;;;; that domain (1/b or the quotient subnormal, zero, infinite or NaN) no ulp bound holds: the lanes there are
;;;; counted on their own, and each is still the lowering's meaning.

(in-package :present)

(defconstant +rfk-kernarg-va+ #x00200000)
(defconstant +rfk-buf-va+     #x01000000)
(defconstant +rfk-fdiv+ 9)
(defconstant +rfk-ulps+ 2)

(defun rfk-normal-p (x)
  "1 when the f32 word X is a normal float (its exponent neither 0 nor 255)"
  (declare (type u32 x))
  (let ((e (ldb (byte 8 23) x))) (if (and (/= e 0) (/= e 255)) 1 0)))

(defun rfk-ulps (x y)
  "the representable f32 steps between finite words X and Y"
  (declare (type u32 x y))
  (let ((mx (logand x #x7FFFFFFF)) (my (logand y #x7FFFFFFF)))
    (declare (type u32 mx my))
    (cond ((/= (logand (logxor x y) #x80000000) 0) (+ mx my))
          ((> mx my) (- mx my))
          (t (- my mx)))))

(defun rfk-fdiv-lowered (w)
  "lane W of fdiv as grvrdna.lisp writes it: fmul(a, frcp(b)), each GRV-FOLD's"
  (declare (type u32 w))
  (let ((r (isel::grv-fold (grvk-fkind 12) (aref *grvk-fops* (+ (* 3 w) 1)) 0 0)))
    (declare (type u64 r))
    (wrap 32 (isel::grv-fold (grvk-fkind 1) (aref *grvk-fops* (* 3 w)) (wrap 32 r) 0))))

(defun rfk-compares (n)
  "the names of the compares among *RD-CODE*'s N dwords, in order, each once"
  (declare (type u32 n))
  (let ((pc 0) (out nil))
    (loop while (< pc n)
          do (let* ((lo (aref isel::*rd-code* pc)) (hi (if (< (+ pc 1) n) (aref isel::*rd-code* (+ pc 1)) 0))
                    (op (isa.rdna:rdna-decode lo hi)))
               (when (>= op 0)
                 (let ((name (string-downcase (string (first (nth op (isa.rdna::rdna-encodings)))))))
                   (when (and (eql (search "v_cmp_" name) 0) (not (member name out :test #'string=)))
                     (push name out))))
               (incf pc (max 1 (isa.rdna:rdna-insn-dwords lo hi)))))
    (nreverse out)))

(defun rfk-run (k)
  "float kernel K through grvrdna on rdnaexec, its line -> the lanes that fail"
  (declare (type u32 k))
  (setq isel::*grv-group-log2* 5)
  (grvk-build-float k)
  (let ((ndw (isel::grvrdna-compile)) (bad 0) (inexact 0) (outside 0) (maxulp 0))
    (declare (type u32 ndw bad inexact outside maxulp))
    (when (= ndw 0)
      (grvk-fsay k) (format t ": refused, why ~D~%" isel::*grvrdna-why*)
      (return-from rfk-run 1))
    (isa.rdna:rdna-exec-reset-mem)
    (isa.rdna:rdna-exec-set-nprog ndw)
    (dotimes (i ndw) (isa.rdna:rdna-exec-prog-put i (aref isel::*rd-code* i)))
    (isa.rdna:rdna-exec-map-va +rfk-buf-va+ #x10000)
    (dotimes (w +grvk-flanes+)
      (dotimes (j 3)
        (isa.rdna:rdna-exec-mem-write32 (+ +rfk-buf-va+ (* #x1000 (+ j 1)) (* 4 w)) (aref *grvk-fops* (+ (* 3 w) j)))))
    ;; the bindings' addresses, then the parameters (sxgrv.lisp's: word 0 its block, (param k) word k + 1)
    (isa.rdna:rdna-exec-map-va +rfk-kernarg-va+ 256)
    (dotimes (b 4) (isa.rdna:rdna-exec-mem-write64 (+ +rfk-kernarg-va+ (* b 8)) +rfk-buf-va+))
    (loop for p in (list +grvk-block+ +grvk-flanes+ #x1000 #x2000 #x3000 #x4000) for i from 0
          do (isa.rdna:rdna-exec-mem-write32 (+ +rfk-kernarg-va+ 64 (* i 4)) p))
    (let ((wave (isa.rdna:make-rdna)))
      (dotimes (gx (ceiling +grvk-flanes+ 32))
        (let ((st (isa.rdna:rdna-exec-dispatch-w32 wave gx 32 +rfk-kernarg-va+ 500000)))
          (unless (= st isa.rdna:+rdna-exec-ended+)
            (format t "rdna grvfk: wg ~D stopped, status ~D~%" gx st)
            (incf bad)))))
    (dotimes (w +grvk-flanes+)
      (let ((got (isa.rdna:rdna-exec-mem-read32 (+ +rfk-buf-va+ #x4000 (* 4 w)))) (want (grvk-fexact k w)))
        (declare (type u32 got want))
        (unless (or (= want #xFFFFFFFF) (= got want))
          (incf inexact)
          (if (/= k +rfk-fdiv+)
              (progn (when (< bad 4) (format t "rdna grvfk: lane ~D ~8,'0X, exact ~8,'0X~%" w got want)) (incf bad))
              (let ((r (isel::grv-fold (grvk-fkind 12) (aref *grvk-fops* (+ (* 3 w) 1)) 0 0)))
                (declare (type u64 r))
                (cond ((/= got (rfk-fdiv-lowered w))
                       (format t "rdna grvfk: fdiv lane ~D ~8,'0X, the lowering's ~8,'0X~%" w got (rfk-fdiv-lowered w))
                       (incf bad))
                      ((and (= (rfk-normal-p want) 1) (= (rfk-normal-p got) 1) (= (rfk-normal-p (wrap 32 r)) 1))
                       (let ((u (rfk-ulps got want)))
                         (declare (type u32 u))
                         (setq maxulp (max maxulp u))
                         (when (> u +rfk-ulps+)
                           (format t "rdna grvfk: fdiv lane ~D ~8,'0X is ~D ulps from ~8,'0X~%" w got u want)
                           (incf bad))))
                      (t (incf outside))))))))
    (grvk-fsay k)
    (format t ": ~D dwords, compares~{ ~A~}, ~D of ~D lanes unlike the exact meaning" ndw
            (rfk-compares ndw) inexact +grvk-flanes+)
    (when (= k +rfk-fdiv+)
      (format t " (~D in the bound's domain, the farthest ~D ulps from it, the bound ~D; ~D outside the domain)"
              (- inexact outside) maxulp +rfk-ulps+ outside))
    (format t "~%")
    bad))

(grvk-fops)
(let ((bad 0))
  (dotimes (k +grvk-fkinds+) (incf bad (rfk-run k)))
  (format t "rdna grvfk: ~A~%" (if (= bad 0) "PASS" "FAIL"))
  (unless (= bad 0) (error "rdna grvfk: ~D lanes fail" bad)))
