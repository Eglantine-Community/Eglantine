;;;; cf.lisp - AMD R700 control-flow (CF) stack, exports, step, and program runner.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Implements [R700ISA] Chapter 3 ("Control Flow Programs") and Section 9.1 ("Control Flow Instructions"):
;;;;   - Condition tests (CF_COND_ACTIVE, CF_COND_FALSE, CF_COND_BOOL, CF_COND_NOT_BOOL) with
;;;;     VALID_PIXEL_MODE and WHOLE_QUAD_MODE (Table 3.4);
;;;;   - CF stack for branch frames (PUSH, PUSH_ELSE, ELSE, POP, POP_JUMP, POP_PUSH, POP_PUSH_ELSE,
;;;;     ALU_PUSH_BEFORE, ALU_POP_AFTER, ALU_POP2_AFTER, ALU_ELSE_AFTER), loop frames (LOOP_START,
;;;;     LOOP_START_DX10, LOOP_START_NO_AL, LOOP_END, LOOP_CONTINUE, LOOP_BREAK, ALU_CONTINUE,
;;;;     ALU_BREAK), and subroutine call frames (CALL, CALL_FS, RETURN, max depth 32);
;;;;   - Clause initiation (ALU*, VTX, VTX_TC, TEX, plus Mesa/Latte END_PROGRAM/TEX_ACK/VTX_ACK/VTX_TC_ACK);
;;;;   - Pixel/Position/Parameter exports (EXPORT, EXPORT_DONE) and memory exports (MEM_SCRATCH,
;;;;     MEM_REDUCTION, MEM_STREAM0..3, MEM_RING, MEM_EXPORT);
;;;;   - Geometry sync (EMIT_VERTEX, EMIT_CUT_VERTEX, CUT_VERTEX), KILL, WAIT_ACK, NOP, END_OF_PROGRAM;
;;;;   - R700-STEP and R700-RUN with explicit step bound and refusal on any undescribed CF opcode.

(in-package :isa.r700)

;;; ---- condition evaluation & stack helpers -------------------------------------------------------

(defun r700-cf-cond-pass (st cond cf-const valid-pixel-mode whole-quad-mode)
  "Evaluate CF condition test (Table 3.4): returns 1 if pixel passes, 0 otherwise."
  (declare (type r700 st) (type u8 cond valid-pixel-mode whole-quad-mode) (type u32 cf-const))
  (declare (ignore whole-quad-mode))
  (let* ((is-act (b2i (= (r700-active st) +r700-active+)))
         (base (if (/= valid-pixel-mode 0)
                   (b2i (and (/= is-act 0) (/= (r700-valid st) 0)))
                   is-act)))
    (declare (type u8 is-act base))
    (case cond
      (0 base)                                           ; CF_COND_ACTIVE
      (1 0)                                              ; CF_COND_FALSE
      (2 (let ((b (logand (ash (r700-bool-const st) (- (the s32 (logand cf-const 31)))) 1)))
           (declare (type u32 b))
           (b2i (and (/= base 0) (/= b 0)))))            ; CF_COND_BOOL
      (3 (let ((b (logand (ash (r700-bool-const st) (- (the s32 (logand cf-const 31)))) 1)))
           (declare (type u32 b))
           (b2i (and (/= base 0) (= b 0)))))             ; CF_COND_NOT_BOOL
      (t 0))))

(defun r700-stk-push-branch (st)
  "Push current active state as a branch frame onto ST's CF stack; returns 1 on ok, 0 on overflow."
  (declare (type r700 st))
  (let ((sp (r700-sp st)))
    (declare (type u32 sp))
    (if (>= sp +r700-stack-max+)
        0
        (progn
          (setf (aref (r700-stk-kind st) sp) +r700-stk-branch+
                (aref (r700-stk-active st) sp) (r700-active st)
                (r700-sp st) (+ sp 1))
          1))))

(defun r700-stk-push-loop (st)
  "Push current active state and loop registers as a loop frame onto ST's CF stack."
  (declare (type r700 st))
  (let ((sp (r700-sp st)))
    (declare (type u32 sp))
    (if (>= sp +r700-stack-max+)
        0
        (progn
          (setf (aref (r700-stk-kind st) sp) +r700-stk-loop+
                (aref (r700-stk-active st) sp) (r700-active st)
                (aref (r700-stk-al st) sp) (r700-al st)
                (aref (r700-stk-loop-rem st) sp) (r700-cur-loop-rem st)
                (aref (r700-stk-loop-step st) sp) (r700-cur-loop-step st)
                (aref (r700-stk-flags st) sp) (logior (r700-cur-loop-dx10 st)
                                                      (ash (r700-cur-loop-has-al st) 1))
                (r700-sp st) (+ sp 1))
          1))))

(defun r700-stk-push-call (st ret-pc)
  "Push current call frame (RET-PC, active, call-depth, in-fs) onto ST's CF stack."
  (declare (type r700 st) (type u32 ret-pc))
  (let ((sp (r700-sp st)))
    (declare (type u32 sp))
    (if (>= sp +r700-stack-max+)
        0
        (progn
          (setf (aref (r700-stk-kind st) sp) +r700-stk-call+
                (aref (r700-stk-active st) sp) (r700-active st)
                (aref (r700-stk-ret-pc st) sp) ret-pc
                (aref (r700-stk-call-depth st) sp) (r700-call-depth st)
                (aref (r700-stk-flags st) sp) (r700-in-fs st)
                (r700-sp st) (+ sp 1))
          1))))

(defun r700-stk-pop-n (st count)
  "Pop COUNT branch/active frames from ST's CF stack, updating active state to the last popped entry."
  (declare (type r700 st) (type u32 count))
  (dotimes (i count)
    (let ((sp (r700-sp st)))
      (declare (type u32 sp))
      (when (= sp 0) (return-from r700-stk-pop-n 0))
      (let ((top (- sp 1)))
        (declare (type u32 top))
        (setf (r700-active st) (aref (r700-stk-active st) top)
              (aref (r700-stk-kind st) top) +r700-stk-empty+
              (r700-sp st) top))))
  1)

(defun r700-stk-unwind-to-loop (st)
  "Unwind any branch frames above the innermost loop frame (keeping the loop frame itself)."
  (declare (type r700 st))
  (loop while (> (r700-sp st) 0)
        do (let ((top (- (r700-sp st) 1)))
             (declare (type u32 top))
             (when (= (aref (r700-stk-kind st) top) +r700-stk-loop+)
               (return))
             (setf (aref (r700-stk-kind st) top) +r700-stk-empty+
                   (r700-sp st) top)))
  nil)

(defun r700-stk-top-active (st)
  "Return the saved active state of the top stack entry, or +R700-ACTIVE+ if the stack is empty."
  (declare (type r700 st))
  (let ((sp (r700-sp st)))
    (declare (type u32 sp))
    (if (= sp 0)
        +r700-active+
        (aref (r700-stk-active st) (- sp 1)))))

(defun r700-do-else-invert (st)
  "Invert active <-> inactive-branch if the lane was active as of the last surviving PUSH."
  (declare (type r700 st))
  (when (= (r700-stk-top-active st) +r700-active+)
    (let ((cur (r700-active st)))
      (declare (type u8 cur))
      (cond ((= cur +r700-active+) (setf (r700-active st) +r700-inactive-branch+))
            ((= cur +r700-inactive-branch+) (setf (r700-active st) +r700-active+)))))
  nil)

;;; ---- exports (EXPORT, EXPORT_DONE, MEM_*) -------------------------------------------------------

(defun r700-exp-swizzle-elem (st gpr sel)
  (declare (type r700 st) (type u32 gpr) (type u8 sel))
  (case sel
    (0 (r700-gpr-get st gpr 0))
    (1 (r700-gpr-get st gpr 1))
    (2 (r700-gpr-get st gpr 2))
    (3 (r700-gpr-get st gpr 3))
    (4 +r700-f32-zero+)
    (5 +r700-f32-one+)
    (t 0)))

(defun r700-exec-export-swiz (st w0 w1)
  "Execute CF_INST_EXPORT / CF_INST_EXPORT_DONE (PIXEL, POS, PARAM)."
  (declare (type r700 st) (type u32 w0 w1))
  (let* ((abase (r700-field cf_alloc_export_word0 array_base w0))
         (etype (r700-field cf_alloc_export_word0 type w0))
         (rw-gpr (r700-field cf_alloc_export_word0 rw_gpr w0))
         (rw-rel (r700-field cf_alloc_export_word0 rw_rel w0))
         (sx (r700-field cf_alloc_export_word1_swiz sel_x w1))
         (sy (r700-field cf_alloc_export_word1_swiz sel_y w1))
         (sz (r700-field cf_alloc_export_word1_swiz sel_z w1))
         (sw (r700-field cf_alloc_export_word1_swiz sel_w w1))
         (burst (+ (r700-field cf_alloc_export_word1 burst_count w1) 1))
         (vpm (r700-field cf_alloc_export_word1 valid_pixel_mode w1))
         (wqm (r700-field cf_alloc_export_word1 whole_quad_mode w1)))
    (declare (type u32 abase rw-gpr burst)
             (type u8 etype rw-rel sx sy sz sw vpm wqm))
    (when (/= (r700-cf-cond-pass st 0 0 vpm wqm) 0)
      (dotimes (b burst)
        (let* ((eff-gpr (if (/= rw-rel 0) (+ (the s32 rw-gpr) (r700-al st) (the s32 b))
                            (+ (the s32 rw-gpr) (the s32 b))))
               (gpr (if (and (>= eff-gpr 0) (< eff-gpr +r700-gprs+)) (wrap 32 eff-gpr) 0))
               (slot (+ abase b)))
          (declare (type s32 eff-gpr) (type u32 gpr slot))
          (cond
            ;; EXPORT_PIXEL (0): MRT0..7 or CF_PIXEL_Z (61)
            ((= etype 0)
             (cond
               ((< slot +r700-exp-pix-max+)
                (let ((arr (r700-exp-pix st)) (off (* slot 4)))
                  (declare (type u32 off))
                  (setf (r700-exp-pix-mask st) (logior (r700-exp-pix-mask st) (ash 1 slot)))
                  (when (/= sx 7) (setf (aref arr off) (r700-exp-swizzle-elem st gpr sx)))
                  (when (/= sy 7) (setf (aref arr (+ off 1)) (r700-exp-swizzle-elem st gpr sy)))
                  (when (/= sz 7) (setf (aref arr (+ off 2)) (r700-exp-swizzle-elem st gpr sz)))
                  (when (/= sw 7) (setf (aref arr (+ off 3)) (r700-exp-swizzle-elem st gpr sw)))))
               ((= slot 61)
                (when (/= sx 7)
                  (setf (r700-exp-z st) (r700-exp-swizzle-elem st gpr sx)
                        (r700-exp-z-written st) 1)))))
            ;; EXPORT_POS (1): POS0..3 (array_base 60..63)
            ((= etype 1)
             (when (and (>= slot 60) (< slot 64))
               (let* ((pos (- slot 60))
                      (arr (r700-exp-pos st))
                      (off (* pos 4)))
                 (declare (type u32 pos off))
                 (setf (r700-exp-pos-mask st) (logior (r700-exp-pos-mask st) (ash 1 pos)))
                 (when (/= sx 7) (setf (aref arr off) (r700-exp-swizzle-elem st gpr sx)))
                 (when (/= sy 7) (setf (aref arr (+ off 1)) (r700-exp-swizzle-elem st gpr sy)))
                 (when (/= sz 7) (setf (aref arr (+ off 2)) (r700-exp-swizzle-elem st gpr sz)))
                 (when (/= sw 7) (setf (aref arr (+ off 3)) (r700-exp-swizzle-elem st gpr sw))))))
            ;; EXPORT_PARAM (2): PARAM0..31 (array_base 0..31)
            ((= etype 2)
             (when (< slot +r700-exp-param-max+)
               (let ((arr (r700-exp-param st)) (off (* slot 4)))
                 (declare (type u32 off))
                 (setf (r700-exp-param-mask st)
                       (wrap 32 (logior (r700-exp-param-mask st) (ash 1 slot))))
                 (when (/= sx 7) (setf (aref arr off) (r700-exp-swizzle-elem st gpr sx)))
                 (when (/= sy 7) (setf (aref arr (+ off 1)) (r700-exp-swizzle-elem st gpr sy)))
                 (when (/= sz 7) (setf (aref arr (+ off 2)) (r700-exp-swizzle-elem st gpr sz)))
                 (when (/= sw 7) (setf (aref arr (+ off 3)) (r700-exp-swizzle-elem st gpr sw)))))))))))
  nil)

(defun r700-exec-export-mem (st cf-inst w0 w1)
  "Execute CF_INST_MEM_{SCRATCH,REDUCTION,STREAM0..3,RING,EXPORT} writes."
  (declare (type r700 st) (type u32 cf-inst w0 w1))
  (let* ((abase (r700-field cf_alloc_export_word0 array_base w0))
         (etype (r700-field cf_alloc_export_word0 type w0))
         (rw-gpr (r700-field cf_alloc_export_word0 rw_gpr w0))
         (rw-rel (r700-field cf_alloc_export_word0 rw_rel w0))
         (idx-gpr (r700-field cf_alloc_export_word0 index_gpr w0))
         (esize (+ (r700-field cf_alloc_export_word0 elem_size w0) 1))
         (asize (r700-field cf_alloc_export_word1_buf array_size w1))
         (cmask (r700-field cf_alloc_export_word1_buf comp_mask w1))
         (burst (+ (r700-field cf_alloc_export_word1 burst_count w1) 1))
         (vpm (r700-field cf_alloc_export_word1 valid_pixel_mode w1))
         (wqm (r700-field cf_alloc_export_word1 whole_quad_mode w1))
         (mkind (cond ((= cf-inst 36) 0)                 ; MEM_SCRATCH
                      ((= cf-inst 37) 1)                 ; MEM_REDUCTION
                      ((= cf-inst 58) 2)                 ; MEM_EXPORT
                      (t 3))))                           ; MEM_STREAM0..3 / MEM_RING
    (declare (type u32 abase rw-gpr idx-gpr esize asize burst)
             (type u8 etype rw-rel cmask vpm wqm mkind))
    (when (/= (r700-cf-cond-pass st 0 0 vpm wqm) 0)
      (let* ((use-idx (b2i (= etype 1)))
             (ioff (if (/= use-idx 0) (r700-gpr-get st idx-gpr 0) 0))
             (first-dw (* (+ abase ioff) esize))
             (max-dw (* (+ abase asize 1) esize)))
        (declare (type u8 use-idx) (type u32 ioff first-dw max-dw))
        (dotimes (b burst)
          (let* ((eff-gpr (if (/= rw-rel 0) (+ (the s32 rw-gpr) (r700-al st) (the s32 b))
                              (+ (the s32 rw-gpr) (the s32 b))))
                 (gpr (if (and (>= eff-gpr 0) (< eff-gpr +r700-gprs+)) (wrap 32 eff-gpr) 0))
                 (base-dw (+ first-dw (* b esize))))
            (declare (type s32 eff-gpr) (type u32 gpr base-dw))
            (dotimes (c esize)
              (when (and (< (+ base-dw c) max-dw)
                         (/= (logand cmask (ash 1 c)) 0))
                (r700-mem-write st mkind (+ base-dw c) (r700-gpr-get st gpr c)))))))))
  nil)

;;; ---- single CF instruction step & program runner ------------------------------------------------

(defun r700-step (st)
  "Execute one 64-bit CF instruction at ST's PC. Returns current status (+R700-STATUS-*+)."
  (declare (type r700 st))
  (when (/= (r700-status st) +r700-status-running+)
    (return-from r700-step (r700-status st)))
  (let* ((pc (r700-pc st))
         (dw (* pc 2))
         (plen (r700-prog-len st)))
    (declare (type u32 pc dw plen))
    (when (>= (+ dw 1) plen)
      (r700-fault st 0 0)
      (return-from r700-step +r700-status-fault+))
    (let* ((prog (r700-prog st))
           (w0 (aref prog dw))
           (w1 (aref prog (+ dw 1)))
           (kind (r700-cf-kind w1))
           (next-pc (+ pc 1))
           (eop 0))
      (declare (type u32 w0 w1 next-pc) (type s32 kind) (type u8 eop))
      (setf (r700-steps st) (+ (r700-steps st) 1))
      (cond
        ;; Mesa/Latte CF_WORD1 extensions not in AMD's table (README.md: 25 END_PROGRAM, 27..29 *_ACK)
        ((= kind -1)
         (let ((raw-inst (r700-field cf_word1 cf_inst w1)))
           (declare (type u32 raw-inst))
           (cond
             ((= raw-inst 25)                            ; END_PROGRAM
              (setf (r700-status st) +r700-status-ended+))
             ((or (= raw-inst 27) (= raw-inst 28) (= raw-inst 29))
              (let* ((addr (r700-field cf_word0 addr w0))
                     (cnt (logior (r700-field cf_word1 count w1)
                                  (ash (r700-field cf_word1 count_3 w1) 3)))
                     (vpm (r700-field cf_word1 valid_pixel_mode w1))
                     (wqm (r700-field cf_word1 whole_quad_mode w1)))
                (declare (type u32 addr cnt) (type u8 vpm wqm))
                (setq eop (r700-field cf_word1 end_of_program w1))
                (when (/= (r700-cf-cond-pass st 0 0 vpm wqm) 0)
                  (if (= raw-inst 27)
                      (r700-exec-tex-clause st addr cnt)
                      (r700-exec-vtx-clause st addr cnt)))))
             (t
              (r700-refuse st -1 w0 w1)))))
        ;; Kind 1: CF_ALU_WORD0 / CF_ALU_WORD1 (ALU, ALU_PUSH_BEFORE, ALU_POP*, ALU_CONTINUE, ALU_BREAK, ALU_ELSE_AFTER)
        ((= kind 1)
         (let* ((cf-inst (r700-field cf_alu_word1 cf_inst w1))
                (addr (r700-field cf_alu_word0 addr w0))
                (cnt (r700-field cf_alu_word1 count w1))
                (kb0 (r700-field cf_alu_word0 kcache_bank0 w0))
                (km0 (r700-field cf_alu_word0 kcache_mode0 w0))
                (ka0 (r700-field cf_alu_word1 kcache_addr0 w1))
                (kb1 (r700-field cf_alu_word0 kcache_bank1 w0))
                (km1 (r700-field cf_alu_word1 kcache_mode1 w1))
                (ka1 (r700-field cf_alu_word1 kcache_addr1 w1)))
           (declare (type u32 cf-inst addr cnt ka0 ka1) (type u8 kb0 km0 kb1 km1))
           ;; ALU_PUSH_BEFORE (9) and ALU_ELSE_AFTER (15) push current active state before clause
           (when (or (= cf-inst 9) (= cf-inst 15))
             (when (= (r700-stk-push-branch st) 0)
               (r700-fault st w0 w1)
               (return-from r700-step +r700-status-fault+)))
           (let ((ok (r700-exec-alu-clause st cf-inst addr cnt kb0 km0 ka0 kb1 km1 ka1)))
             (declare (type u8 ok))
             (when (= ok 0)
               (return-from r700-step (r700-status st))))
           ;; Post-clause stack actions
           (case cf-inst
             (10 (when (= (r700-stk-pop-n st 1) 0) (r700-fault st w0 w1))) ; ALU_POP_AFTER
             (11 (when (= (r700-stk-pop-n st 2) 0) (r700-fault st w0 w1))) ; ALU_POP2_AFTER
             (15 (r700-do-else-invert st)))))                              ; ALU_ELSE_AFTER
        ;; Kind 2: CF_ALLOC_EXPORT_WORD0 / WORD1 (EXPORT, EXPORT_DONE, MEM_*)
        ((= kind 2)
         (let ((cf-inst (r700-field cf_alloc_export_word1 cf_inst w1)))
           (declare (type u32 cf-inst))
           (setq eop (r700-field cf_alloc_export_word1 end_of_program w1))
           (case cf-inst
             ((39 40) (r700-exec-export-swiz st w0 w1))
             ((32 33 34 35 36 37 38 58) (r700-exec-export-mem st cf-inst w0 w1))
             (t (r700-refuse st (r700-cf-op w1) w0 w1)))))
        ;; Kind 0: CF_WORD0 / CF_WORD1 (branches, loops, calls, fetch clauses, sync, kill, nop)
        (t
         (let* ((cf-inst (r700-field cf_word1 cf_inst w1))
                (addr (r700-field cf_word0 addr w0))
                (pop-cnt (r700-field cf_word1 pop_count w1))
                (cf-const (r700-field cf_word1 cf_const w1))
                (cond-code (r700-field cf_word1 cond w1))
                (cnt (logior (r700-field cf_word1 count w1)
                             (ash (r700-field cf_word1 count_3 w1) 3)))
                (call-cnt (r700-field cf_word1 call_count w1))
                (vpm (r700-field cf_word1 valid_pixel_mode w1))
                (wqm (r700-field cf_word1 whole_quad_mode w1)))
           (declare (type u32 cf-inst addr pop-cnt cf-const cnt call-cnt)
                    (type u8 cond-code vpm wqm))
           (setq eop (r700-field cf_word1 end_of_program w1))
           (case cf-inst
             (0 nil)                                     ; CF_INST_NOP
             (1                                          ; CF_INST_TEX
              (when (/= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                (r700-exec-tex-clause st addr cnt)))
             ((2 3)                                      ; CF_INST_VTX / CF_INST_VTX_TC
              (when (/= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                (r700-exec-vtx-clause st addr cnt)))
             ((4 6 7)                                    ; LOOP_START / LOOP_START_DX10 / LOOP_START_NO_AL
              (let* ((is-dx10 (b2i (= cf-inst 6)))
                     (has-al (b2i (= cf-inst 4)))
                     (lcnt (if (< cf-const +r700-loop-consts+) (aref (r700-loop-count st) cf-const) 0))
                     (linit (if (< cf-const +r700-loop-consts+) (aref (r700-loop-init st) cf-const) 0))
                     (lstep (if (< cf-const +r700-loop-consts+) (aref (r700-loop-step st) cf-const) 0))
                     (pass (b2i (and (/= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                                     (or (/= is-dx10 0) (> lcnt 0))))))
                (declare (type u8 is-dx10 has-al pass) (type u32 lcnt) (type s32 linit lstep))
                (if (= pass 0)
                    (progn
                      (when (= (r700-stk-pop-n st pop-cnt) 0) (r700-fault st w0 w1))
                      (setq next-pc addr))
                    (if (= (r700-stk-push-loop st) 0)
                        (r700-fault st w0 w1)
                        (progn
                          (setf (r700-cur-loop-rem st) lcnt
                                (r700-cur-loop-step st) lstep
                                (r700-cur-loop-dx10 st) is-dx10
                                (r700-cur-loop-has-al st) has-al)
                          (when (/= has-al 0)
                            (setf (r700-al st) linit)))))))
             (5                                          ; CF_INST_LOOP_END
              ;; Reactivate pixels that executed CONTINUE in this iteration
              (when (= (r700-active st) +r700-inactive-continue+)
                (setf (r700-active st) +r700-active+))
              (let ((still-in 0))
                (declare (type u8 still-in))
                (when (and (/= (r700-active st) +r700-inactive-break+)
                           (/= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0))
                  (if (/= (r700-cur-loop-dx10 st) 0)
                      (setq still-in 1)
                      (when (> (r700-cur-loop-rem st) 1)
                        (setf (r700-cur-loop-rem st) (- (r700-cur-loop-rem st) 1))
                        (setq still-in 1))))
                (if (/= still-in 0)
                    (progn
                      (when (/= (r700-cur-loop-has-al st) 0)
                        (setf (r700-al st) (+ (r700-al st) (r700-cur-loop-step st))))
                      (setq next-pc addr))
                    (let ((sp (r700-sp st)))
                      (declare (type u32 sp))
                      (if (= sp 0)
                          (r700-fault st w0 w1)
                          (let ((top (- sp 1)))
                            (declare (type u32 top))
                            (setf (r700-active st) (aref (r700-stk-active st) top)
                                  (r700-al st) (aref (r700-stk-al st) top)
                                  (r700-cur-loop-rem st) (aref (r700-stk-loop-rem st) top)
                                  (r700-cur-loop-step st) (aref (r700-stk-loop-step st) top)
                                  (r700-cur-loop-dx10 st) (logand (aref (r700-stk-flags st) top) 1)
                                  (r700-cur-loop-has-al st) (logand (ash (aref (r700-stk-flags st) top) -1) 1)
                                  (aref (r700-stk-kind st) top) +r700-stk-empty+
                                  (r700-sp st) top)))))))
             (8                                          ; CF_INST_LOOP_CONTINUE
              (when (/= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                (setf (r700-active st) +r700-inactive-continue+))
              (when (/= (r700-active st) +r700-active+)
                (r700-stk-unwind-to-loop st)
                (setq next-pc addr)))
             (9                                          ; CF_INST_LOOP_BREAK
              (when (/= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                (setf (r700-active st) +r700-inactive-break+))
              (when (/= (r700-active st) +r700-active+)
                (r700-stk-unwind-to-loop st)
                (setq next-pc addr)))
             (10                                         ; CF_INST_JUMP
              (when (= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                (when (= (r700-stk-pop-n st pop-cnt) 0) (r700-fault st w0 w1))
                (setq next-pc addr)))
             (11                                         ; CF_INST_PUSH
              (if (= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                  (progn
                    (when (= (r700-stk-pop-n st pop-cnt) 0) (r700-fault st w0 w1))
                    (setq next-pc addr))
                  (when (= (r700-stk-push-branch st) 0)
                    (r700-fault st w0 w1))))
             (12                                         ; CF_INST_PUSH_ELSE
              (if (= (r700-stk-push-branch st) 0)
                  (r700-fault st w0 w1)
                  (when (= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                    (when (= (r700-active st) +r700-active+)
                      (setf (r700-active st) +r700-inactive-branch+))
                    (setq next-pc addr))))
             (13                                         ; CF_INST_ELSE
              (when (= (r700-stk-pop-n st pop-cnt) 0)
                (r700-fault st w0 w1))
              (when (= (r700-status st) +r700-status-running+)
                (r700-do-else-invert st)
                (when (= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                  (when (= (r700-active st) +r700-active+)
                    (setf (r700-active st) +r700-inactive-branch+))
                  (setq next-pc addr))))
             (14                                         ; CF_INST_POP
              (if (= (r700-stk-pop-n st pop-cnt) 0)
                  (r700-fault st w0 w1)
                  (when (and (/= vpm 0) (= (r700-valid st) 0) (= (r700-active st) +r700-active+))
                    (setf (r700-active st) +r700-inactive-branch+))))
             (15                                         ; CF_INST_POP_JUMP
              (if (= (r700-stk-pop-n st pop-cnt) 0)
                  (r700-fault st w0 w1)
                  (when (= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                    (setq next-pc addr))))
             (16                                         ; CF_INST_POP_PUSH
              (if (= (r700-stk-pop-n st pop-cnt) 0)
                  (r700-fault st w0 w1)
                  (if (= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                      (setq next-pc addr)
                      (when (= (r700-stk-push-branch st) 0) (r700-fault st w0 w1)))))
             (17                                         ; CF_INST_POP_PUSH_ELSE
              (if (= (r700-stk-pop-n st pop-cnt) 0)
                  (r700-fault st w0 w1)
                  (if (= (r700-stk-push-branch st) 0)
                      (r700-fault st w0 w1)
                      (when (= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                        (when (= (r700-active st) +r700-active+)
                          (setf (r700-active st) +r700-inactive-branch+))
                        (setq next-pc addr)))))
             (18                                         ; CF_INST_CALL
              (when (and (/= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                         (<= (+ (r700-call-depth st) call-cnt) +r700-max-call-depth+))
                (if (= (r700-stk-push-call st next-pc) 0)
                    (r700-fault st w0 w1)
                    (progn
                      (setf (r700-call-depth st) (+ (r700-call-depth st) call-cnt))
                      (setq next-pc addr)))))
             (19                                         ; CF_INST_CALL_FS
              (when (and (/= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                         (<= (+ (r700-call-depth st) call-cnt) +r700-max-call-depth+))
                (if (= (r700-stk-push-call st next-pc) 0)
                    (r700-fault st w0 w1)
                    (progn
                      (setf (r700-call-depth st) (+ (r700-call-depth st) call-cnt)
                            (r700-in-fs st) 1)
                      (setq next-pc (r700-fs-addr st))))))
             (20                                         ; CF_INST_RETURN
              (let ((sp (r700-sp st)))
                (declare (type u32 sp))
                (if (or (= sp 0) (/= (aref (r700-stk-kind st) (- sp 1)) +r700-stk-call+))
                    (r700-fault st w0 w1)
                    (let ((top (- sp 1)))
                      (declare (type u32 top))
                      (setq next-pc (aref (r700-stk-ret-pc st) top))
                      (setf (r700-active st) (aref (r700-stk-active st) top)
                            (r700-call-depth st) (aref (r700-stk-call-depth st) top)
                            (r700-in-fs st) (aref (r700-stk-flags st) top)
                            (aref (r700-stk-kind st) top) +r700-stk-empty+
                            (r700-sp st) top)))))
             (21                                         ; CF_INST_EMIT_VERTEX
              (when (/= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                (setf (r700-emit-count st) (+ (r700-emit-count st) 1))))
             (22                                         ; CF_INST_EMIT_CUT_VERTEX
              (when (/= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                (setf (r700-emit-count st) (+ (r700-emit-count st) 1)
                      (r700-cut-count st) (+ (r700-cut-count st) 1))))
             (23                                         ; CF_INST_CUT_VERTEX
              (when (/= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                (setf (r700-cut-count st) (+ (r700-cut-count st) 1))))
             (24                                         ; CF_INST_KILL
              (when (/= (r700-cf-cond-pass st cond-code cf-const vpm wqm) 0)
                (setf (r700-valid st) 0
                      (r700-active st) +r700-inactive-branch+)
                (setq next-pc addr)))
             (26 nil)                                    ; CF_INST_WAIT_ACK
             (t (r700-refuse st (r700-cf-op w1) w0 w1))))))
      ;; Advance PC and check END_OF_PROGRAM
      (when (= (r700-status st) +r700-status-running+)
        (setf (r700-pc st) next-pc)
        (when (/= eop 0)
          (setf (r700-status st) +r700-status-ended+)))
      (r700-status st))))

(defun r700-run (st &optional (limit 10000))
  "Run CF instructions on ST until END_OF_PROGRAM, refusal, fault, or LIMIT steps."
  (declare (type r700 st) (type u32 limit))
  (setf (r700-status st) +r700-status-running+
        (r700-steps st) 0
        (r700-bad-op st) -1
        (r700-bad-w0 st) 0
        (r700-bad-w1 st) 0)
  (let ((s +r700-status-running+))
    (declare (type u8 s))
    (dotimes (i limit (progn (setf (r700-status st) +r700-status-limit+) +r700-status-limit+))
      (setq s (r700-step st))
      (when (/= s +r700-status-running+)
        (return s)))))
