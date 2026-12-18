;;;; emita64.lisp - writing a block's A64 code: the host layer of the recompiler on AArch64.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The A64 host supplies the forms for the scalar protocol in emit.lisp. Each word is an
;;;; encoding of src/isa/a64 with its fields filled (A64W: the encoding's fixed bits and each field put at its
;;;; place, worked out when the emitter is compiled), so no form is written twice.
;;;;
;;;; A block is a function uint32_t block(state *cpu, uint8_t *mem), AAPCS64:
;;;;
;;;;   exit:   ldp x27, x28, [sp, #80] ... ldp x29, x30, [sp], #112; ret    <- early exits branch here
;;;;   entry:  stp x29, x30, [sp, #-112]!; stp x19, x20 ... x27, x28        (the callee-saved registers, all
;;;;           mov context, x0; mov membase, x1                             of them: one frame for every block)
;;;;           ldr alias, [context, gpr]  (each hot guest GPR)
;;;;           ... one guest instruction after the other ...
;;;;           str alias, [context, gpr]  (each one written)
;;;;           pc = npc = the next guest address; w0 = instructions run; b exit
;;;;
;;;; The map (src/rec/<guest>a64m.lisp) keeps context and membase in callee-saved registers, so a call into the
;;;; interpreter (a fallback) or the runtime keeps them with no save around it. X16 and X17 (IP0, IP1) are the
;;;; emitter's own: a constant's or a far offset's register, never a temporary; X18 is the platform's (Android's
;;;; shadow call stack) and never written. A branch inside the block is a B or B.cond whose immediate is patched
;;;; once its target is known (REC-PATCH-REL32: the place after the branch word, as x86's rel32 end).
;;;;
;;;; Guest memory is [membase + the 32-bit address]: the runtime's flat reservation (tools/ctil/resolute/unix,
;;;; CTIL_MEM_PTR). Off x86 the runtime keeps a guest's aliases of its own memory in software (CTIL_SOFT_ALIAS:
;;;; host-fmem-alias, the 3DS's and the Xbox's), which such a load would not see; the PS3 makes none.

(in-package :rec)

;;; ---- the encoder ------------------------------------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun a64-enc-insn (name)
    (find-insn 'isa.a64::a64 (intern (symbol-name name) :isa.a64))))

(defmacro a64w (name &rest fields)
  "the 32-bit word of A64 instruction NAME (src/isa/a64) with FIELDS (:field value ...) filled: its fixed bits
   and each value's low bits at the field's place, the places read from the encoding when this is compiled"
  (let* ((i (a64-enc-insn name)) (parts nil))
    (loop for (k v) on fields by #'cddr
          do (let ((f (find (symbol-name k) (insn-fields i) :key (lambda (f) (symbol-name (first f))) :test #'string=)))
               (unless f
                 (error "a64w: ~S has no field ~S (its fields: ~S)" name k (mapcar #'first (insn-fields i))))
               (push `(ash (logand ,v ,(1- (ash 1 (third f)))) ,(second f)) parts)))
    `(logior ,(insn-match i) ,@(nreverse parts))))

(defun rec-a64 (w)
  "append the instruction word W, little-endian"
  (declare (type u64 w))
  (dotimes (k 4) (setf (aref *rec-code* (+ *rec-pos* k)) (ldb (byte 8 (* 8 k)) w)))
  (setq *rec-pos* (+ *rec-pos* 4))
  nil)

(defconstant +a64-zr+ 31 "the zero register's number in a data form (SP's in an address)")
(defconstant +a64-ip0+ 16 "X16: the emitter's own register")
(defconstant +a64-ip1+ 17 "X17: the emitter's second")

;;; ---- scalar glue plans   --------------------------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun a64-form-word (tile rd vals)
    (rec-form-word 'a64w (a64-enc-insn (getf tile :insn)) tile :rd rd vals))

  (defparameter *a64-glue-forms* (make-hash-table :test 'equal))

  (defun a64-glue-form (name operands kinds body &rest options)
    "a single proved form for operands that the emitter has already placed"
    (let ((key (list name operands kinds body options)))
      (or (gethash key *a64-glue-forms*)
          (let ((p (apply #'isel:proved-glue-plan name (isel::isel-host :a64) 64
                          :operands operands :kinds kinds :body body options)))
            (setf (gethash key *a64-glue-forms*) (isel::a64-tile-of (second p)))))))

  (defun a64-cc-word (tile a b)
    "the flag producer for either a branch or a value"
    `(a64w ,(getf tile :insn) :rd 31 :rn ,a
           ,@(if (fifth (getf tile :op)) `(:sh 0 :imm12 ,b) `(:rm ,b :shift 0 :imm6 0))))

  (defun a64-consumer-word (tile r args)
    (let ((code (getf tile :cond)))
      `(a64w ,(getf tile :consumer) :rd ,r
             ,@(if (eq (sixth (getf tile :op)) :cset)
                   `(:rn 31 :rm 31 :cond ,(logxor code 1))
                   `(:rn ,(third args) :rm ,(fourth args) :cond ,code)))))

  (defun a64-fcc-word (tile a b)
    "the scalar FP flag producer (FCMP Sn/Dn, Sm/Dm)"
    `(a64w ,(getf tile :insn) :ftype ,(getf tile :ftype) :rn ,a :rm ,b))

  (defun a64-fconsumer-word (tile r args)
    "the consumer of a scalar FP comparison: CSET (CSINC Xd, XZR, XZR, inv) or FCSEL Sd/Dd"
    (let ((code (getf tile :cond)))
      (if (eq (fourth (getf tile :op)) :cset)
          `(a64w ,(getf tile :consumer) :rd ,r :rn 31 :rm 31 :cond ,(logxor code 1))
          `(a64w ,(getf tile :consumer) :ftype ,(getf tile :ftype) :rd ,r
                 :rn ,(third args) :rm ,(fourth args) :cond ,code))))

  (defun a64-compare-tile (name width)
    (let ((p (isel:proved-glue-plan name (isel::isel-host :a64) 64 :width width)))
      (unless (and (eq (car p) :op) (consp (second p)) (eq (first (second p)) :cc)
                   (eq (sixth (second p)) :cset)
                   (equal (cddddr p) '((:leaf (:reg isel::a)) (:leaf (:reg isel::b)))))
        (error "A64 branch needs a register comparison: ~S" p))
      (isel::a64-tile-of (second p))))

  (defparameter *a64-comparisons*
    (loop for w in '(32 64) append
      (loop for name in '(:eq :ltu :lt) collect (list name w (a64-compare-tile name w)))))

  (defun a64-comparison (name width)
    (or (third (find-if (lambda (c) (and (eq name (first c)) (= width (second c)))) *a64-comparisons*))
        (error "no A64 comparison ~S at ~D bits" name width))))

(defmacro a64-branch-if (name width a b &optional invert)
  "B.cond consumes the flags directly in place of the plan's CSET"
  (let ((tile (a64-comparison name width)))
    `(progn (rec-a64 ,(a64-cc-word tile a b))
            (rec-a64-bcond ,(logxor (getf tile :cond) (if invert 1 0))))))

(defmacro a64-copy-word (dst src)
  ;; A register leaf already has a value. Constrain the copy to read zero from XZR.
  (let ((tile (a64-glue-form :move '(0 (:reg isel::a)) '(:i64 :i64) '(logior 0 (:reg isel::a)))))
    (a64-form-word tile dst (list '+a64-zr+ src))))

(defmacro a64-add-word (width dst src value &optional subtract register)
  "a signed increment split by sign and by whether its magnitude fits the immediate field"
  (let* ((x '(:reg isel::a)) (y 'isel::imm)
         (body `(wrap ,width (,(if subtract '- '+) ,x ,y)))
         (tile (a64-glue-form :add-imm (list x y) (if register '(:i64 :i64) '(:i64 (:imm 12 :zext)))
                              body :width width :fields (list (cons y (if register 32 12)))
                              :bindings (and subtract `((,y . (- ,y)))))))
    (a64-form-word tile dst (list src value))))

(defmacro a64-wide-word (mode r k h)
  "prove each halfword slot, then use the common encoding with the run-time slot number"
  (let ((v 'isel::imm) (old '(:reg isel::a)) (insn nil))
    (dotimes (slot 4)
      (let* ((pos (* 16 slot))
             (piece (if (zerop pos) v `(ash ,v ,pos)))
             (body (ecase mode
                     (:zero (if (zerop pos) v `(wrap 64 ,piece)))
                     (:ones `(wrap 64 (lognot ,piece)))
                     (:keep `(wrap 64 (dpb ,v (byte 16 ,pos) ,old)))))
             (tile (a64-glue-form :const (if (eq mode :keep) (list old v) (list v))
                                  (if (eq mode :keep) '(:i64 (:imm 16 :zext)) '((:imm 16 :zext)))
                                  body :fields '((isel::imm . 16)) :bindings `((,v . ,body)))))
        (when (and insn (not (eq insn (getf tile :insn))))
          (error "no common encoding for the halfwords of ~S" mode))
        (setq insn (getf tile :insn))))
    `(a64w ,insn :rd ,r :hw ,k :imm16 ,h)))

(defun rec-mov (dst src)
  "host register DST = SRC (ORR Xd, XZR, Xm)"
  (declare (type u8 dst src))
  (unless (= dst src)
    (rec-a64 (a64-copy-word dst src)))
  nil)

(defun rec-mov-imm (r v)
  "host register R = the 64-bit V: a MOVZ (or a MOVN where more halfwords are all ones than zero) and a MOVK
   for each other halfword it leaves wrong"
  (declare (type u8 r) (type u64 v))
  (let ((zeros 0) (ones 0) (first 1))
    (declare (type u8 zeros ones first))
    (dotimes (k 4)
      (let ((h (ldb (byte 16 (* 16 k)) v)))
        (when (= h 0) (setq zeros (+ zeros 1)))
        (when (= h #xFFFF) (setq ones (+ ones 1)))))
    (let ((fill (if (> ones zeros) #xFFFF 0)))
      (declare (type u16 fill))
      (dotimes (k 4)
        (let ((h (ldb (byte 16 (* 16 k)) v)))
          (when (or (/= h fill) (and (= first 1) (= k 3)))
            (cond ((= first 0) (rec-a64 (a64-wide-word :keep r k h)))
                  ((= fill 0) (rec-a64 (a64-wide-word :zero r k h)))
                  (t (rec-a64 (a64-wide-word :ones r k (logxor h #xFFFF)))))
            (setq first 0))))))
  nil)

;;; Guest offsets are W registers (UXTW). Context offsets use the full X register or a scaled imm12.
;;; Both spaces use the same load and store family, but only the guest uses the table's memory model.

(defmacro a64-access (size load r base offset mode)
  (labels ((word (insn)
             (if (eq mode :scaled)
                 (let ((name (symbol-name insn)))
                   (unless (string= "-REG" (subseq name (- (length name) 4)))
                     (error "no scaled form for ~S" insn))
                   `(a64w ,(intern (concatenate 'string (subseq name 0 (- (length name) 4)) "-UIMM") :isa.a64)
                          :rt ,r :rn ,base :imm12 ,offset))
                 `(a64w ,insn :rt ,r :rn ,base :rm ,offset :option ,(ecase mode (:guest 2) (:context 3)) :s 0))))
    `(rec-a64
      (case ,size
        ,@(loop for (w read write) in isel::*a64-memory-forms*
                collect `(,(if (= w 64) t (if (eq mode :guest) w (/ w 8)))
                          (if (= ,load 1) ,(word read) ,(word write))))))))

(defun rec-a64-ctx (size load r off)
  (declare (type u8 size load r) (type u32 off))
  (let ((c (rec-reg :context)) (scale (case size (1 0) (2 1) (4 2) (t 3))))
    (declare (type u8 c scale))
    (if (and (= (logand off (- size 1)) 0) (< (ash off (- scale)) 4096))
        (a64-access size load r c (ash off (- scale)) :scaled)
        (let ((addr (if (and (= load 0) (= r +a64-ip0+)) +a64-ip1+ +a64-ip0+)))
          (declare (type u8 addr))
          (rec-mov-imm addr off)
          (a64-access size load r c addr :context))))
  nil)

(defmacro a64-narrow (dst src width)
  `(rec-a64 (a64w ubfm-64 :rd ,dst :rn ,src :n 1 :immr 0 :imms (- ,width 1))))

(defmacro a64-insert (dst src pos width)
  `(rec-a64 (a64w bfm-32 :rd ,dst :rn ,src :immr (logand (- 32 ,pos) 31) :imms (- ,width 1))))

(define-rec-state rec-a64-ctx a64-narrow a64-insert +a64-ip0+ +a64-ip1+)

;;; ---- guest memory: [membase + the 32-bit address] ------------------------------------------------

(defun rec-a64-shift7 (left rd rn rm)
  "Xrd = Xrn shifted left (LEFT 1) or right by Xrm's low 7 bits, 0 for 64 or more: LSLV/LSRV into X17 (modulo 64),
   X16 = bit 6 of Xrm minus 1 (0 past 63, all ones below), then AND; RD may be RN or RM, read before it is written"
  (declare (type u8 left rd rn rm))
  (rec-a64 (if (= left 1) (a64w lslv-64 :rd 17 :rn rn :rm rm) (a64w lsrv-64 :rd 17 :rn rn :rm rm)))
  (rec-a64 (a64w ubfm-64 :rd 16 :rn rm :n 1 :immr 6 :imms 6))
  (rec-a64 (a64-add-word 64 16 16 1 t))
  (rec-a64 (a64w and-log-shift-64 :rd rd :rn 17 :rm 16 :shift 0 :imm6 0)))

(defun rec-a64-rev16 (dst src)
  "REV16 Wdst, Wsrc: each halfword's two bytes swapped (X17, the emitter's scratch, takes a swapped store's value)"
  (declare (type u8 dst src))
  (rec-a64 (a64w rev16-int-32 :rd dst :rn src)))

(defun rec-a64-rev32 (dst src)
  "REV Wdst, Wsrc: reverse the 4 bytes of a 32-bit word"
  (declare (type u8 dst src))
  (rec-a64 (a64w rev-32 :rd dst :rn src)))

(defun rec-a64-rev64 (dst src)
  "REV Xdst, Xsrc: reverse the 8 bytes of a 64-bit doubleword (opc=11, bit 10 set)"
  (declare (type u8 dst src))
  (rec-a64 (logior (a64w rev-64 :rd dst :rn src) (ash 1 10))))

(defun rec-a64-mem (load width r addr)
  "a load (LOAD 1, zero-extended) or store of WIDTH bits of register R at guest address register ADDR (its low
   32 bits): [membase, Waddr, UXTW]"
  (declare (type u8 load width r addr))
  (a64-access width load r (rec-reg :membase) addr :guest)
  nil)

;;; ---- branches inside the block -------------------------------------------------------------------

(defun rec-a64-b (target)
  "B to TARGET, an offset in the block"
  (declare (type u32 target))
  (rec-a64 (a64w b-uncond :imm26 (ash (wrap 28 (- target *rec-pos*)) -2))))

(defun rec-emit-jmp (target)
  "a branch to TARGET in the block"
  (declare (type u32 target))
  (rec-a64-b target))

(defun rec-patch-rel32 (at)
  "the branch whose word ends at AT goes to the current position: a B's imm26 (its bits 31-26 000101), else a
   B.cond's, CBZ's or CBNZ's imm19 (bits 23-5)"
  (declare (type u32 at))
  (let* ((p (- at 4))
         (w (logior (aref *rec-code* p) (ash (aref *rec-code* (+ p 1)) 8) (ash (aref *rec-code* (+ p 2)) 16)
                    (ash (aref *rec-code* (+ p 3)) 24)))
         (d (ash (wrap 28 (- *rec-pos* p)) -2)))
    (declare (type u32 p) (type u64 w d))
    (setq w (if (= (ldb (byte 6 26) w) 5)
                (logior (logand w #xFC000000) (logand d #x3FFFFFF))
                (logior (logand w #xFF00001F) (ash (logand d #x7FFFF) 5))))
    (dotimes (k 4) (setf (aref *rec-code* (+ p k)) (ldb (byte 8 (* 8 k)) w))))
  nil)

(defun rec-a64-bcond (cond)
  "B.COND with its target left for REC-PATCH-REL32 -> where it ends"
  (declare (type u8 cond))
  (rec-a64 (a64w b-cond :cond cond :imm19 0))
  *rec-pos*)

;;; ---- the frame ---------------------------------------------------------------------------------------

(defun rec-choose-saved ()
  "the callee-saved registers: every block saves all ten (one frame, 112 bytes: X29 and X30, the ten, and at 96
   a linked block's chain record, its third argument)"
  (setq *rec-npush* 0)
  nil)

(defun rec-emit-pops ()
  "undo the entry's frame: the callee-saved registers and X29, X30 back"
  (rec-a64 (a64w ldp-64-off :rt 27 :rt2 28 :rn +a64-zr+ :imm7 10))
  (rec-a64 (a64w ldp-64-off :rt 25 :rt2 26 :rn +a64-zr+ :imm7 8))
  (rec-a64 (a64w ldp-64-off :rt 23 :rt2 24 :rn +a64-zr+ :imm7 6))
  (rec-a64 (a64w ldp-64-off :rt 21 :rt2 22 :rn +a64-zr+ :imm7 4))
  (rec-a64 (a64w ldp-64-off :rt 19 :rt2 20 :rn +a64-zr+ :imm7 2))
  (rec-a64 (a64w ldp-64-post :rt 29 :rt2 30 :rn +a64-zr+ :imm7 14))
  nil)

(defun rec-emit-epilogue ()
  ;; a linked block returns the instructions of the blocks the chain ran before it too (W0 += the record's total)
  (when (= *rec-chain* 1)
    (rec-a64 (a64w ldr-64-uimm :rt +a64-ip0+ :rn +a64-zr+ :imm12 12))
    (rec-a64 (a64w ldr-32-uimm :rt +a64-ip1+ :rn +a64-ip0+ :imm12 0))
    (rec-a64 (a64w add-addsub-shift-32 :rd 0 :rn 0 :rm +a64-ip1+ :shift 0 :imm6 0)))
  (rec-emit-pops)
  (rec-a64 (a64w ret :rn 30)))

(defun rec-emit-prologue ()
  "-> the entry offset. The exit sequence comes first, so that early exits branch back to a known place"
  (setq *rec-pos* 0 *rec-dirty* 0 *rec-exit* 0 *rec-npc-set* 0 *rec-aot-nrel* 0 *rec-aot-ended* 0
        *rec-npool* 0 *rec-nfix* 0 *rec-scold-n* 0)
  (rec-choose-saved)
  (rec-emit-epilogue)
  (let ((entry *rec-pos*))
    ;; stp x29, x30, [sp, #-112]!: imm7 is the offset / 8, signed
    (rec-a64 (a64w stp-64-pre :rt 29 :rt2 30 :rn +a64-zr+ :imm7 (wrap 7 -14)))
    (when (= *rec-chain* 1) (rec-a64 (a64w str-64-uimm :rt 2 :rn +a64-zr+ :imm12 12)))   ; x2: the chain record
    (rec-a64 (a64w stp-64-off :rt 19 :rt2 20 :rn +a64-zr+ :imm7 2))
    (rec-a64 (a64w stp-64-off :rt 21 :rt2 22 :rn +a64-zr+ :imm7 4))
    (rec-a64 (a64w stp-64-off :rt 23 :rt2 24 :rn +a64-zr+ :imm7 6))
    (rec-a64 (a64w stp-64-off :rt 25 :rt2 26 :rn +a64-zr+ :imm7 8))
    (rec-a64 (a64w stp-64-off :rt 27 :rt2 28 :rn +a64-zr+ :imm7 10))
    (rec-mov (rec-reg :context) 0)                        ; x0: the state
    (rec-mov (rec-reg :membase) 1)                        ; x1: guest memory
    (if (= *rec-aot-frame* 1) (rec-load-hot) (rec-load-hot-entry))
    (rec-emit-entry-facts)
    ;; a block of an ahead-of-time function's frame is entered here from the function's other blocks, which
    ;; may have written any alias: each is stored at an exit (aot.lisp)
    (when (= *rec-aot-frame* 1)
      (setq *rec-aot-inner* *rec-pos* *rec-dirty* (1- (ash 1 *rec-nalias*))))
    entry))

(defmacro a64-skip () '(rec-a64 (a64w b-uncond :imm26 0)))

(defun rec-a64-and-mask (dst src mask)
  (declare (type u8 dst src) (type u32 mask))
  (rec-mov-imm +a64-ip1+ mask)
  (rec-a64 (a64w and-log-shift-32 :rd dst :rn src :rm +a64-ip1+ :shift 0 :imm6 0)))

(defun rec-emit-branch-select (r off target past indirect)
  (declare (type u8 r indirect) (type u32 off target past))
  (rec-a64-ctx 4 1 r off)
  (when (= indirect 0)
    (rec-a64 (a64w subs-addsub-imm-32 :rd +a64-zr+ :rn r :imm12 0 :sh 0))
    (rec-mov-imm +a64-ip0+ target)
    (rec-mov-imm +a64-ip1+ past)
    (rec-a64 (a64w csel-32 :rd r :rn +a64-ip0+ :rm +a64-ip1+ :cond 1)))
  nil)

(defun rec-emit-branch-taken (r off indirect)
  (declare (type u8 r indirect) (type u32 off))
  (if (= indirect 1) (rec-mov-imm r 1)
      (rec-a64-ctx 4 1 r off)))

(defun rec-store-next-pc (r)
  "store the delayed PC without marking the block's main path as writing NPC on a side exit"
  (declare (type u8 r))
  (rec-a64-ctx 4 0 r (rec-npc-off)))

(defun rec-emit-end-pc-step (r bytes mask)
  (declare (type u8 r bytes) (type u32 mask))
  (rec-a64 (a64-add-word 32 r r bytes))
  (unless (= mask 0) (rec-a64-and-mask r r mask))
  nil)

(defun rec-emit-stack-init (h base sp mask)
  (declare (type u8 h base) (type u16 sp) (type u32 mask))
  (rec-load-gpr +a64-ip0+ sp)
  (rec-a64-and-mask +a64-ip0+ +a64-ip0+ mask)
  (rec-a64 (a64w add-addsub-ext-64 :rd h :rn base :rm +a64-ip0+ :option 2 :imm3 0)))

(defun rec-emit-stack-add (h off)
  "OFF is the guest's signed increment in a 32-bit word"
  (declare (type u8 h) (type u32 off))
  (cond ((< off 4096) (rec-a64 (a64-add-word 64 h h off)))
        ((> off #xfffff000) (rec-a64 (a64-add-word 64 h h (wrap 32 (- off)) t)))
        (t (rec-mov-imm +a64-ip0+ (wrap 64 (sext 32 off)))
           (rec-a64 (a64-add-word 64 h h +a64-ip0+ nil t)))))

(defun rec-emit-stack-access (h load width r off)
  (declare (type u8 h load width r) (type (signed-byte 32) off))
  (let ((size (rec-slot-bytes width)))
    (if (and (>= off 0) (= (logand off (- size 1)) 0) (< off (* size 4096)))
        (a64-access size load r h (ash off (case size (1 0) (2 -1) (t -2))) :scaled)
        (progn (rec-mov-imm +a64-ip0+ (wrap 64 off))
               (a64-access size load r h +a64-ip0+ :context)))))

(defun rec-a64-sub-imm32 (dst src imm)
  (declare (type u8 dst src) (type u32 imm))
  (if (< imm 4096)
      (rec-a64 (a64w sub-addsub-imm-32 :rd dst :rn src :sh 0 :imm12 imm))
      (progn (rec-mov-imm +a64-ip1+ imm)
             (rec-a64 (a64w sub-addsub-shift-32 :rd dst :rn src :rm +a64-ip1+ :shift 0 :imm6 0)))))

(defun rec-a64-cmp-imm32 (src imm)
  (declare (type u8 src) (type u32 imm))
  (if (< imm 4096)
      (rec-a64 (a64w subs-addsub-imm-32 :rd +a64-zr+ :rn src :sh 0 :imm12 imm))
      (progn (rec-mov-imm +a64-ip1+ imm)
             (rec-a64 (a64w subs-addsub-shift-32 :rd +a64-zr+ :rn src :rm +a64-ip1+ :shift 0 :imm6 0)))))

(defun rec-mov-u32 (dst src)
  "32-bit zero-extending register move Wdst = Wsrc"
  (declare (type u8 dst src))
  (rec-a64 (a64w orr-log-shift-32 :rd dst :rn +a64-zr+ :rm src :shift 0 :imm6 0)))

(defun rec-emit-mask-u32 (dst src mask)
  "Wdst = Wsrc & MASK"
  (declare (type u8 dst src) (type u32 mask))
  (rec-a64-and-mask dst src mask))

(defun rec-emit-sext32-guard (k0 k1)
  "branch out unless X_K0 holds a sign-extended 32-bit value (using X_K1 as scratch)"
  (declare (type u8 k0 k1))
  (rec-a64 (a64w sbfm-64 :rd k1 :rn k0 :n 1 :immr 0 :imms 31))
  (rec-a64 (a64w subs-addsub-shift-64 :rd +a64-zr+ :rn k0 :rm k1 :shift 0 :imm6 0))
  (rec-a64-bcond 1))

(defun rec-emit-range-guard (dst src mask base limit inclusive)
  "Wdst = (Wsrc & MASK) - BASE; branch out unless Wdst < LIMIT (INCLUSIVE 1: <= LIMIT)"
  (declare (type u8 dst src inclusive) (type u32 mask base limit))
  (rec-a64-and-mask dst src mask)
  (rec-a64-sub-imm32 dst dst base)
  (rec-a64-cmp-imm32 dst limit)
  (rec-a64-bcond (if (= inclusive 1) 8 2)))

(defun rec-emit-window-guard (dst src base size)
  "Wdst = Wsrc - BASE; branch to window when Wdst < SIZE (unsigned)"
  (declare (type u8 dst src) (type u32 base size))
  (rec-a64-sub-imm32 dst src base)
  (rec-a64-cmp-imm32 dst size)
  (rec-a64-bcond 3))

(defun rec-emit-cmp-u32-branch (r imm cond)
  "compare 32-bit unsigned Wr against IMM and branch when COND holds (0: <, 1: >=, 2: >)"
  (declare (type u8 r cond) (type u32 imm))
  (rec-a64-cmp-imm32 r imm)
  (rec-a64-bcond (case cond (0 3) (1 2) (t 8))))

(defun rec-emit-test-u32-nz (r mask)
  "branch out when (Wr & MASK) != 0"
  (declare (type u8 r) (type u32 mask))
  (rec-mov-imm +a64-ip1+ mask)
  (rec-a64 (a64w ands-log-shift-32 :rd +a64-zr+ :rn r :rm +a64-ip1+ :shift 0 :imm6 0))
  (rec-a64-bcond 1))

(defun rec-emit-code-line-check (addr base shift lines-addr k l)
  "branch out when code-watch byte at LINES-ADDR[((ADDR - BASE) >> SHIFT)] is nonzero"
  (declare (type u8 addr shift k l) (type u32 base) (type u64 lines-addr))
  (if (= base 0) (rec-mov-u32 k addr) (rec-a64-sub-imm32 k addr base))
  (rec-a64 (a64w ubfm-32 :rd k :rn k :n 0 :immr shift :imms 31))
  (rec-mov-imm l lines-addr)
  (a64-access 8 1 +a64-ip0+ l k :guest)
  (rec-a64 (a64w cbnz-32 :rt +a64-ip0+ :imm19 0))
  *rec-pos*)

(defun rec-emit-stack-code-line-check (h membase off shift lines-addr k l)
  "branch out when code-watch byte for direct-stack store at H + OFF is nonzero"
  (declare (type u8 h membase shift k l) (type (signed-byte 32) off) (type u64 lines-addr))
  (rec-a64 (a64w sub-addsub-shift-64 :rd k :rn h :rm membase :shift 0 :imm6 0))
  (unless (= off 0) (rec-emit-stack-add k (wrap 32 off)))
  (rec-a64 (a64w ubfm-64 :rd k :rn k :n 1 :immr shift :imms 63))
  (rec-mov-imm l lines-addr)
  (a64-access 1 1 +a64-ip0+ l k :context)
  (rec-a64 (a64w cbnz-32 :rt +a64-ip0+ :imm19 0))
  *rec-pos*)

(defun rec-emit-ram-read (width k0 k1 high bswap)
  "read WIDTH bits from guest RAM offset K1 into K0 (and HIGH state slot for 128-bit), optional BSWAP"
  (declare (type u32 width high) (type u8 k0 k1 bswap))
  (case width
    (8 (rec-a64-mem 1 8 k0 k1))
    (16 (rec-a64-mem 1 16 k0 k1)
        (when (= bswap 1) (rec-a64-rev16 k0 k0)))
    (32 (rec-a64-mem 1 32 k0 k1)
        (when (= bswap 1) (rec-a64-rev32 k0 k0)))
    (64 (rec-a64-mem 1 64 k0 k1)
        (when (= bswap 1) (rec-a64-rev64 k0 k0)))
    (t (rec-a64-mem 1 64 k0 k1)
       (rec-a64 (a64-add-word 32 k1 k1 8))
       (rec-a64-mem 1 64 k1 k1)
       (rec-state-out high 64 k1)))
  nil)

(defun rec-emit-ram-write (width v k1 high)
  "write WIDTH bits of V (and HIGH state slot for 128-bit) to guest RAM offset K1"
  (declare (type u32 width high) (type u8 v k1))
  (case width
    (8 (rec-a64-mem 0 8 v k1))
    (16 (rec-a64-mem 0 16 v k1))
    (32 (rec-a64-mem 0 32 v k1))
    (64 (rec-a64-mem 0 64 v k1))
    (t (rec-a64-mem 0 64 v k1)
       (rec-a64-ctx 8 1 v high)
       (rec-a64 (a64-add-word 32 k1 k1 8))
       (rec-a64-mem 0 64 v k1)))
  nil)

(defun rec-emit-window-access (store width r idx base bswap)
  "read (STORE 0) or write (STORE 1) WIDTH bits of R at [membase + IDX + BASE], optional BSWAP"
  (declare (type u8 store r idx bswap) (type u32 width) (type (signed-byte 32) base))
  (let ((b (wrap 32 base)))
    (declare (type u32 b))
    (cond ((= b 0) (rec-mov-u32 +a64-ip0+ idx))
          ((< b 4096) (rec-a64 (a64-add-word 32 +a64-ip0+ idx b)))
          (t (rec-mov-imm +a64-ip0+ b)
             (rec-a64 (a64w add-addsub-shift-32 :rd +a64-ip0+ :rn idx :rm +a64-ip0+ :shift 0 :imm6 0)))))
  (if (= store 1)
      (let ((val r))
        (declare (type u8 val))
        (when (= bswap 1)
          (case width
            (16 (rec-a64-rev16 +a64-ip1+ r) (setq val +a64-ip1+))
            (32 (rec-a64-rev32 +a64-ip1+ r) (setq val +a64-ip1+))))
        (rec-a64-mem 0 width val +a64-ip0+))
      (progn
        (rec-a64-mem 1 width r +a64-ip0+)
        (when (= bswap 1)
          (case width
            (16 (rec-a64-rev16 r r))
            (32 (rec-a64-rev32 r r))))))
  nil)

(defun rec-emit-skip ()
  (a64-skip)
  *rec-pos*)

(defun rec-emit-state-branch-zero (off width nz)
  (declare (type u32 off) (type u8 width nz))
  (rec-a64-ctx (rec-slot-bytes width) 1 +a64-ip1+ off)
  (rec-a64 (if (= nz 1) (a64w cbnz-32 :rt +a64-ip1+ :imm19 0)
               (a64w cbz-32 :rt +a64-ip1+ :imm19 0)))
  *rec-pos*)

(define-rec-block-exit 0 a64-skip)

;;; ---- links between blocks (hosts.lisp): a linked block's normal exit goes straight on to the next ----------
;;; X15 holds the chain record and X9 the cell, both scratch at a block's end (every alias stored); the record's
;;; fields: total (u32 at 0), left (u32 at 4), the cell returned from (u64 at 8), native (u32 at 16); a cell's:
;;; entry (u64 at 0), guest pc (u64 at 8), length (u32 at 16).

(declaim (type u32 *rec-cell-imm*))
(defparameter *rec-cell-imm* 0 "where the four words that load the cell's address in the block's link end (rec-emit-link)")

(defun rec-a64-imm64-fixed (r v)
  "MOVZ and three MOVKs: R = V in four words whatever V is, so that rec-cell-repatch can rewrite them"
  (declare (type u8 r) (type u64 v))
  (rec-a64 (a64-wide-word :zero r 0 (ldb (byte 16 0) v)))
  (dotimes (k 3) (rec-a64 (a64-wide-word :keep r (+ k 1) (ldb (byte 16 (* 16 (+ k 1))) v)))))

(defun rec-cell-repatch (cell)
  "the block being written names cell CELL in place of the one it was written with (block.lisp): the imm16 of
   the four words before *REC-CELL-IMM*"
  (declare (type u32 cell))
  (let ((a (host-code-link-at cell)))
    (declare (type u64 a))
    (dotimes (k 4)
      (let* ((p (+ (- *rec-cell-imm* 16) (* 4 k)))
             (w (logior (aref *rec-code* p) (ash (aref *rec-code* (+ p 1)) 8) (ash (aref *rec-code* (+ p 2)) 16)
                        (ash (aref *rec-code* (+ p 3)) 24))))
        (declare (type u32 p) (type u64 w))
        (setq w (logior (logand w #xFFE0001F) (ash (ldb (byte 16 (* 16 k)) a) 5)))
        (dotimes (j 4) (setf (aref *rec-code* (+ p j)) (ldb (byte 8 (* 8 j)) w))))))
  nil)

(defun rec-a64-record-add (off v sub)
  "the chain record's u32 at OFF (X15) plus V, or minus it when SUB is 1"
  (declare (type u32 off v) (type u8 sub))
  (rec-a64 (a64w ldr-32-uimm :rt +a64-ip1+ :rn 15 :imm12 (ash off -2)))
  (if (< v 4096)
      (rec-a64 (if (= sub 1) (a64-add-word 32 +a64-ip1+ +a64-ip1+ v t)
                   (a64-add-word 32 +a64-ip1+ +a64-ip1+ v)))
      (progn (rec-mov-imm 10 v)
             (rec-a64 (if (= sub 1) (a64-add-word 32 +a64-ip1+ +a64-ip1+ 10 t t)
                          (a64-add-word 32 +a64-ip1+ +a64-ip1+ 10 nil t)))))
  (rec-a64 (a64w str-32-uimm :rt +a64-ip1+ :rn 15 :imm12 (ash off -2))))

(defun rec-emit-chain-add-native (delta)
  (declare (type u32 delta))
  ;; Early exits bypass rec-emit-link, so reload the saved chain pointer here too.
  (rec-a64 (a64w ldr-64-uimm :rt 15 :rn +a64-zr+ :imm12 12))
  (rec-a64-record-add 16 delta 0))

(defun rec-guard-scratch-mask ()
  "A64 link-guard primitives use caller-saved scratch registers (X10, X11, X12); no extra callee-saved
   registers need saving"
  0)

(defun rec-guard-begin-diff64 (off-a off-b)
  "start a link guard with X10 nonzero unless the 64-bit state slots at OFF-A and OFF-B are equal"
  (declare (type u32 off-a off-b))
  (rec-a64-ctx 8 1 10 off-a)
  (rec-a64-ctx 8 1 11 off-b)
  (rec-a64 (a64w eor-log-shift-64 :rd 10 :rn 10 :rm 11 :shift 0 :imm6 0))
  nil)

(defun rec-guard-or-slot8 (off)
  "OR the zero-extended 8-bit state slot at OFF into the link-guard accumulator X10"
  (declare (type u32 off))
  (rec-a64-ctx 1 1 11 off)
  (rec-a64 (a64w orr-log-shift-64 :rd 10 :rn 10 :rm 11 :shift 0 :imm6 0))
  nil)

(defun rec-guard-or-slot32-mask (off mask)
  "OR (slot32[OFF] & MASK) into the link-guard accumulator X10"
  (declare (type u32 off mask))
  (rec-a64-ctx 4 1 11 off)
  (rec-a64-and-mask 11 11 mask)
  (rec-a64 (a64w orr-log-shift-64 :rd 10 :rn 10 :rm 11 :shift 0 :imm6 0))
  nil)

(defun rec-guard-or-gpr-sub-mask (gpr base mask)
  "OR (((u32)GPR - BASE) & MASK) into the link-guard accumulator X10"
  (declare (type u16 gpr) (type u32 base mask))
  (rec-load-gpr 11 gpr)
  (rec-a64-sub-imm32 11 11 base)
  (rec-a64-and-mask 11 11 mask)
  (rec-a64 (a64w orr-log-shift-64 :rd 10 :rn 10 :rm 11 :shift 0 :imm6 0))
  nil)

(defun rec-guard-finish ()
  "finish a link guard: branch out when X10 is nonzero -> where that branch ends"
  (rec-a64 (a64w cbnz-64 :rt 10 :imm19 0))
  *rec-pos*)

(defun rec-emit-link-guard-call (fn-addr)
  "link guard that calls C predicate FN-ADDR(context, cell-index), preserving X9 (cell) and X15 (chain record),
   and branches out when the returned C bool (W0 low byte) is nonzero -> where that branch ends"
  (declare (type u64 fn-addr))
  (rec-a64 (a64w stp-64-pre :rt 9 :rt2 15 :rn +a64-zr+ :imm7 #x7E))         ; stp x9, x15, [sp, #-16]!
  (rec-mov-imm +a64-ip0+ (host-code-link-at 0))
  (rec-a64 (a64w sub-addsub-shift-64 :rd 1 :rn 9 :rm +a64-ip0+ :shift 0 :imm6 0))
  (rec-a64 (a64w ubfm-64 :rd 1 :rn 1 :n 1 :immr 5 :imms 63))               ; x1 = (cell - link0) >> 5
  (rec-mov 0 (rec-reg :context))                                           ; x0 = context
  (rec-emit-entry-call fn-addr 0)
  (rec-a64 (a64w ldp-64-post :rt 9 :rt2 15 :rn +a64-zr+ :imm7 2))          ; ldp x9, x15, [sp], #16
  (rec-a64 (a64w ands-log-imm-32 :rd +a64-zr+ :rn 0 :n 0 :immr 0 :imms 7)) ; tst w0, #0xff
  (rec-a64-bcond 1))                                                       ; b.ne out

(defmacro rec-bulk-dst-reg () 10)
(defmacro rec-bulk-src-reg () 11)
(defmacro rec-bulk-tmp-reg () 12)

(defun rec-emit-bulk-mem (kind dst src fill n)
  "inline bulk fill (KIND 1, byte FILL) or forward copy (KIND 2) of N bytes at physical offsets DST (and SRC)
   in [membase + offset]; for KIND 2 returns the overlap-fail branch patch ((u32)(dst - src) < N), else 0"
  (declare (type u8 kind dst src fill) (type u64 n))
  (let ((ov 0))
    (declare (type u32 ov))
    (when (= kind 2)
      ;; the overlap a forward copy gets wrong (or the same address): (u32)(dst - src) < N
      (rec-a64 (a64w sub-addsub-shift-32 :rd 12 :rn dst :rm src :shift 0 :imm6 0))
      (rec-a64-cmp-imm32 12 (wrap 32 n))
      (setq ov (rec-a64-bcond 3))
      (rec-a64 (a64w add-addsub-ext-64 :rd src :rn (rec-reg :membase) :rm src :option 2 :imm3 0)))
    (rec-a64 (a64w add-addsub-ext-64 :rd dst :rn (rec-reg :membase) :rm dst :option 2 :imm3 0))
    (unless (= n 0)
      (rec-mov-imm 13 n)
      (if (= kind 1)
          (progn
            (rec-mov-imm 14 fill)
            (let ((loop-at *rec-pos*))
              (declare (type u32 loop-at))
              (rec-a64 (a64w strb-post :rt 14 :rn dst :imm9 1))
              (rec-a64 (a64w subs-addsub-imm-64 :rd 13 :rn 13 :sh 0 :imm12 1))
              (rec-a64 (a64w b-cond :cond 1 :imm19 (logand (ash (wrap 21 (- loop-at *rec-pos*)) -2) #x7FFFF)))))
          (let ((loop-at *rec-pos*))
            (declare (type u32 loop-at))
            (rec-a64 (a64w ldrb-post :rt 14 :rn src :imm9 1))
            (rec-a64 (a64w strb-post :rt 14 :rn dst :imm9 1))
            (rec-a64 (a64w subs-addsub-imm-64 :rd 13 :rn 13 :sh 0 :imm12 1))
            (rec-a64 (a64w b-cond :cond 1 :imm19 (logand (ash (wrap 21 (- loop-at *rec-pos*)) -2) #x7FFFF))))))
    ov))

(defun rec-emit-link (n cost)
  "a linked block's normal end, its pc stored: N added to the chain's total and COST taken from what is left;
   then straight on to the block its cell names when there is one, the guest's pc is its and its length fits
   in what is left; else return, the cell recorded for the run loop. One cell per block: the per-instance cells
   (*REC-CELL-PER-INST*, the SPU's map) are x86-64's alone"
  (declare (type u32 n cost))
  (rec-a64 (a64w ldr-64-uimm :rt 15 :rn +a64-zr+ :imm12 12))                 ; x15: the chain record
  (rec-a64-record-add 0 n 0)                                                  ; total += n
  (rec-a64-record-add 4 cost 1)                                               ; left -= its cost
  (rec-a64-record-add 16 *rec-native-before* 0)                               ; its native ones
  (when (= *rec-cell-now* +code-full+)                                        ; unlinked block (e.g. :no-chain-p)
    (rec-mov-imm 0 0)                                                         ; n is in total; last stays 0
    (rec-emit-jmp *rec-exit*)
    (return-from rec-emit-link nil))
  (rec-a64-imm64-fixed 9 (host-code-link-at *rec-cell-now*))                  ; x9: the cell
  (setq *rec-cell-imm* *rec-pos*)
  (let ((guard 0) (none0 0) (other0 0) (stale0 0) (stale1 0) (short0 0) (hit 0)
        (none1 0) (other1 0) (stale10 0) (stale11 0) (short1 0))
    (declare (type u32 guard none0 other0 stale0 stale1 short0 hit none1 other1 stale10 stale11 short1))
    (when (>= *rec-chain-guard* 0)                                            ; the guard byte set: back
      (rec-a64-ctx 1 1 10 *rec-chain-guard*)
      (rec-a64 (a64w cbnz-32 :rt 10 :imm19 0))
      (setq guard *rec-pos*))
    (setq *rec-guard-own* (rec-emit-link-guard))                              ; the guest's own test
    (when (= *rec-cell-per-inst* 1)
      (rec-a64 (a64w ldr-32-uimm :rt 10 :rn 15 :imm12 10))                    ; w10: the instance (record+40)
      (rec-a64 (a64w add-addsub-shift-64 :rd 9 :rn 9 :rm 10 :shift 0 :imm6 (if (= *rec-link-ways* 2) 6 5))))
    ;; Way 0: at [x9 + 0]
    (rec-a64 (a64w ldr-64-uimm :rt 10 :rn 9 :imm12 0))                        ; x10: its entry
    (rec-a64 (a64w cbz-64 :rt 10 :imm19 0))
    (setq none0 *rec-pos*)
    (rec-a64 (a64w ldr-64-uimm :rt 11 :rn 9 :imm12 1))                        ; x11: its guest pc
    (if (= *rec-pc-bytes* 8)
        (rec-a64-ctx 8 1 12 (rec-pc-off))
        (rec-a64-ctx 4 1 12 (rec-pc-off)))
    (setq other0 (a64-branch-if :eq 64 11 12 t))
    (when (= *rec-cell-per-inst* 1)
      (rec-a64 (a64w ldr-64-uimm :rt 11 :rn 9 :imm12 3))                      ; x11: filled epoch (cell+24)
      (rec-a64 (a64w ldr-64-uimm :rt 12 :rn 15 :imm12 6))                     ; x12: page stamps (record+48)
      (rec-a64 (a64w ldrb-uimm :rt 13 :rn 9 :imm12 20))                       ; w13: target block's first page
      (rec-a64 (a64w ldr-64-reg :rt 13 :rn 12 :rm 13 :option 3 :s 1))         ; x13: stamps[p0]
      (setq stale0 (a64-branch-if :ltu 64 11 13))
      (rec-a64 (a64w ldrb-uimm :rt 13 :rn 9 :imm12 21))                       ; w13: target block's last page
      (rec-a64 (a64w ldr-64-reg :rt 13 :rn 12 :rm 13 :option 3 :s 1))         ; x13: stamps[p1]
      (setq stale1 (a64-branch-if :ltu 64 11 13)))
    (rec-a64 (a64w ldr-32-uimm :rt 11 :rn 9 :imm12 4))                        ; w11: its length
    (rec-a64 (a64w ldr-32-uimm :rt 12 :rn 15 :imm12 1))                       ; w12: left
    (setq short0 (a64-branch-if :ltu 32 12 11))
    ;; hit: the next block's entry takes the state, memory and the chain record where a call would pass them
    (setq hit *rec-pos*)
    (rec-mov 0 (rec-reg :context))
    (rec-mov 1 (rec-reg :membase))
    (rec-mov 2 15)
    (rec-emit-pops)
    (rec-a64 (a64w br :rn 10))
    ;; Way 1 (in the same 64-byte cache line, at [x9 + 32]): checked when Way 0 held another pc
    (when (= *rec-link-ways* 2)
      (rec-patch-rel32 other0)
      (rec-a64 (a64-add-word 64 9 9 32))                                      ; x9: Way 1 cell
      (rec-a64 (a64w ldr-64-uimm :rt 10 :rn 9 :imm12 0))                      ; x10: its entry
      (rec-a64 (a64w cbz-64 :rt 10 :imm19 0))
      (setq none1 *rec-pos*)
      (rec-a64 (a64w ldr-64-uimm :rt 11 :rn 9 :imm12 1))                      ; x11: its guest pc
      (if (= *rec-pc-bytes* 8)
          (rec-a64-ctx 8 1 12 (rec-pc-off))
          (rec-a64-ctx 4 1 12 (rec-pc-off)))
      (setq other1 (a64-branch-if :eq 64 11 12 t))
      (when (= *rec-cell-per-inst* 1)
        (rec-a64 (a64w ldr-64-uimm :rt 11 :rn 9 :imm12 3))
        (rec-a64 (a64w ldr-64-uimm :rt 12 :rn 15 :imm12 6))
        (rec-a64 (a64w ldrb-uimm :rt 13 :rn 9 :imm12 20))
        (rec-a64 (a64w ldr-64-reg :rt 13 :rn 12 :rm 13 :option 3 :s 1))
        (setq stale10 (a64-branch-if :ltu 64 11 13))
        (rec-a64 (a64w ldrb-uimm :rt 13 :rn 9 :imm12 21))
        (rec-a64 (a64w ldr-64-reg :rt 13 :rn 12 :rm 13 :option 3 :s 1))
        (setq stale11 (a64-branch-if :ltu 64 11 13)))
      (rec-a64 (a64w ldr-32-uimm :rt 11 :rn 9 :imm12 4))
      (rec-a64 (a64w ldr-32-uimm :rt 12 :rn 15 :imm12 1))
      (setq short1 (a64-branch-if :ltu 32 12 11))
      (rec-emit-jmp hit))
    (rec-patch-rel32 none0)
    (unless (= *rec-guard-own* 0) (rec-patch-rel32 *rec-guard-own*))
    (unless (= stale0 0) (rec-patch-rel32 stale0))
    (unless (= stale1 0) (rec-patch-rel32 stale1))
    (rec-patch-rel32 short0)
    (if (= *rec-link-ways* 2)
        (progn (rec-patch-rel32 none1)
               (rec-patch-rel32 other1)
               (unless (= stale10 0) (rec-patch-rel32 stale10))
               (unless (= stale11 0) (rec-patch-rel32 stale11))
               (rec-patch-rel32 short1))
        (rec-patch-rel32 other0))
    (rec-a64 (a64w str-64-uimm :rt 9 :rn 15 :imm12 1))                        ; the missed cell, for the run loop
    (unless (= guard 0) (rec-patch-rel32 guard))                              ; guarded exit: leave last = 0
    (rec-mov-imm 0 0)                                                         ; n is in the total
    (rec-emit-jmp *rec-exit*))
  nil)

;;; ---- seeds and traps: the interpreter's way beside the native one ------------------------------------

(defun rec-seed-check (off mask set)
  "the test of a seed: the field's bits of the word at [context + OFF] (MASK), then a branch to the
   interpreter's way where the field is not the seed's (SET 1: all ones) -> where that branch ends"
  (declare (type u32 off mask) (type u8 set))
  (rec-flush-dirty)
  (rec-a64-ctx 4 1 +a64-ip1+ off)
  (rec-mov-imm +a64-ip0+ mask)
  (if (= set 1)
      ;; all ones: (w & mask) == mask
      (progn (rec-a64 (a64w and-log-shift-32 :rd +a64-ip1+ :rn +a64-ip1+ :rm +a64-ip0+ :shift 0 :imm6 0))
             (a64-branch-if :eq 32 +a64-ip1+ +a64-ip0+ t))
      (progn (rec-a64 (a64w ands-log-shift-32 :rd +a64-zr+ :rn +a64-ip1+ :rm +a64-ip0+ :shift 0 :imm6 0))
             (rec-a64-bcond 1))))                         ; b.ne: some bit set

(defun rec-trap-check (r)
  "the test of the trap conditions' value in register R (its low 32 bits): a branch to the interpreter's way
   where it is not 0 -> where that branch ends (CBNZ W)"
  (declare (type u8 r))
  (rec-a64 (a64w cbnz-32 :rt r :imm19 0))
  *rec-pos*)

(defun rec-cond-skip (r)
  "the test of a predicate condition's value in register R (its low 32 bits): a branch past the
   instruction's body where it is 0 -> where that branch ends (CBZ W, REC-PATCH-REL32 patches it)"
  (declare (type u8 r))
  (rec-a64 (a64w cbz-32 :rt r :imm19 0))
  *rec-pos*)

(defun rec-slot-mask-update (off clear-mask or-val)
  "update the 32-bit state slot at OFF: clear CLEAR-MASK and OR in OR-VAL"
  (declare (type u32 off clear-mask or-val))
  (rec-a64-ctx 4 1 +a64-ip1+ off)
  (rec-mov-imm +a64-ip0+ (wrap 32 (lognot clear-mask)))
  (rec-a64 (a64w and-log-shift-32 :rd +a64-ip1+ :rn +a64-ip1+ :rm +a64-ip0+ :shift 0 :imm6 0))
  (when (/= or-val 0)
    (rec-mov-imm +a64-ip0+ or-val)
    (rec-a64 (a64w orr-log-shift-32 :rd +a64-ip1+ :rn +a64-ip1+ :rm +a64-ip0+ :shift 0 :imm6 0)))
  (rec-a64-ctx 4 0 +a64-ip1+ off)
  nil)

;;; ---- calls ---------------------------------------------------------------------------------------------

(defun rec-emit-entry-call (addr kind)
  "call the runtime entry at ADDR: its address in X16, BLR X16; in an ahead-of-time block a BL whose imm26 the
   object's relocation fills, noted as KIND (rec-aot-note: the BL is the word before *rec-pos*)"
  (declare (type u64 addr) (type u8 kind))
  (if (= *rec-aot* 1)
      (progn (rec-a64 (a64w bl :imm26 0))
             (rec-aot-note addr kind))
      (progn (rec-mov-imm +a64-ip0+ addr)
             (rec-a64 (a64w blr :rn +a64-ip0+))))
  nil)

(defun rec-a64-save-args (nargs a0 a1 a2 a3 a4)
  (declare (type u8 nargs a0 a1 a2 a3 a4))
  ;; sub sp, sp, #48; the arguments at [sp, 8k]
  (rec-a64 (a64-add-word 64 +a64-zr+ +a64-zr+ 48 t))
  (dotimes (k nargs)
    (rec-a64 (a64w str-64-uimm :rt (rec-call-arg-reg k a0 a1 a2 a3 a4) :rn +a64-zr+ :imm12 k)))
  nil)

(defun rec-a64-restore-args (nargs)
  (declare (type u8 nargs))
  (dotimes (k nargs)
    (rec-a64 (a64w ldr-64-uimm :rt (+ k 1) :rn +a64-zr+ :imm12 k)))
  (rec-a64 (a64-add-word 64 +a64-zr+ +a64-zr+ 48))
  nil)

(defun rec-a64-step-continues ()
  ;; the result is a C bool in w0's low byte: TST W0, #0xFF (ANDS WZR, W0, #0xFF: N 0, immr 0, imms 7)
  (rec-a64 (a64w ands-log-imm-32 :rd +a64-zr+ :rn 0 :n 0 :immr 0 :imms 7))
  (rec-a64-bcond 0))

(defun rec-a64-mask-clear (exit-off exit-mask)
  (declare (type u32 exit-off exit-mask))
  (rec-a64-ctx 4 1 +a64-ip1+ exit-off)
  (rec-mov-imm +a64-ip0+ exit-mask)
  (rec-a64 (a64w ands-log-shift-32 :rd +a64-zr+ :rn +a64-ip1+ :rm +a64-ip0+ :shift 0 :imm6 0))
  (rec-a64-bcond 0))

(define-rec-scalar-calls 0 1 2 0 rec-a64-save-args rec-a64-restore-args rec-a64-step-continues rec-a64-mask-clear)

;;; ---- scheduled-frame blocks (state X19 + base cycle X20 + 32-byte scratch [sp + 0..31]) ---------------

(defmacro rec-sched-state-reg () 19)

(defun rec-a64-base-mem (size load r base off)
  (declare (type u8 size load r base) (type u32 off))
  (let ((scale (case size (1 0) (2 1) (4 2) (t 3))))
    (declare (type u8 scale))
    (if (and (= (logand off (- size 1)) 0) (< (ash off (- scale)) 4096))
        (a64-access size load r base (ash off (- scale)) :scaled)
        (let ((addr (if (and (= load 0) (= r +a64-ip0+)) +a64-ip1+ +a64-ip0+)))
          (declare (type u8 addr))
          (rec-mov-imm addr off)
          (a64-access size load r base addr :context))))
  nil)

(defun rec-sched-frame-begin (base-off)
  "emit exit epilogue (*rec-exit* = 0) and entry prologue for a scheduled-frame block: state in X19,
   base 64-bit cycle from [state + BASE-OFF] in X20, 32-byte scratch at [sp + 0..31] -> entry offset"
  (declare (type u32 base-off))
  (setq *rec-pos* 0 *rec-exit* 0)
  (rec-a64 (a64w ldp-64-off :rt 19 :rt2 20 :rn +a64-zr+ :imm7 6))
  (rec-a64 (a64w ldp-64-off :rt 29 :rt2 30 :rn +a64-zr+ :imm7 4))
  (rec-a64 (a64-add-word 64 +a64-zr+ +a64-zr+ 64))
  (rec-a64 (a64w ret :rn 30))
  (let ((entry *rec-pos*))
    (declare (type u32 entry))
    (rec-a64 (a64-add-word 64 +a64-zr+ +a64-zr+ 64 t))
    (rec-a64 (a64w stp-64-off :rt 29 :rt2 30 :rn +a64-zr+ :imm7 4))
    (rec-a64 (a64w stp-64-off :rt 19 :rt2 20 :rn +a64-zr+ :imm7 6))
    (rec-mov 19 0)
    (rec-a64-base-mem 8 1 20 19 base-off)
    entry))

(defun rec-sched-exit (n)
  "leave a scheduled-frame block returning N"
  (declare (type u32 n))
  (rec-mov-imm 0 n)
  (rec-emit-jmp *rec-exit*)
  nil)

(defun rec-sched-call1 (addr)
  (declare (type u64 addr))
  (rec-mov 0 19)
  (rec-emit-entry-call addr 0)
  nil)

(defun rec-sched-call2 (addr a1 a1-wide)
  (declare (type u64 addr a1) (type u8 a1-wide))
  (rec-mov 0 19)
  (rec-mov-imm 1 (if (= a1-wide 1) a1 (ldb (byte 32 0) a1)))
  (rec-emit-entry-call addr 0)
  nil)

(defun rec-sched-call3 (addr a1 a2)
  (declare (type u64 addr a1 a2))
  (rec-mov 0 19)
  (rec-mov-imm 1 a1)
  (rec-mov-imm 2 a2)
  (rec-emit-entry-call addr 0)
  nil)

(defun rec-sched-branch-ret-z ()
  (rec-a64 (a64w ands-log-imm-32 :rd +a64-zr+ :rn 0 :n 0 :immr 0 :imms 7))
  (rec-a64-bcond 0))

(defun rec-sched-copy16 (from-stack from to-stack to)
  (declare (type u8 from-stack to-stack) (type u32 from to))
  (let ((fb (if (= from-stack 1) +a64-zr+ 19)) (tb (if (= to-stack 1) +a64-zr+ 19)))
    (declare (type u8 fb tb))
    (dotimes (h 2)
      (rec-a64-base-mem 8 1 10 fb (+ from (* 8 h)))
      (rec-a64-base-mem 8 0 10 tb (+ to (* 8 h)))))
  nil)

(defun rec-sched-load-base (k)
  (declare (type u32 k))
  (cond ((= k 0) (rec-mov 10 20))
        ((< k 4096) (rec-a64 (a64-add-word 64 10 20 k)))
        (t (rec-mov-imm +a64-ip0+ k)
           (rec-a64 (a64w add-addsub-shift-64 :rd 10 :rn 20 :rm +a64-ip0+ :shift 0 :imm6 0))))
  nil)

(defun rec-sched-store-acc64 (off)
  (declare (type u32 off))
  (rec-a64-base-mem 8 0 10 19 off)
  nil)

(defun rec-sched-store-base (off k)
  (declare (type u32 off k))
  (rec-sched-load-base k)
  (rec-sched-store-acc64 off))

(defun rec-sched-cmp-base-gt (off k)
  (declare (type u32 off k))
  (rec-sched-load-base k)
  (rec-a64-base-mem 8 1 11 19 off)
  (rec-a64 (a64w subs-addsub-shift-64 :rd +a64-zr+ :rn 11 :rm 10 :shift 0 :imm6 0))
  (rec-a64-bcond 8))

(defun rec-sched-cmp-u8-ne (off imm)
  (declare (type u32 off) (type u8 imm))
  (rec-a64-base-mem 1 1 10 19 off)
  (rec-a64-cmp-imm32 10 imm)
  (rec-a64-bcond 1))

(defun rec-sched-cmp-u32-eq (off imm)
  (declare (type u32 off imm))
  (rec-a64-base-mem 4 1 10 19 off)
  (rec-a64-cmp-imm32 10 imm)
  (rec-a64-bcond 0))

(defun rec-sched-store-u8 (off imm)
  (declare (type u32 off) (type u8 imm))
  (rec-mov-imm 10 imm)
  (rec-a64-base-mem 1 0 10 19 off)
  nil)

(defun rec-sched-store-u32 (off imm)
  (declare (type u32 off imm))
  (rec-mov-imm 10 imm)
  (rec-a64-base-mem 4 0 10 19 off)
  nil)

(defun rec-sched-copy-u32 (src-off dst-off)
  (declare (type u32 src-off dst-off))
  (rec-a64-base-mem 4 1 11 19 src-off)
  (rec-a64-base-mem 4 0 11 19 dst-off)
  nil)

(defun rec-sched-add-u64 (off imm)
  (declare (type u32 off imm))
  (rec-a64-base-mem 8 1 10 19 off)
  (if (< imm 4096)
      (rec-a64 (a64-add-word 64 10 10 imm))
      (progn (rec-mov-imm +a64-ip0+ imm)
             (rec-a64 (a64w add-addsub-shift-64 :rd 10 :rn 10 :rm +a64-ip0+ :shift 0 :imm6 0))))
  (rec-a64-base-mem 8 0 10 19 off)
  nil)

(defun rec-sched-ring32-idx (k mask)
  (declare (type u32 k mask))
  (rec-sched-load-base k)
  (rec-a64-and-mask 10 10 mask)
  nil)

(defun rec-sched-ring32-store (src-off ring-off)
  (declare (type u32 src-off ring-off))
  (rec-a64-base-mem 4 1 11 19 src-off)
  (rec-mov-imm +a64-ip0+ ring-off)
  (rec-a64 (a64w add-addsub-shift-64 :rd +a64-ip0+ :rn +a64-ip0+ :rm 10 :shift 0 :imm6 2))
  (a64-access 4 0 11 19 +a64-ip0+ :context)
  nil)

(defun rec-sched-ring32-load (ring-off dst-off)
  (declare (type u32 ring-off dst-off))
  (rec-mov-imm +a64-ip0+ ring-off)
  (rec-a64 (a64w add-addsub-shift-64 :rd +a64-ip0+ :rn +a64-ip0+ :rm 10 :shift 0 :imm6 2))
  (a64-access 4 1 11 19 +a64-ip0+ :context)
  (rec-a64-base-mem 4 0 11 19 dst-off)
  nil)

(defun rec-sched-sat-sub-u8 (off imm)
  (declare (type u32 off imm))
  (rec-a64-base-mem 1 1 10 19 off)
  (rec-a64-sub-imm32 10 10 imm)
  (rec-a64 (a64w subs-addsub-imm-32 :rd +a64-zr+ :rn 10 :sh 0 :imm12 0))
  (let ((ok (rec-a64-bcond 10))) ; b.ge (signed >= 0)
    (declare (type u32 ok))
    (rec-mov-imm 10 0)
    (rec-patch-rel32 ok))
  (rec-a64-base-mem 1 0 10 19 off)
  nil)

(defun rec-sched-advance-pc (npc-off tpc-off nnpc-off owed mask)
  (declare (type u32 npc-off tpc-off nnpc-off owed mask))
  (rec-a64-base-mem 4 1 10 19 npc-off)
  (unless (= owed 0)
    (rec-mov-imm +a64-ip0+ (* 8 owed))
    (rec-a64 (a64w add-addsub-shift-32 :rd 10 :rn 10 :rm +a64-ip0+ :shift 0 :imm6 0))
    (rec-a64-base-mem 4 0 10 19 npc-off)
    (rec-a64 (a64-add-word 32 11 10 8 t))
    (rec-a64-and-mask 11 11 mask)
    (rec-a64-base-mem 4 0 11 19 tpc-off))
  (rec-a64 (a64-add-word 32 10 10 8))
  (rec-a64-base-mem 4 0 10 19 nnpc-off)
  nil)

(defun rec-sched-retire-pc (npc-off tpc-off nnpc-off mask)
  (declare (type u32 npc-off tpc-off nnpc-off mask))
  (rec-a64-base-mem 4 1 10 19 npc-off)
  (rec-a64-and-mask 10 10 mask)
  (rec-a64-base-mem 4 1 11 19 nnpc-off)
  (rec-a64-base-mem 4 0 10 19 tpc-off)
  (rec-a64-base-mem 4 0 11 19 npc-off)
  nil)
