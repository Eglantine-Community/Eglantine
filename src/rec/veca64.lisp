;;;; veca64.lisp - 128-bit NEON and scalar FP values in A64 recompiled code: V registers, context transfers and pool.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Run-time code (the static subset), beside emita64.lisp: what gena64.lisp's emitters call for :v128, :f32
;;;; and :f64 operands on AArch64.
;;;;
;;;;   - AAPCS64 makes V0..V7 and V16..V31 caller-saved across C calls (24 full 128-bit NEON registers),
;;;;     leaving V8..V15 untouched so blocks save and restore zero SIMD registers in their prologue/epilogue.
;;;;     V0..V7 and V16..V23 (16 registers) serve as per-instruction temporaries, while V24..V31 (8 registers)
;;;;     (derived from the A64 description and AAPCS64's :callee-saved-bits: define-a64-vec-tables)
;;;;     plus any unused scratch above the block's peak hold hot 128-bit guest registers (flushed before any
;;;;     call or fallback via REC-VFLUSH-DIRTY and reloaded via REC-VLOAD-HOT).
;;;;   - Every instruction word comes from src/isa/a64 encodings via A64W / A64-FORM-WORD and proved glue forms
;;;;     (v128-load, gpr-to-v128, derived orr-advsimd-reg/q1 and fmov-float-gen-* tiles): zero hand-coded opcode tables.
;;;;   - Static 128-bit constants live in the block's 16-byte-aligned literal pool after the block's exit,
;;;;     loaded PC-relatively via LDR Qt, #imm19 (ldr-lit-fpsimd) and patched by REC-POOL-FLUSH.

(in-package :rec)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defconstant +rec-pool-insn+ 32 "static 128-bit constants one guest instruction's plans may read")
  (defconstant +rec-pool-insn-loads+ 96 "reads of them one guest instruction's code may hold")
  (defconstant +rec-pool-max+ 512 "the pool's values (deduplicated per block)")
  (defconstant +rec-pool-loads+ 6144 "the reads of them in a block"))

;; the V registers a block takes, from the A64 description (regmap.lisp, HOST-VECTOR-SPLIT): those the 5-bit
;; register fields name (src/isa/a64/state.lisp, DEFREACH) of which AAPCS64 keeps no bit across a call
;; (:callee-saved-bits, D8-D15), the top *REGMAP-ALIAS-MOST* of them the vector aliases
(defmacro define-a64-vec-tables ()
  (multiple-value-bind (scratch wide alias) (host-vector-split :a64)
    (declare (ignore wide))
    (unless scratch (error "veca64.lisp: no V registers for A64's blocks (is src/isa/a64 loaded?)"))
    `(progn
       (eval-when (:compile-toplevel :load-toplevel :execute)
         (defconstant +rec-nvscratch+ ,(length scratch) "A64 caller-saved NEON scratch registers")
         (defconstant +rec-nvalias-extra+ ,(length alias) "A64 caller-saved NEON registers for hot vector aliases"))
       (declaim (type (simple-array u8 (,(length scratch))) *rec-vscratch*)
                (type (simple-array u8 (,(length alias))) *rec-valias-extra*))
       (defparameter *rec-vscratch*
         (make-array ,(length scratch) :element-type '(unsigned-byte 8) :initial-contents ',scratch)
         "A64 NEON temporaries in allocation order (all caller-saved under AAPCS64)")
       (defparameter *rec-valias-extra*
         (make-array ,(length alias) :element-type '(unsigned-byte 8) :initial-contents ',alias)
         "A64 NEON registers reserved for block-hot 128-bit vector aliases (all caller-saved under AAPCS64)"))))

(define-a64-vec-tables)

;;; ---- proved A64 vector and scalar-FP glue encodings --------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *a64-gpr-to-v128-tile* nil)

  (defun a64-gpr-to-v128-tile ()
    "the proved A64 :gpr-to-v128 glue tile (FMOV Dd, Xn), cached on first macro expansion"
    (or *a64-gpr-to-v128-tile*
        (let ((p (isel:proved-glue-plan :gpr-to-v128 (isel::isel-host :a64) 64)))
          (setq *a64-gpr-to-v128-tile* (isel::a64-tile-of (second p))))))

  (defun a64-v128-load-check ()
    "verify that A64's proved :v128-load glue plan uses the LDR Qt addressing family"
    (let* ((p (isel:proved-glue-plan :v128-load (isel::isel-host :a64) 64))
           (tl (isel::a64-tile-of (second p))))
      (unless (eq (getf tl :insn) 'isa.a64::ldr-v-q-reg)
        (error "veca64: unexpected :v128-load glue insn ~S" (getf tl :insn)))
      (getf tl :insn))))

(defmacro a64-vmov-word (dst src)
  "128-bit V-register copy (ORR Vd.16B, Vn.16B, Vn.16B) from the derived orr-advsimd-reg/q1 tile"
  (a64-form-word (isel::a64-tile-of "orr-advsimd-reg/q1") dst (list src src)))

(defmacro a64-gpr-to-v128-word (dst src)
  "zero-extending 64-bit GPR -> Vd move from A64's proved :gpr-to-v128 glue plan (FMOV Dd, Xn)"
  (a64-form-word (a64-gpr-to-v128-tile) dst (list src)))

(defmacro a64-fmov-word (dir width dst src)
  "scalar FP <-> GPR bit-exact move via the derived fmov-float-gen-* tiles"
  (let ((op (ecase dir
              (:g2f (if (= width 32) "fmov-float-gen-w2s/ft0" "fmov-float-gen-x2d/ft1"))
              (:f2g (if (= width 32) "fmov-float-gen-s2w/ft0" "fmov-float-gen-d2x/ft1")))))
    (a64-form-word (isel::a64-tile-of op) dst (list src))))

(defun rec-a64-vctx (load r off)
  "128-bit load (LOAD 1) or store of V register R at [context + OFF]: scaled LDR/STR Qt, [context, #off]
   when 16-byte aligned and in imm12 range, else register-offset [context, X16]"
  (declare (type u8 load r) (type u32 off))
  (let ((c (rec-reg :context)))
    (declare (type u8 c))
    (if (and (= (logand off 15) 0) (< (ash off -4) 4096))
        (rec-a64 (if (= load 1)
                     (a64w ldr-v-q-uimm :size 0 :rt r :rn c :imm12 (ash off -4))
                     (a64w str-v-q-uimm :size 0 :rt r :rn c :imm12 (ash off -4))))
        (progn
          (rec-mov-imm +a64-ip0+ off)
          (rec-a64 (if (= load 1)
                       (a64w ldr-v-q-reg :size 0 :rt r :rn c :rm +a64-ip0+ :option 3 :s 0)
                       (a64w str-v-q-reg :size 0 :rt r :rn c :rm +a64-ip0+ :option 3 :s 0))))))
  nil)

(defun rec-a64-fctx (width load r off)
  "32-bit or 64-bit scalar FP load (LOAD 1) or store of V register R at [context + OFF]"
  (declare (type u8 width load r) (type u32 off))
  (let* ((c (rec-reg :context))
         (sz (if (= width 32) 2 3))
         (align (if (= width 32) 3 7)))
    (declare (type u8 c sz align))
    (if (and (= (logand off align) 0) (< (ash off (- sz)) 4096))
        (rec-a64 (if (= load 1)
                     (a64w ldr-v-bhsd-uimm :size sz :rt r :rn c :imm12 (ash off (- sz)))
                     (a64w str-v-bhsd-uimm :size sz :rt r :rn c :imm12 (ash off (- sz)))))
        (progn
          (rec-mov-imm +a64-ip0+ off)
          (rec-a64 (if (= load 1)
                       (a64w ldr-v-bhsd-reg :size sz :rt r :rn c :rm +a64-ip0+ :option 3 :s 0)
                       (a64w str-v-bhsd-reg :size sz :rt r :rn c :rm +a64-ip0+ :option 3 :s 0))))))
  nil)

(defun rec-a64-vmem (load r addr)
  "128-bit load (LOAD 1) or store of V register R at flat guest memory [membase, Waddr, UXTW]"
  (declare (type u8 load r addr))
  (rec-a64 (if (= load 1)
               (a64w ldr-v-q-reg :size 0 :rt r :rn (rec-reg :membase) :rm addr :option 2 :s 0)
               (a64w str-v-q-reg :size 0 :rt r :rn (rec-reg :membase) :rm addr :option 2 :s 0)))
  nil)

;;; ---- per-block vector alias allocator and literal pool state -----------------------------------------

(declaim (type u32 *rec-vfree* *rec-npool* *rec-nfix* *rec-insn-index*
               *rec-valias-slots* *rec-valias-mask* *rec-vdirty*)
         (type u8 *rec-vtemps-max* *rec-valias-n* *rec-kfree* *rec-kpinned* *rec-vrp-n*)
         (type u16 *rec-vloop-scale* *rec-vcalls* *rec-vuclobs*)
         (type (simple-array u8 (128)) *rec-vuses* *rec-vfirst* *rec-valias* *rec-valias-slot*)
         (type (simple-array u16 (128)) *rec-vreads* *rec-vwrites*)
         (type (simple-array u8 (64)) *rec-vrp-gpr*)
         (type (simple-array u8 (32)) *rec-valias-gpr* *rec-valias-xmm*)
         (type (simple-array u64 (1024)) *rec-pool*)
         (type (simple-array u32 (12288)) *rec-pool-fix*))
(defparameter *rec-vfree* 0 "bitmask of free *rec-vscratch* indices for the current instruction")
(defparameter *rec-kfree* #xFE "unused on A64; kept for gen.lisp compatibility")
(defparameter *rec-kpinned* 0 "unused on A64; kept for gen.lisp compatibility")
(defparameter *rec-vtemps-max* 0 "peak V-register scratch count for the current block")
(defparameter *rec-vuses* (make-array 128 :element-type '(unsigned-byte 8) :initial-element 0)
  "guest 128-bit GPR -> uses by the block's native instructions")
(defparameter *rec-vfirst* (make-array 128 :element-type '(unsigned-byte 8) :initial-element 0)
  "guest 128-bit GPR -> first native access in pass 1: 0 unseen, 1 read first, 2 unconditionally written first")
(defparameter *rec-vreads* (make-array 128 :element-type '(unsigned-byte 16) :initial-element 0)
  "guest 128-bit GPR -> weighted pass-1 read count for RP-RT-CHOOSE")
(defparameter *rec-vwrites* (make-array 128 :element-type '(unsigned-byte 16) :initial-element 0)
  "guest 128-bit GPR -> weighted pass-1 write count for RP-RT-CHOOSE")
(defparameter *rec-vloop-scale* 1 "execution weight multiplier for pass-1 vector counts (RP-WT-LOOP-SCALE)")
(defparameter *rec-vcalls* 0 "weighted call/fallback barriers seen in this block")
(defparameter *rec-vuclobs* 0 "weighted upper-lane-zeroing barriers seen in this block")
(defparameter *rec-vrp-gpr* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0)
  "active placement slot -> guest 128-bit GPR")
(defparameter *rec-vrp-n* 0 "active guest 128-bit GPRs packed for RP-RT-CHOOSE")
(defparameter *rec-valias* (make-array 128 :element-type '(unsigned-byte 8) :initial-element 255)
  "guest 128-bit GPR -> its host V-register alias in this block, or 255")
(defparameter *rec-valias-slot* (make-array 128 :element-type '(unsigned-byte 8) :initial-element 0)
  "guest 128-bit GPR -> its slot index in *rec-valias-gpr* / *rec-vdirty*")
(defparameter *rec-valias-gpr* (make-array 32 :element-type '(unsigned-byte 8) :initial-element 0)
  "active vector alias slot -> guest 128-bit GPR")
(defparameter *rec-valias-xmm* (make-array 32 :element-type '(unsigned-byte 8) :initial-element 0)
  "active vector alias slot -> host V register")
(defparameter *rec-valias-n* 0 "active vector aliases in this block")
(defparameter *rec-valias-slots* 0 "bitmask of *rec-vscratch* indices reserved for vector aliases")
(defparameter *rec-valias-mask* 0 "bitmask of host V register numbers reserved for vector aliases")
(defparameter *rec-vdirty* 0 "bitmask of active vector alias slots written since last flush")
(defparameter *rec-pool* (make-array 1024 :element-type '(unsigned-byte 64) :initial-element 0)
  "the block's 128-bit literal constants: low u64, high u64")
(defparameter *rec-npool* 0)
(defparameter *rec-pool-fix* (make-array 12288 :element-type '(unsigned-byte 32) :initial-element 0)
  "each literal load: word offset in *rec-code*, and pool constant index")
(defparameter *rec-nfix* 0)
(defparameter *rec-insn-index* 0 "index of the instruction being translated in its block")

(defun rec-vbegin-block ()
  "reset per-block 128-bit register use counts and V-register scratch peak"
  (setq *rec-vtemps-max* 0 *rec-vcalls* 0 *rec-vuclobs* 0 *rec-vloop-scale* 1 *rec-vrp-n* 0)
  (when (= *rec-gpr-bytes* 16)
    (dotimes (g (min *rec-vgprs* 128))
      (setf (aref *rec-vuses* g) 0
            (aref *rec-vfirst* g) 0
            (aref *rec-vreads* g) 0
            (aref *rec-vwrites* g) 0)))
  nil)

(defun rec-vcount (g)
  "record a use of 128-bit guest GPR G during pass 1"
  (declare (type u8 g))
  (when (and (= *rec-counting* 1) (< g 128) (< (aref *rec-vuses* g) 255))
    (setf (aref *rec-vuses* g) (+ (aref *rec-vuses* g) 1)))
  nil)

(defun rec-vread (g)
  "record a read of 128-bit guest GPR G during pass 1"
  (declare (type u8 g))
  (when (and (= *rec-counting* 1) (< g 128))
    (setf (aref *rec-vreads* g) (rp-wt-add-sat (aref *rec-vreads* g) *rec-vloop-scale*))
    (when (= (aref *rec-vfirst* g) 0)
      (setf (aref *rec-vfirst* g) 1)))
  nil)

(defun rec-vwrite (g)
  "record an unconditional full write of 128-bit guest GPR G during pass 1"
  (declare (type u8 g))
  (when (and (= *rec-counting* 1) (< g 128))
    (setf (aref *rec-vwrites* g) (rp-wt-add-sat (aref *rec-vwrites* g) *rec-vloop-scale*))
    (when (= (aref *rec-vfirst* g) 0)
      (setf (aref *rec-vfirst* g) 2)))
  nil)

(defun rec-vweights-to-rp (read-role write-role call-role uclob-role)
  "Pack pass-1 weighted vector counts into RP-WT-* and emit them into RP-RT-CHOOSE."
  (declare (type u8 read-role write-role call-role uclob-role))
  (let ((ng (min *rec-vgprs* 128)) (n 0))
    (declare (type u8 ng n))
    (dotimes (g ng)
      (when (and (< n +rp-max-regs+)
                 (or (> (aref *rec-vreads* g) 0) (> (aref *rec-vwrites* g) 0)))
        (setf (aref *rec-vrp-gpr* n) g)
        (setq n (+ n 1))))
    (setq *rec-vrp-n* n)
    (rp-wt-begin n *rec-vloop-scale*)
    (let ((live 0))
      (declare (type u64 live))
      (dotimes (i n)
        (let ((g (aref *rec-vrp-gpr* i)))
          (declare (type u8 g))
          (setq live (logior live (ash 1 i)))
          (rp-wt-read i (aref *rec-vreads* g))
          (rp-wt-write i (aref *rec-vwrites* g))))
      (when (> *rec-vcalls* 0) (rp-wt-call live *rec-vcalls*))
      (when (> *rec-vuclobs* 0) (rp-wt-upper-clobber live *rec-vuclobs*)))
    (rp-wt-emit-to-chooser read-role write-role call-role uclob-role)
    n))

(defun rec-need-vtemps (n)
  "an instruction of the block may take N V-register temporaries at once"
  (declare (type u8 n))
  (when (and (= *rec-counting* 1) (> n *rec-vtemps-max*)) (setq *rec-vtemps-max* (min n +rec-nvscratch+)))
  nil)

(defun rec-choose-vhot ()
  "assign extra V aliases (V24..V31) plus scratch above *rec-vtemps-max* to the hottest 128-bit guest GPRs"
  (dotimes (k *rec-valias-n*)
    (setf (aref *rec-valias* (aref *rec-valias-gpr* k)) +no-reg+))
  (setq *rec-valias-n* 0 *rec-valias-slots* 0 *rec-valias-mask* 0 *rec-vdirty* 0)
  (when (= *rec-gpr-bytes* 16)
    (let* ((savail (if (< *rec-vtemps-max* +rec-nvscratch+) (- +rec-nvscratch+ *rec-vtemps-max*) 0))
           (avail (min 32 (+ +rec-nvalias-extra+ savail)))
           (ng (min *rec-vgprs* 128)))
      (declare (type u8 savail avail ng))
      (dotimes (k avail)
        (let ((best ng) (most 1))
          (dotimes (g ng)
            (when (and (> (aref *rec-vuses* g) most) (= (aref *rec-valias* g) +no-reg+))
              (setq best g most (aref *rec-vuses* g))))
          (when (< best ng)
            (let* ((extra (< k +rec-nvalias-extra+))
                   (idx (if extra k (- (- +rec-nvscratch+ 1) (- k +rec-nvalias-extra+))))
                   (vreg (if extra (aref *rec-valias-extra* idx) (aref *rec-vscratch* idx))))
              (declare (type u8 idx vreg))
              (setf (aref *rec-valias* best) vreg
                    (aref *rec-valias-slot* best) *rec-valias-n*
                    (aref *rec-valias-gpr* *rec-valias-n*) best
                    (aref *rec-valias-xmm* *rec-valias-n*) vreg)
              (unless extra
                (setq *rec-valias-slots* (logior *rec-valias-slots* (ash 1 idx))))
              (setq *rec-valias-mask* (logior *rec-valias-mask* (ash 1 vreg))
                    *rec-valias-n* (+ *rec-valias-n* 1))))))))
  nil)

(defun rec-vload-hot ()
  "load active 128-bit vector aliases from the guest state"
  (dotimes (k *rec-valias-n*)
    (rec-a64-vctx 1 (aref *rec-valias-xmm* k) (rec-gpr-off (aref *rec-valias-gpr* k))))
  (setq *rec-vdirty* 0)
  nil)

(defun rec-vload-entry ()
  "load active 128-bit vector aliases at block entry, skipping aliases killed before any read"
  (dotimes (k *rec-valias-n*)
    (let ((g (aref *rec-valias-gpr* k)))
      (unless (= (aref *rec-vfirst* g) 2)
        (rec-a64-vctx 1 (aref *rec-valias-xmm* k) (rec-gpr-off g)))))
  (setq *rec-vdirty* 0)
  nil)

(defun rec-vflush-dirty ()
  "store dirty 128-bit vector aliases back to the guest state"
  (dotimes (k *rec-valias-n*)
    (when (logbitp k *rec-vdirty*)
      (rec-a64-vctx 0 (aref *rec-valias-xmm* k) (rec-gpr-off (aref *rec-valias-gpr* k)))))
  (setq *rec-vdirty* 0)
  nil)

(defun rec-vtemp-p (r)
  (declare (type u8 r))
  (and (< r 32) (not (logbitp r *rec-valias-mask*))))

(defun rec-vec-want (g)
  (declare (type u8 g))
  (if (< g 128) (aref *rec-valias* g) +no-reg+))

(defun rec-vtemp ()
  "allocate a caller-saved A64 V-register temporary for the current guest instruction"
  (let ((i 0))
    (declare (type u8 i))
    (loop (when (or (logbitp i *rec-vfree*) (>= i +rec-nvscratch+)) (return)) (setq i (+ i 1)))
    (when (>= i +rec-nvscratch+) (rec-scratch-exhausted 1))
    (setq *rec-vfree* (logand *rec-vfree* (lognot (ash 1 i))))
    (aref *rec-vscratch* i)))

(defun rec-vtemp-free (r keep)
  "release V-register temporary R unless it is KEEP, pinned, or a block alias"
  (declare (type u8 r keep))
  (when (and (/= r keep) (not (rec-vpinned-p r)) (rec-vtemp-p r))
    (dotimes (i +rec-nvscratch+)
      (when (and (= (aref *rec-vscratch* i) r) (not (logbitp i *rec-valias-slots*)))
        (setq *rec-vfree* (logior *rec-vfree* (ash 1 i))))))
  nil)

(defun rec-vpin (r)
  (declare (type u8 r))
  (when (< r 32) (setq *rec-vpinned* (logior *rec-vpinned* (ash 1 r))))
  nil)

(defun rec-vunpin (r)
  (declare (type u8 r))
  (when (< r 32) (setq *rec-vpinned* (logand *rec-vpinned* (lognot (ash 1 r)))))
  nil)

(defun rec-vpinned-p (r)
  (declare (type u8 r))
  (and (< r 32) (logbitp r *rec-vpinned*)))

(defun rec-vmov (dst src)
  "128-bit V-register copy Vdst = Vsrc via ORR Vd.16B, Vn.16B, Vn.16B"
  (declare (type u8 dst src))
  (unless (= dst src)
    (rec-a64 (a64-vmov-word dst src)))
  nil)

(defun rec-g2v (dst src)
  "zero-extending 64-bit GPR -> V-register move via proved :gpr-to-v128 glue (FMOV Dd, Xn)"
  (declare (type u8 dst src))
  (rec-a64 (a64-gpr-to-v128-word dst src))
  nil)

(defun rec-g2f (width dst src)
  "GPR -> scalar FP V-register bit-exact move (FMOV Sd, Wn / FMOV Dd, Xn)"
  (declare (type u8 width dst src))
  (rec-a64 (if (= width 32) (a64-fmov-word :g2f 32 dst src) (a64-fmov-word :g2f 64 dst src)))
  nil)

(defun rec-f2g (width dst src)
  "scalar FP V-register -> GPR bit-exact move (FMOV Wd, Sn / FMOV Xd, Dn)"
  (declare (type u8 width dst src))
  (rec-a64 (if (= width 32) (a64-fmov-word :f2g 32 dst src) (a64-fmov-word :f2g 64 dst src)))
  nil)

(defun rec-vstate-in (off)
  "a V temporary loaded with the 128 bits of state at OFF"
  (declare (type u32 off))
  (let ((r (rec-vtemp)))
    (rec-a64-vctx 1 r off)
    r))

(defun rec-vstate-out (off r)
  "store 128-bit V register R to state at OFF"
  (declare (type u32 off) (type u8 r))
  (rec-a64-vctx 0 r off)
  nil)

(defun rec-fstate-in (off width)
  "a V temporary loaded with the WIDTH-bit (32 or 64) scalar FP value at [context + OFF]"
  (declare (type u32 off) (type u8 width))
  (let ((r (rec-vtemp)))
    (rec-a64-fctx width 1 r off)
    r))

(defun rec-fconst-in (width v)
  "a V temporary loaded with the WIDTH-bit (32 or 64) scalar FP constant bit pattern V"
  (declare (type u8 width) (type u64 v))
  (let ((r (rec-vtemp)))
    (rec-mov-imm +a64-ip0+ (if (= width 32) (ldb (byte 32 0) v) v))
    (rec-a64 (if (= width 32)
                 (a64-fmov-word :g2f 32 r +a64-ip0+)
                 (a64-fmov-word :g2f 64 r +a64-ip0+)))
    r))

(defun rec-vec-in (g)
  "a V register holding 128-bit guest GPR G: its alias, or a temporary loaded from state"
  (declare (type u8 g))
  (let ((a (if (< g 128) (aref *rec-valias* g) +no-reg+)))
    (declare (type u8 a))
    (if (/= a +no-reg+) a (rec-vstate-in (rec-gpr-off g)))))

(defun rec-vec-out (g r)
  "128-bit guest GPR G = V register R"
  (declare (type u8 g r))
  (let ((a (if (< g 128) (aref *rec-valias* g) +no-reg+)))
    (declare (type u8 a))
    (if (/= a +no-reg+)
        (progn (rec-vmov a r)
               (setq *rec-vdirty* (logior *rec-vdirty* (ash 1 (aref *rec-valias-slot* g)))))
        (rec-vstate-out (rec-gpr-off g) r)))
  nil)

(defun rec-vdest (want rwin o1 o2)
  "the V register a form writes its result to: WANT preferred when safe, else free temporary RWIN, else fresh V temp"
  (declare (type u8 want rwin o1 o2))
  (let ((r (cond ((and (/= want +no-reg+)
                       (or (= rwin +no-reg+) (= rwin want) (and (/= o1 want) (/= o2 want))))
                  want)
                 ((and (/= rwin +no-reg+) (rec-vtemp-p rwin) (not (rec-vpinned-p rwin)) (/= rwin o1) (/= rwin o2)) rwin)
                 (t (rec-vtemp)))))
    (when (/= rwin +no-reg+) (rec-vmov r rwin))
    r))

;;; ---- PC-relative 128-bit literal pool (LDR Qt, #imm19) -----------------------------------------------

(defun rec-pool-full ()
  (host-write-string "rec: the block's constant pool is full: ")
  (host-write-udec *rec-npool*) (host-write-string " values of ")
  (host-write-udec +rec-pool-max+) (host-write-string " and ")
  (host-write-udec *rec-nfix*) (host-write-string " reads of ")
  (host-write-udec +rec-pool-loads+)
  (host-newline)
  (setf (aref *rec-pool* (+ (* 2 +rec-pool-max+) *rec-npool*)) 0)
  nil)

(defun rec-pool-read (hi lo)
  "record the LDR Qt, #imm19 word just emitted (at *rec-pos* - 4) to be patched to HI:LO by REC-POOL-FLUSH"
  (declare (type u64 hi lo))
  (let ((k 0))
    (declare (type u32 k))
    (loop
      (when (or (>= k *rec-npool*)
                (and (= (aref *rec-pool* (* 2 k)) lo) (= (aref *rec-pool* (+ (* 2 k) 1)) hi)))
        (return))
      (setq k (+ k 1)))
    (when (or (and (= k *rec-npool*) (>= k +rec-pool-max+)) (>= *rec-nfix* +rec-pool-loads+))
      (rec-pool-full))
    (when (= k *rec-npool*)
      (setf (aref *rec-pool* (* 2 k)) lo
            (aref *rec-pool* (+ (* 2 k) 1)) hi)
      (setq *rec-npool* (+ *rec-npool* 1)))
    (setf (aref *rec-pool-fix* (* 2 *rec-nfix*)) (- *rec-pos* 4)
          (aref *rec-pool-fix* (+ (* 2 *rec-nfix*) 1)) k)
    (setq *rec-nfix* (+ *rec-nfix* 1))
    nil))

(defun rec-vconst-in (hi lo)
  "a V temporary loaded with the 128-bit literal constant HI:LO via PC-relative LDR Qt, #imm19"
  (declare (type u64 hi lo))
  (let ((r (rec-vtemp)))
    (rec-a64 (a64w ldr-lit-fpsimd :opc 2 :rt r :imm19 0))
    (rec-pool-read hi lo)
    r))

(defun rec-pool-flush ()
  "append the block's 16-byte-aligned 128-bit literal pool after its exit and patch every LDR Qt, #imm19"
  (when (> *rec-nfix* 0)
    (loop
      (when (= (logand *rec-pos* 15) 0) (return))
      (rec-a64 (a64w hint :crm 0 :op2 0)))
    (let ((base *rec-pos*))
      (declare (type u32 base))
      (dotimes (k (* 2 *rec-npool*))
        (dotimes (b 8)
          (setf (aref *rec-code* (+ base (* 8 k) b)) (ldb (byte 8 (* 8 b)) (aref *rec-pool* k)))))
      (setq *rec-pos* (+ base (* 16 *rec-npool*)))
      (dotimes (f *rec-nfix*)
        (let* ((at (aref *rec-pool-fix* (* 2 f)))
               (target (+ base (* 16 (aref *rec-pool-fix* (+ (* 2 f) 1)))))
               (d (ash (wrap 21 (- target at)) -2))
               (w (logior (aref *rec-code* at) (ash (aref *rec-code* (+ at 1)) 8)
                          (ash (aref *rec-code* (+ at 2)) 16) (ash (aref *rec-code* (+ at 3)) 24))))
          (declare (type u32 at target) (type u64 d w))
          (setq w (logior (logand w #xFF00001F) (ash (logand d #x7FFFF) 5)))
          (dotimes (b 4)
            (setf (aref *rec-code* (+ at b)) (ldb (byte 8 (* 8 b)) w)))))))
  (setq *rec-npool* 0 *rec-nfix* 0)
  nil)

;;; ---- spill area helpers ------------------------------------------------------------------------------

(defun rec-spill-off (slot)
  (declare (type u32 slot))
  (+ *rec-spill-base* (* 16 slot)))

(defun rec-spill-out (slot kind r)
  (declare (type u32 slot) (type u8 kind r))
  (if (= kind 1)
      (rec-vstate-out (rec-spill-off slot) r)
      (rec-a64-ctx 8 0 r (rec-spill-off slot)))
  nil)

(defun rec-spill-in (slot kind)
  (declare (type u32 slot) (type u8 kind))
  (if (= kind 1)
      (rec-vstate-in (rec-spill-off slot))
      (let ((r (rec-temp)))
        (declare (type u8 r))
        (rec-a64-ctx 8 1 r (rec-spill-off slot))
        r)))

(defun rec-spill-const (slot hi lo)
  (declare (type u32 slot) (type u64 hi lo))
  (let ((r (rec-vconst-in hi lo)))
    (declare (type u8 r))
    (rec-vstate-out (rec-spill-off slot) r)
    (rec-vtemp-free r +no-reg+))
  nil)
