;;;; guest-rdna.lisp - RDNA (gfx10) guest decoder, descriptor fields, SDWA, NGG, and scalar-walk semantics for core:grv.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; RDNA (gfx10, src/isa/rdna, the PS5's shader ISA) as amdgrv.lisp reads an
;;;; instruction where it differs from GCN ([RDNA1ISA] chapter 13, [RDNA2ISA],
;;;; Mesa's gfx10-rsrc.json [MESARSRC]).

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *guest-rdna-loaded* t)
  (defparameter *rdna-amd-families*
    '(sop2 sopk sop1 sopc sopp smem vop2 vop1 vopc vop3a vop3b vintrp exp mubuf mtbuf mimg ds))
  (defun rdna-grv-sem-ops (fmts)
    "(index name width body) of every RDNA opcode with semantics in a family of FMTS (lower-case strings)"
    (loop for e in (isa.rdna::rdna-encodings) for i from 0
          for sem = (isa.rdna:find-rdna-sem (first e))
          when (and sem (member (string-downcase (string (second e))) fmts :test #'string=))
            collect (list i (first e) (isa.rdna::rdnas-width sem) (isa.rdna::rdnas-body sem))))
  (defun rdna-grv-mentions (form name)
    (cond ((symbolp form) (string= (symbol-name form) name))
          ((consp form) (or (rdna-grv-mentions (car form) name) (rdna-grv-mentions (cdr form) name)))
          (t nil))))

(defmacro rdna-gfmt (name)
  (or (position (if (string= (symbol-name name) "SMRD") "SMEM" (symbol-name name)) *rdna-amd-families*
                :key #'symbol-name :test #'string=)
      (error "no AMD family ~A" name)))

(defmacro define-rdna-afmt ()
  (let ((b (loop for e in (isa.rdna::rdna-encodings) for i from 0
                 when (or (string-equal (string (second e)) "vop3b")
                          (and (string-equal (string (second e)) "vop2") (search "_CO_CI_" (string-upcase (string (first e))))))
                   collect i)))
    `(progn
       (defun rdna-vop3b-p (op)
         "1 when the VOP3 form of opcode index OP is VOP3B (an SDST of carries)"
         (declare (type s32 op))
         (case op (,b 1) (otherwise 0)))
       (defun rdna-afmt (lo hi)
         "the shared family (GFMT) of the RDNA instruction LO HI, 255 for none"
         (declare (type u32 lo hi))
         (let ((f (case (isa.rdna::rdna-format-of lo)
                    ,@(loop for f in *rdna-amd-families* for i from 0
                            for r = (and (find (symbol-name f) (isa.rdna::rdna-formats) :key #'first :test #'string-equal)
                                         (isa.rdna::rdna-format-index (symbol-name f)))
                            when r collect `(,r ,i))
                    (otherwise 255))))
           (declare (type u32 f))
           (if (and (= f (rdna-gfmt vop3a)) (= (rdna-vop3b-p (isa.rdna:rdna-decode lo hi)) 1)) (rdna-gfmt vop3b) f))))))
(define-rdna-afmt)

(defun rdna-tail-word (at lo hi)
  "the dword after the family's own of the instruction at AT (LO HI): its literal, SDWA's or DPP's word; 0 for none"
  (declare (type u32 at lo hi))
  (let ((n (isa.rdna:rdna-insn-dwords lo hi)) (b (isa.rdna::rdna-format-dwords (isa.rdna::rdna-format-of lo))))
    (declare (type u32 n b))
    (if (> n b) (mem-read 32 (+ at (* 4 (- n 1))) :le) 0)))

;; SMEM [RDNA1ISA] 13.2.1
(defmacro rdna-smem-op (lo) `(ldb (byte 8 18) ,lo))
(defmacro rdna-smem-base (lo) `(* 2 (ldb (byte 6 0) ,lo)))
(defmacro rdna-smem-dst (lo) `(ldb (byte 7 6) ,lo))
(defun rdna-smem-offset (hi sgpr)
  "the byte offset of the SMEM whose second dword is HI: OFFSET plus the SGPR SOFFSET (SGPR_NULL none)"
  (declare (type u32 hi) (type (simple-array (unsigned-byte 32) (128)) sgpr))
  (let ((so (ldb (byte 7 25) hi)))
    (wrap 32 (+ (sext 21 (ldb (byte 21 0) hi)) (if (= so 125) 0 (aref sgpr so))))))

;; VOP3 [RDNA1ISA] 13.3.4
(defmacro rdna-vop3-op (lo) `(ldb (byte 10 16) ,lo))
(defmacro rdna-vop3-clamp (lo) `(ldb (byte 1 15) ,lo))

;; MTBUF [RDNA1ISA] 13.6.1: OP [18:16] and HI OP_HI [21], FORMAT [25:19]
(defmacro rdna-mtbuf-op (lo hi) `(logior (ldb (byte 3 16) ,lo) (ash (ldb (byte 1 21) ,hi) 3)))
(defmacro rdna-mtbuf-fmt (lo) `(rdna-buf-fmt (ldb (byte 7 19) ,lo)))
(defmacro rdna-vsharp-fmt (v3) `(rdna-buf-fmt (ldb (byte 7 12) ,v3)))

;; GCN's buffer pair (DATA_FORMAT [3:0], NUM_FORMAT [6:4]) of a FORMAT (src/isa/rdna/desc.lisp)
(defmacro rdna-buf-fmt (f)
  `(let ((d (isa.rdna:rdna-desc-format ,f)))
     (logior (ldb (byte 4 0) d) (ash (ldb (byte 3 8) d) 4))))

(defun rdna-tsharp-size (sgpr r i)
  "the T# in SGPRs R..R+7's level 0 size I (0 width, 1 height, 2 depth or slices, 3 levels)"
  (declare (type (simple-array (unsigned-byte 32) (128)) sgpr) (type u32 r i))
  (let ((t1 (aref sgpr (+ r 1))) (t2 (aref sgpr (+ r 2))) (t3 (aref sgpr (+ r 3))) (t4 (aref sgpr (+ r 4))))
    (declare (type u32 t1 t2 t3 t4))
    (let ((ty (ldb (byte 4 28) t3)))
      (case i
        (0 (+ 1 (logior (ldb (byte 2 30) t1) (ash (ldb (byte 12 0) t2) 2))))
        (1 (if (or (= ty 8) (= ty 12)) 1 (+ 1 (ldb (byte 14 14) t2))))
        (2 (if (or (= ty 10) (= ty 12) (= ty 13))
               (+ 1 (- (ldb (byte 13 0) t4) (if (= ty 10) 0 (min (ldb (byte 13 0) t4) (ldb (byte 13 16) t4)))))
               1))
        (otherwise (+ 1 (- (ldb (byte 4 16) t3) (min (ldb (byte 4 16) t3) (ldb (byte 4 12) t3)))))))))

;;; ---- SDWA ------------------------------------------------------------------------------------------

(defun rdna-sdwa-p (f lo)
  "1 when the instruction (family F, first dword LO) is VOP1/VOP2/VOPC with SDWA's word"
  (declare (type u32 f lo))
  (if (and (or (= f (rdna-gfmt vop1)) (= f (rdna-gfmt vop2)) (= f (rdna-gfmt vopc))) (= (ldb (byte 9 0) lo) isa.rdna:+src-sdwa+)) 1 0))

(defun rdna-dpp-p (f lo)
  "1 when the instruction is VOP1/VOP2/VOPC with a DPP word (not translated)"
  (declare (type u32 f lo))
  (let ((s (ldb (byte 9 0) lo)))
    (if (and (or (= f (rdna-gfmt vop1)) (= f (rdna-gfmt vop2)) (= f (rdna-gfmt vopc)))
             (or (= s isa.rdna:+src-dpp16+) (= s isa.rdna:+src-dpp8+) (= s isa.rdna:+src-dpp8fi+)))
        1 0)))

(defun rdna-sdwa-src (f lo sd i)
  "source I's operand number (9 bits, 256 + a VGPR) of the instruction whose SDWA word is SD, #xFFFF for none"
  (declare (type u32 f lo sd i))
  (cond ((= (rdna-sdwa-p f lo) 0) #xFFFF)
        ((= i 0) (if (logbitp 23 sd) (ldb (byte 8 0) sd) (+ 256 (ldb (byte 8 0) sd))))
        ((= i 1) (if (logbitp 31 sd) (ldb (byte 8 9) lo) (+ 256 (ldb (byte 8 9) lo))))
        (t #xFFFF)))

(defun rdna-sdwa-mods (f lo sd i)
  "source I's modifiers in SDWA's word SD: 1 ABS, 2 NEG; #xFFFF without SDWA"
  (declare (type u32 f lo sd i))
  (cond ((= (rdna-sdwa-p f lo) 0) #xFFFF)
        ((= i 0) (logior (ldb (byte 1 21) sd) (ash (ldb (byte 1 20) sd) 1)))
        (t (logior (ldb (byte 1 29) sd) (ash (ldb (byte 1 28) sd) 1)))))

(defun rdna-sdwa-sdst (f lo sd)
  "VOPC's destination pair with SDWA (SDST with SD, else VCC, 106); #xFFFF without SDWA"
  (declare (type u32 f lo sd))
  (if (= (rdna-sdwa-p f lo) 0) #xFFFF (if (logbitp 15 sd) (ldb (byte 7 8) sd) 106)))

(defun rdna-sdwa-ok (f lo sd)
  "1 when the SDWA word SD selects whole dwords only, or there is none"
  (declare (type u32 f lo sd))
  (cond ((= (rdna-sdwa-p f lo) 0) 1)
        ((or (/= (ldb (byte 3 16) sd) 6) (logbitp 19 sd)) 0)
        ((and (/= f (rdna-gfmt vop1)) (or (/= (ldb (byte 3 24) sd) 6) (logbitp 27 sd))) 0)
        ((and (/= f (rdna-gfmt vopc)) (or (/= (ldb (byte 3 8) sd) 6) (/= (ldb (byte 3 13) sd) 0))) 0)
        (t 1)))

;;; ---- walk helpers and NGG start --------------------------------------------------------------------

(defun rdna-valu-sdst (f lo tail)
  "the SGPR (pair) the vector instruction F LO writes, 255 for none"
  (declare (type u32 f lo tail))
  (cond ((= f (rdna-gfmt vopc)) (if (= (rdna-sdwa-p f lo) 1) (rdna-sdwa-sdst f lo tail) 106))
        ((= f (rdna-gfmt vop2)) (let ((o (ldb (byte 6 25) lo))) (if (and (>= o 40) (<= o 42)) 106 255)))
        ((= f (rdna-gfmt vop1)) (if (= (ldb (byte 8 9) lo) 2) (ldb (byte 8 17) lo) 255))
        ((= f (rdna-gfmt vop3b)) (ldb (byte 7 8) lo))
        ((= f (rdna-gfmt vop3a)) (let ((o (rdna-vop3-op lo))) (if (or (< o 256) (= o 864) (= o #x182)) (ldb (byte 8 0) lo) 255)))
        (t 255)))

(defmacro define-rdna-salu-info ()
  (let ((cases nil))
    (dolist (o (rdna-grv-sem-ops '("sop2" "sop1" "sopk" "sopc")))
      (destructuring-bind (i name width body) o
        (declare (ignore name))
        (when (isa.rdna::rdna-alu-sem-p body)
          (push `(,i ,(logior 1 (if (= width 64) 2 0) (if (rdna-grv-mentions body "RDNA-SET-SCC") 4 0)
                              (if (rdna-grv-mentions body "RDNA-SCC") 8 0) (if (rdna-grv-mentions body "RDNA-EXEC") 16 0)
                              (if (rdna-grv-mentions body "RDNA-SET-EXEC") 32 0) (if (rdna-grv-mentions body "RDNA-VCC") 64 0)))
                cases))))
    `(defun rdna-salu-info (op)
       "the scalar opcode index OP's semantics bitmask: 1 has sem, 2 64-bit, 4 writes SCC, 8 reads SCC, 16 reads EXEC, 32 writes EXEC, 64 reads VCC"
       (declare (type s32 op))
       (case op ,@(nreverse cases) (otherwise 0)))))
(define-rdna-salu-info)

(defun rdna-ngg-walk-start (sgpr nuser)
  "the NGG vertex stage's SGPRs before the walk: NUSER user SGPRs move to s8 on, s3 merged wave info"
  (declare (type (simple-array (unsigned-byte 32) (128)) sgpr) (type u32 nuser))
  (let ((i nuser))
    (declare (type u32 i))
    (loop while (> i 0) do (setq i (- i 1)) (setf (aref sgpr (+ 8 i)) (aref sgpr i))))
  (dotimes (i 8) (setf (aref sgpr i) 0))
  (setf (aref sgpr 2) (ash 64 12) (aref sgpr 3) (logior 64 (ash 64 8) (ash 1 28)))
  nil)

(defmacro rdna-ngg-start (x index nuser)
  `(progn
     (dotimes (i ,nuser) (ag-write-sgpr ,x (+ 8 i) (ag-table ,x i)))
     (ag-write-sgpr ,x 2 (ag-c (ash 64 12)))
     (ag-write-sgpr ,x 3 (ag-c (logior 64 (ash 64 8) (ash 1 28))))
     (ag-write-sgpr ,x 126 (ag-c 1))
     (ag-write-vgpr ,x 5 ,index)
     (ag-write-vgpr ,x 8 (ag-c 0))
     nil))

(defmacro define-rdna-walk-salu ()
  (let ((branches nil))
    (dolist (o (rdna-grv-sem-ops '("sop2" "sop1" "sopk" "sopc")))
      (destructuring-bind (index name width sem-body) o
        (declare (ignore name))
        (when (isa.rdna::rdna-alu-sem-p sem-body)
          (let ((wide (= width 64)) (body (gw-bound-shifts sem-body)))
            (push `(,index
                    (let ((nd ,(if wide '(logior d (ash dh 32)) 'd)) (nscc scc) (nexec ex))
                      (declare (type u64 nd nexec) (type u32 nscc))
                      (macrolet ((isa.rdna::rdna-s (i) (if (= i 0) ',(if wide '(logior s0 (ash s0h 32)) 's0)
                                                           ',(if wide '(logior s1 (ash s1h 32)) 's1)))
                                 (isa.rdna::rdna-scc () 'scc)
                                 (isa.rdna::rdna-exec () 'ex)
                                 (isa.rdna::rdna-vcc () '(logand (aref (gw-sgpr w) 106) 1))
                                 (isa.rdna::rdna-simm16 () '(ldb (byte 16 0) lo))
                                 (isa.rdna::rdna-k () 0)
                                 (isa.rdna::rdna-lane (v) v)
                                 (isa.rdna::rdna-d (&optional (v nil vp)) (if vp `(setq nd ,v) ',(if wide '(logior d (ash dh 32)) 'd)))
                                 (isa.rdna::rdna-set-scc (v) `(setq nscc ,v))
                                 (isa.rdna::rdna-set-vcc (v) `(progn ,v nil))
                                 (isa.rdna::rdna-set-exec (v) `(setq nexec ,v)))
                        ,@body)
                      (unless (= nexec ex)
                        (setf (aref (gw-sgpr w) 126) (ldb (byte 32 0) nexec) (aref (gw-sgpr w) 127) (ldb (byte 32 32) nexec)))
                      (when (has-d)
                        (gw-set w dst (ldb (byte 32 0) nd))
                        ,@(when wide '((gw-set w (+ dst 1) (ldb (byte 32 32) nd)))))
                      (setf (gw-scc w) nscc)))
                  branches)))))
    `(defun gw-salu-rdna (w op lo s0 s1 s0h s1h dst d dh)
       "run RDNA's scalar opcode OP (index) -> 1, or 0 when it has no semantics"
       (declare (type gcn-walk w) (type s32 op) (type u32 lo s0 s1 s0h s1h dst d dh)
                (ignorable lo s0 s1 s0h s1h d dh))
       (let ((scc (gw-scc w)) (ex (logior (aref (gw-sgpr w) 126) (ash (aref (gw-sgpr w) 127) 32))))
         (declare (type u32 scc) (type u64 ex) (ignorable scc ex))
         (macrolet ((has-d () '(< dst 128)))
           (case op
             ,@(nreverse branches)
             (otherwise (return-from gw-salu-rdna 0)))))
       1)))

(defun rdna-decode* (lo hi) (declare (type u32 lo hi)) (isa.rdna:rdna-decode lo hi))
(defun rdna-dwords* (lo hi) (declare (type u32 lo hi)) (isa.rdna:rdna-insn-dwords lo hi))
