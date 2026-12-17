;;;; hostdiff.lisp - register cases for the native x86 differential test.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.x86)

(defvar *host-buf* (make-array 16 :element-type '(unsigned-byte 8) :initial-element 0))
(defvar *host-seed* 1)

(defun host-random ()
  ;; SplitMix64, the same stream for a given form regardless of which others run.
  (let ((z (setq *host-seed* (wrap 64 (+ *host-seed* #x9E3779B97F4A7C15)))))
    (setq z (wrap 64 (* (logxor z (ash z -30)) #xBF58476D1CE4E5B9)))
    (setq z (wrap 64 (* (logxor z (ash z -27)) #x94D049BB133111EB)))
    (logxor z (ash z -31))))

(defun host-reg (o)
  ;; Keep implicit accumulator, count, high half and XMM0 free. [SDM] Vol. 2A, 2.1-2.7.
  (case (second o)
    (:reg 3)
    ((:rm :opreg) (if (eq (third o) 'vec) 1 6))
    (:vvvv (if (eq (third o) 'vec) 2 7))
    (:fixed (getf (nthcdr 5 o) :fixed 0))
    (:is4 0)))

(defun host-field (ops role)
  (let ((o (find role ops :key #'second)))
    (if o (host-reg o) 0)))

(defun host-skip (f)
  (let ((ops (x86f-operands f)) (body (x86f-body f)))
    (cond ((not (x86f-fn f)) "no generated semantics")
          ((member (x86f-name f) '(cpuid xgetbv)) "system state")
          ((or (find 'mem ops :key #'third)
               (x86-tree-has body (lambda (x) (member x '(mem set-mem rsp))))) "memory or stack")
          ((or (find 'rel ops :key #'third) (x86-tree-has body (lambda (x) (eq x 'rip)))) "control flow")
          ((some (lambda (o) (not (member (third o) '(gpr vec imm one)))) ops) "special register")
          ((x86-tree-has body (lambda (x) (member x '(x86-fsbase x86-gsbase x86-tsc)))) "system state"))))

;; Result slots 0..7 are GPRs, 8..11 vectors, 12 RFLAGS. Use the actual assignments:
;; e.g. one-operand IMUL writes the accumulator pair, COMISS only writes flags.
(defun host-outputs (f)
  (let* ((body (x86f-body f)) (ops (x86f-operands f))
         (written (x86-body-symbols body nil nil)) (w (x86f-opsize f))
         (out nil))
    (dolist (o ops)
      (when (and (member (first o) written) (member (third o) '(gpr vec)))
        (push (list (+ (host-reg o) (if (eq (third o) 'vec) 8 0)) (fourth o)) out)))
    (dolist (r '(rax rcx rdx))
      (when (member r written)
        (push (list (position r *x86-gpr-names*)
                    (if (and (= w 8) (= (length ops) 1)) 16 w)) out)))
    (when (eq (caar body) 'x86-pcmpstr-exec)
      (push (if (third (car body)) '(1 32) '(8 128)) out))
    (when (member (x86f-name f) '(vzeroall vzeroupper))
      (dotimes (i 4) (push (list (+ 8 i) 256) out)))
    (unless out
      (let ((mask 0))
        (loop for flag in '(cf pf af zf sf of) for bit in '(0 2 4 6 7 11)
              when (and (member flag written) (not (member flag (x86f-undefined f)))
                        (not (member flag (x86f-flags-unread f))))
                do (setq mask (logior mask (ash 1 bit))))
        (when (member (x86f-name f) '(cld std)) (setq mask #x400))
        (unless (zerop mask) (push (list 12 mask) out))))
    ;; Empty generated bodies can still have a declared destination.
    (when (and (not out) (member (fifth (first ops)) '(:w :rw)))
      (let ((d (first ops)))
        (push (list (+ (host-reg d) (if (eq (third d) 'vec) 8 0)) (fourth d)) out)))
    out))

(defun host-case (f outputs)
  (let* ((ops (x86f-operands f)) (cpu (make-x86))
         (io (find 'imm ops :key #'third))
         (imm (if io (wrap (fourth io) (host-random)) 0))
         (reg (host-field ops :reg)) (rm (max (host-field ops :rm) (host-field ops :opreg)))
         (vvvv (host-field ops :vvvv))
         (csr (logior #x1F80 (logand #xE040 (host-random))))
         (flags (logior 2 (logand #x8D5 (host-random))))
         (width (max 128 (x86f-vlen f))))
    ;; VZEROUPPER has no explicit operand. It still needs live upper halves.
    (when (member (x86f-name f) '(vzeroall vzeroupper)) (setq width 256))
    (setf (x86-mxcsr cpu) csr (x86-rflags cpu) flags)
    (dolist (o ops)
      (when (eq (third o) 'vec) (setq width (max width (fourth o)))))
    (dotimes (i 8) (setf (aref (x86-gprs cpu) i) (host-random)))
    (dotimes (i 4)
      (let ((v 0))
        (dotimes (j (/ width 64)) (setq v (logior (ash v 64) (host-random))))
        (x86-set-vreg512 cpu i v)))
    ;; Keep division in range, and double shifts within their defined counts.
    (when (member (x86f-page f) '("DIV" "IDIV") :test #'string=)
      (let ((w (x86f-opsize f)) (g (x86-gprs cpu)))
        (setf (aref g 2) 0 (aref g 0) (wrap (- w 1) (aref g 0)) (aref g 6) (logior 1 (aref g 6)))))
    (when (and (= (x86f-opsize f) 16) (member (x86f-page f) '("SHLD" "SHRD") :test #'string=))
      (setq imm (logand imm 15))
      (setf (aref (x86-gprs cpu) 1) (logand 15 (aref (x86-gprs cpu) 1))))
    ;; A zero source leaves the bit-scan destination undefined.
    (when (and (member (x86f-page f) '("BSF" "BSR") :test #'string=)
               (zerop (wrap (x86f-opsize f) (aref (x86-gprs cpu) rm))))
      (setf (aref (x86-gprs cpu) rm) 1))
    (let ((end (x86-emit *host-buf* 0 (x86f-index f) reg rm vvvv imm)))
      (format t "C ~D ~X ~X ~X " width csr flags imm)
      (dotimes (i end) (format t "~2,'0X" (aref *host-buf* i))))
    (dotimes (i 8) (format t " ~X" (aref (x86-gprs cpu) i)))
    (dotimes (i 4) (format t " ~X" (x86-vreg512 cpu i)))
    (apply (x86f-fn f) cpu
           (loop for o in ops when (x86-explicit-p o)
                 collect (if (eq (third o) 'imm) imm (host-reg o))))
    (when (not (zerop (x86-fault cpu))) (error "fault in ~A" (x86f-name f)))
    (format t " ~X" (if (x86f-float f) (x86-mxcsr cpu) 0))
    (loop for (slot bits) in outputs
          do (format t " ~D ~D ~X" slot bits
                     (cond ((= slot 12) (logand bits (x86-rflags cpu)))
                           ((= bits 512) (x86-vreg512 cpu (- slot 8)))
                           ((>= slot 8) (wrap bits (x86-vreg512 cpu (- slot 8))))
                           (t (wrap bits (aref (x86-gprs cpu) slot))))))
    (terpri)))

;; [SDM] CRC32 requires SSE4.2. A few opcode rows omit the feature
;; or give only the foundation for an EVEX packed short vector.
(defun host-features (f)
  (let ((features (copy-list (x86f-cpuid f))) (e (x86f-enc f)))
    (when (string= (x86f-page f) "CRC32") (pushnew :sse4-2 features))
    (when (= (x86e evex e) 1)
      (pushnew :avx512f features)
      (when (and (zerop (x86e evexb e)) (member (x86f-vlen f) '(128 256))
                 (not (search "LIG" (x86f-opcode f))))
        (pushnew :avx512vl features)))
    features))

;; #2495: keep exercising these exact forms and report a witness for
;; each difference. This includes bit-exact checks of approximations.
(defparameter *host-known*
  '(
    adcx.r32.r/m32
    adox.r32.r/m32
    crc32.r32.r/m16
    rcpps.xmm.xmm/m128
    rcpss.xmm.xmm/m32
    rsqrtps.xmm.xmm/m128
    rsqrtss.xmm.xmm/m32
    shufps.xmm.xmm/m128.imm8
    unpcklps.xmm.xmm/m128
    vminsd.xmm.xmm.xmm/m64
    vpalignr.ymm.ymm.ymm/m256.imm8
    vpavgb.ymm.ymm.ymm/m256
    vpavgw.ymm.ymm.ymm/m256
    vrcpps.xmm.xmm/m128
    vrcpps.ymm.ymm/m256
    vrcpss.xmm.xmm.xmm/m32
    vrsqrtps.xmm.xmm/m128
    vrsqrtps.ymm.ymm/m256
    vrsqrtss.xmm.xmm.xmm/m32
    vunpcklps.ymm.ymm.ymm/m256
    vdpbf16ps.xmm.xmm.xmm/m128
    vfixupimmpd.xmm.xmm.xmm/m128.imm8
    vrcp14pd.xmm.xmm/m128
    vrcp14ps.xmm.xmm/m128
    vrsqrt14pd.xmm.xmm/m128
    vrsqrt14ps.xmm.xmm/m128
    vscalefps.xmm.xmm.xmm/m128
    vzeroupper))

(dolist (f *host-forms*)
  (let* ((skip (host-skip f)) (outputs (unless skip (host-outputs f))))
    (if outputs
        (progn
          (format t "~A ~A~{ ~A~}~%" (if (member (x86f-name f) *host-known*) "K" "F")
                  (x86f-name f) (host-features f))
          (setq *host-seed* (x86f-index f))
          (dotimes (i *host-count*) (host-case f outputs)))
        (format t "S ~A ~A~%" (x86f-name f) (or skip "no register result")))))
