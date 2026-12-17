;;;; nv2aspv.lisp - NV2A vertex programs -> grv -> SPIR-V: every lane-mapped op against NV2A semantics (isel_nv2aspv).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each NV2A-VPM / NV2A-VPI operation with an NV2A-LANE-MAP is lowered to
;;;; core:grv RVSDG nodes (src/isel/guest-nv2a.lisp), compiled to a SPIR-V
;;;; compute module under exact IEEE controls (grvspv-compile: DenormPreserve,
;;;; SignedZeroInfNanPreserve), and verified via grvrun-wave against the NV2A
;;;; lane body across 60 special and pseudo-random float samples.

(in-package :isel)

;; *SEED* is tile.lisp's (isel, loaded first: a DEFVAR here never set it), so these samples continue its sequence
;; RND is tile.lisp's

(defparameter *specials*
  (list #x00000000 #x80000000 #x3F800000 #xBF800000 #x7F800000 #xFF800000 #x7FC00000 #x00000001 #x80400000
        #x3F000000 #x40490FDB #xC2C80000 #x4B000001 #x3EAAAAAB))

(defun sample (k kind)
  (cond ((eq kind :u32) (if (< k 6) (nth k '(0 1 #xFFFFFFFF #x80000000 31 32)) (rnd 32)))
        ((< k (length *specials*)) (nth k *specials*))
        (t (logior (ash (rnd 1) 31) (ash (+ 110 (rnd 4)) 23) (rnd 23)))))

(defun nan-p (a) (and (= (ldb (byte 8 23) a) 255) (/= (ldb (byte 23 0) a) 0)))
(defun close-p (a b) (or (= a b) (and (nan-p a) (nan-p b))))

(declaim (type u32 *nv2a-got*))
(defparameter *nv2a-got* 0)
(defun grvrun-store (binding addr val)
  (declare (type u32 binding addr val) (ignorable binding addr))
  (setq *nv2a-got* val)
  nil)

(let ((frame (make-array +gf-size+ :element-type 'u32 :initial-element 0))
      (banks (make-array 4096 :element-type 'u32 :initial-element 0))
      (ops 0) (checked 0) (uncovered nil) (failed nil))
  (setf (aref frame +gf-ctl+) 1)
  (dolist (isa '(isa.nv2a::nv2a-vpm isa.nv2a::nv2a-vpi))
    (let ((mac (if (eq isa 'isa.nv2a::nv2a-vpm) 1 0)))
      (dolist (insn (remove-if (lambda (i) (member (insn-name i) '(isa.nv2a::mnop isa.nv2a::inop)))
                               (isa-insn-list isa)))
        (let ((idx (insn-index insn)))
          (multiple-value-bind (params body srcs) (nv2a-lane-map insn)
            (if (or (null params) (= (nv2a-grv-covered-p mac idx) 0))
                (progn
                  (when (/= (nv2a-grv-op mac idx 0 0 0) +grv-none+)
                    (error "~A: expected +GRV-NONE+ for uncovered op" (insn-name insn)))
                  (push (insn-name insn) uncovered))
                (progn
                  (incf ops)
                  (grv-reset)
                  (let* ((s (grv "state0" :imm 0))
                         (sa (grv "param" :imm 0))
                         (sb (grv "param" :imm 1))
                         (sc (grv "param" :imm 2))
                         (res (nv2a-grv-op mac idx sa sb sc)))
                    (when (= res +grv-none+)
                      (error "~A: nv2a-grv-op returned +GRV-NONE+" (insn-name insn)))
                    (grv-root (grv "store" s (grv "const" :imm 0) res :imm 0)))
                  (let ((spv-n (grvspv-compile)))
                    (when (or (= spv-n 0) (/= *grvspv-why* 0))
                      (error "~A: grvspv-compile failed: why ~D kind ~D"
                             (insn-name insn) *grvspv-why* *grvspv-why-kind*))
                    (when (/= *gs-approx* 0)
                      (error "~A: unexpected approximate SPIR-V nodes (~D)"
                             (insn-name insn) *gs-approx*))
                    (when (and (not (member (insn-name insn) '(isa.nv2a::mmov isa.nv2a::imov)))
                               (/= *gs-float* 1))
                      (error "~A: expected *GS-FLOAT* 1 for float op" (insn-name insn)))
                    (format t "~(~A~): ~D nodes, ~D words, float ~D, approx ~D~%"
                            (insn-name insn) *grv-n* spv-n *gs-float* *gs-approx*))
                  (grvrun-prepare)
                  (dotimes (s 60)
                    (let* ((vals (loop for i below (length params)
                                       collect (sample (if (< s 14) (mod (+ s (* 5 i)) 14) (+ 14 s)) :f32)))
                           (want (eval `(let ,(mapcar #'list params vals) (declare (ignorable ,@params)) ,body))))
                      (dotimes (k 3) (setf (aref frame (+ +gf-param+ k)) 0))
                      (loop for v in vals for src in srcs
                            do (setf (aref frame (+ +gf-param+
                                                    (ecase (intern (symbol-name (second src)) :keyword)
                                                      (:a 0) (:b 1) (:c 2))))
                                     v))
                      (unless (= (grvrun-wave frame banks 0 0 0 0) 0)
                        (error "~A: grvrun-wave failed: why ~D" (insn-name insn) *grvrun-why*))
                      (incf checked)
                      (unless (close-p (ldb (byte 32 0) want) (ldb (byte 32 0) *nv2a-got*))
                        (pushnew (list (insn-name insn) vals want *nv2a-got*) failed :key #'first)))))))))))
  (format t "nv2a: ~D operations, ~D lowered to grv -> SPIR-V; uncovered:~{ ~(~A~)~}~%"
          (+ ops (length uncovered)) ops (reverse uncovered))
  (dolist (req '(isa.nv2a::mmov isa.nv2a::madd isa.nv2a::mmin isa.nv2a::mmax
                 isa.nv2a::imov isa.nv2a::ircp isa.nv2a::irsq))
    (when (member req uncovered)
      (error "~A: required baseline NV2A op was uncovered" req)))
  (format t "ops: ~D, ~D samples, each against the NV2A semantics~@[; differ: ~S~]~%"
          ops checked failed)
  (when failed (error "FAILED")))
