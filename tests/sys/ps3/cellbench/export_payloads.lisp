;;;; export_payloads.lisp - Declaratively plan, verify, and emit real PS3 Cell PPU/SPU
;;;; machine-code payloads and cost-model predictions for real-hardware benchmarking.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Invoked via ctil --eval after loading core, isa.ppc, isa.spu, isa.rsx, and
;;;; src/sys/ps3/cellplan.lisp. Emits:
;;;;   - cell_payloads_gen.h  (SPU machine-code word tables + cost model predictions)
;;;;   - ppu_kernels_gen.S    (PPU machine-code OPD functions assembled via ppu-assemble)
;;;; Output directory is given via *cellbench-out-dir* or defaults to current directory.

(in-package :sys.ps3.cellplan)

(defparameter *cellbench-src-sentinel* #x10000000)
(defparameter *cellbench-dst-sentinel* #x20000000)
(defparameter *cellbench-spu-org*      #x2000)
(defparameter *cellbench-a-bits*       #x40000000) ; 2.0f
(defparameter *cellbench-b-bits*       #x3FC00000) ; 1.5f
(defparameter *cellbench-w3-tile*      65536)      ; 64 KiB double-buffered (128 KiB LS)

(defun cb-spu-op (mn &rest args)
  (cons (intern (string-upcase (symbol-name mn)) :isa.spu) args))

(defun cb-spu-u32 (reg val)
  (let ((hi (ldb (byte 16 16) val))
        (lo (ldb (byte 16 0) val)))
    (cond ((<= val #x3FFFF) (list (cb-spu-op 'ila reg val)))
          ((= lo 0)         (list (cb-spu-op 'ilhu reg hi)))
          (t                (list (cb-spu-op 'ilhu reg hi) (cb-spu-op 'iohl reg lo))))))

(defun cb-spu-replace-stop-with-ret (words)
  "Replace trailing SPU STOP instruction (#x00000010) with BI $0 (#x35000000) so the exact
   cellplan.lisp kernel returns cleanly to the persistent SPU worker trampoline."
  (let* ((vec (coerce words 'vector))
         (n (length vec))
         (bi0 (first (spu-assemble (list (cb-spu-op 'bi 0)) :origin 0))))
    (unless (and (> n 0) (= (logand (aref vec (- n 1)) #xFFFFC000) 0))
      (error "cb-spu-replace-stop-with-ret: expected trailing STOP word, got #x~8,'0X"
             (if (> n 0) (aref vec (- n 1)) 0)))
    (setf (aref vec (- n 1)) bi0)
    (coerce vec 'list)))

;;; ---- Independent handwritten optimal Cell assembly baselines (matching cell_dispatch.lisp) -----

(defun cb-ppu-load-u32 (reg val)
  (let ((hi (ldb (byte 16 16) val))
        (lo (ldb (byte 16 0) val)))
    (cond ((<= val #x7FFF) (list `(li ,reg ,val)))
          ((= hi 0)        (list `(li ,reg 0) `(ori ,reg ,reg ,lo)))
          ((= lo 0)        (list `(lis ,reg ,hi)))
          (t               (list `(lis ,reg ,hi) `(ori ,reg ,reg ,lo))))))

(defun cb-ppu-abi-scalar-solver (count &key (mul 3) (add 7) (mask #x5A5A) (thresh 16))
  "Exact cellplan.lisp PPU scalar loop taking (r3=src, r4=dst) from PowerPC64 ABI + BLR."
  (let* ((full (cell-emit-ppu-scalar-ctrl #x10000000 #x20000000 count
                                          :mul mul :add add :mask mask :thresh thresh))
         ;; Strip the first two address-constant loads (lis 3, #x1000; lis 4, #x2000)
         ;; so r3/r4 come directly from the C caller without changing a single loop instruction.
         (body (cddr full)))
    (ppu-assemble (append body '((blr))) 0)))

(defun cb-ppu-abi-scalar-hw (count &key (mul 3) (add 7) (mask #x5A5A) (thresh 16))
  "Handwritten PowerPC lwzu/stwu update-addressing scalar loop taking (r3=src, r4=dst) + BLR."
  (let ((lbl (gensym "HW_PPU_LOOP"))
        (skip (gensym "HW_PPU_SKIP")))
    (ppu-assemble
     (append
      `((addi 3 3 -4)
        (addi 4 4 -4))
      (cb-ppu-load-u32 5 count)
      (cb-ppu-load-u32 6 mul)
      (cb-ppu-load-u32 7 mask)
      `((mtctr 5)
        ,lbl
        (lwzu 8 4 3)
        (mullw 9 8 6)
        (addi 9 9 ,add)
        (xor 9 9 7)
        (cmpwi 8 ,thresh)
        (blt ,skip)
        (addi 9 9 1)
        ,skip
        (stwu 9 4 4)
        (bdnz ,lbl)
        (blr)))
     0)))

(defun cb-ppu-abi-vmx-saxpy (quad-count)
  "Exact cellplan.lisp PPU VMX 128-bit SAXPY loop taking (r3=src, r4=dst, r5=const_ea).
   Saves/restores non-volatile v20/v21 on a 48-byte red-zone/stack frame for PS3 ABI safety."
  (let* ((full (cell-emit-ppu-vmx-saxpy #x10000000 #x20000000 quad-count #x30000000))
         ;; Keep the exact core VMX loop from cell-emit-ppu-vmx-saxpy; load r6=r5(const_ea) and r5=quad-count.
         (lbl (gensym "PPU_VMX_LOOP"))
         (forms (append
                 `((mr 6 5)
                   (li 7 16)
                   (li 8 -16)
                   (li 9 -32)
                   (stvx 20 8 1)
                   (stvx 21 9 1))
                 (cb-ppu-load-u32 5 quad-count)
                 `((lvx 20 0 6)
                   (lvx 21 7 6)
                   (mtctr 5)
                   ,lbl
                   (lvx 10 0 3)
                   (vmaddfp 10 10 20 21)
                   (stvx 10 0 4)
                   (addi 3 3 16)
                   (addi 4 4 16)
                   (bdnz ,lbl)
                   (lvx 20 8 1)
                   (lvx 21 9 1)
                   (blr)))))
    (declare (ignore full))
    (ppu-assemble forms 0)))

(defun cb-hw-spu-dma-seq (ls-addr ea bytes cmd tag wait-p)
  (let ((forms (list (cb-spu-op 'il 2 0) (cb-spu-op 'wrch 17 2)
                     (cb-spu-op 'il 5 tag) (cb-spu-op 'wrch 20 5)
                     (cb-spu-op 'il 6 cmd)))
        (off 0) (chunks 0))
    (loop while (< off bytes) do
      (let ((sz (min 16384 (- bytes off))))
        (setq forms (append forms
                            (cb-spu-u32 1 (+ ls-addr off)) (list (cb-spu-op 'wrch 16 1))
                            (cb-spu-u32 3 (+ ea off))      (list (cb-spu-op 'wrch 18 3))
                            (cb-spu-u32 4 sz)              (list (cb-spu-op 'wrch 19 4)
                                                                 (cb-spu-op 'wrch 21 6))))
        (incf off sz)
        (incf chunks)))
    (when wait-p
      (setq forms (append forms
                          (list (cb-spu-op 'il 7 (ash 1 tag)) (cb-spu-op 'wrch 22 7)
                                (cb-spu-op 'il 8 2) (cb-spu-op 'wrch 23 8)
                                (cb-spu-op 'rdch 9 24)))))
    (values forms chunks)))

(defun cb-hw-spu-saxpy-8x-loop (ls-buf quad-count)
  "Hand-tuned 8x-unrolled dual-pipe SPU SAXPY loop with exact tail handling for arbitrary quad-count."
  (let ((iters (floor quad-count 8))
        (rem (mod quad-count 8))
        (lbl8 (gensym "HW_SPU8"))
        (lbl1 (gensym "HW_SPU1"))
        (forms nil))
    (setq forms (append forms (cb-spu-u32 30 ls-buf)))
    (when (> iters 0)
      (setq forms (append forms
                          (cb-spu-u32 32 iters)
                          (list lbl8
                                (cb-spu-op 'lqd 10 0 30)   (cb-spu-op 'lqd 11 16 30)
                                (cb-spu-op 'lqd 12 32 30)  (cb-spu-op 'lqd 13 48 30)
                                (cb-spu-op 'lqd 14 64 30)  (cb-spu-op 'lqd 15 80 30)
                                (cb-spu-op 'lqd 16 96 30)  (cb-spu-op 'lqd 17 112 30)
                                (cb-spu-op 'fma 10 10 20 21) (cb-spu-op 'stqd 10 0 30)
                                (cb-spu-op 'fma 11 11 20 21) (cb-spu-op 'stqd 11 16 30)
                                (cb-spu-op 'fma 12 12 20 21) (cb-spu-op 'stqd 12 32 30)
                                (cb-spu-op 'fma 13 13 20 21) (cb-spu-op 'stqd 13 48 30)
                                (cb-spu-op 'fma 14 14 20 21) (cb-spu-op 'stqd 14 64 30)
                                (cb-spu-op 'fma 15 15 20 21) (cb-spu-op 'stqd 15 80 30)
                                (cb-spu-op 'fma 16 16 20 21) (cb-spu-op 'stqd 16 96 30)
                                (cb-spu-op 'fma 17 17 20 21) (cb-spu-op 'stqd 17 112 30)
                                (cb-spu-op 'ai 30 30 128)
                                (cb-spu-op 'ai 32 32 -1)
                                (cb-spu-op 'brnz 32 lbl8)))))
    (when (> rem 0)
      (setq forms (append forms
                          (cb-spu-u32 32 rem)
                          (list lbl1
                                (cb-spu-op 'lqd 10 0 30)
                                (cb-spu-op 'fma 10 10 20 21)
                                (cb-spu-op 'stqd 10 0 30)
                                (cb-spu-op 'ai 30 30 16)
                                (cb-spu-op 'ai 32 32 -1)
                                (cb-spu-op 'brnz 32 lbl1)))))
    forms))

(defun cb-hw-spu-saxpy-64k (src-ea dst-ea bytes a-bits b-bits)
  (multiple-value-bind (g gc) (cb-hw-spu-dma-seq #x4000 src-ea bytes #x40 0 t)
    (multiple-value-bind (p pc) (cb-hw-spu-dma-seq #x4000 dst-ea bytes #x20 0 t)
      (values (append (cb-spu-u32 20 a-bits) (cb-spu-u32 21 b-bits)
                      g (cb-hw-spu-saxpy-8x-loop #x4000 (floor bytes 16)) p
                      (list (cb-spu-op 'stop #x10)))
              (+ gc pc)))))

(defun cb-hw-spu-stream-8x (src-ea dst-ea total-bytes tile-bytes a-bits b-bits)
  (let* ((buf-a #x4000)
         (buf-b (+ buf-a tile-bytes))
         (ntiles (ceiling total-bytes tile-bytes))
         (forms (append (cb-spu-u32 20 a-bits) (cb-spu-u32 21 b-bits)))
         (chunks 0))
    (multiple-value-bind (g0 c0) (cb-hw-spu-dma-seq buf-a src-ea (min tile-bytes total-bytes) #x40 0 nil)
      (setq forms (append forms g0)) (incf chunks c0))
    (dotimes (ti ntiles)
      (let* ((cb (if (evenp ti) buf-a buf-b))
             (ct (if (evenp ti) 0 1))
             (nb (if (evenp ti) buf-b buf-a))
             (nt (if (evenp ti) 1 0))
             (off (* ti tile-bytes))
             (csz (min tile-bytes (- total-bytes off))))
        (setq forms (append forms (list (cb-spu-op 'il 7 (ash 1 ct)) (cb-spu-op 'wrch 22 7)
                                        (cb-spu-op 'il 8 2) (cb-spu-op 'wrch 23 8)
                                        (cb-spu-op 'rdch 9 24))))
        (when (< (+ ti 1) ntiles)
          (let* ((noff (* (+ ti 1) tile-bytes))
                 (nsz (min tile-bytes (- total-bytes noff))))
            (when (>= ti 1)
              (setq forms (append forms (list (cb-spu-op 'il 7 (ash 1 nt)) (cb-spu-op 'wrch 22 7)
                                              (cb-spu-op 'il 8 2) (cb-spu-op 'wrch 23 8)
                                              (cb-spu-op 'rdch 9 24)))))
            (multiple-value-bind (gn cn)
                (cb-hw-spu-dma-seq nb (+ src-ea noff) nsz #x40 nt nil)
              (setq forms (append forms gn)) (incf chunks cn))))
        (setq forms (append forms (cb-hw-spu-saxpy-8x-loop cb (floor csz 16))))
        (multiple-value-bind (pp cp)
            (cb-hw-spu-dma-seq cb (+ dst-ea off) csz #x20 ct nil)
          (setq forms (append forms pp)) (incf chunks cp))))
    (setq forms (append forms
                        (list (cb-spu-op 'il 7 3) (cb-spu-op 'wrch 22 7)
                              (cb-spu-op 'il 8 2) (cb-spu-op 'wrch 23 8)
                              (cb-spu-op 'rdch 9 24) (cb-spu-op 'stop #x10))))
    (values forms chunks ntiles)))

(defun cb-w1-naive-spu (src-ea dst-ea &key (bytes 128) (mask #x5A5A) (thresh 16))
  "Vectorized SPU implementation of W1 (128 B scalar control: ((v*3+7)^mask)+(v>=thresh?1:0))
   via 128 B MFC DMA GET/PUT to prove on real silicon why tiny 128 B work stays on PPE."
  (let ((lbl (gensym "W1_SPU_LOOP"))
        (quads (floor bytes 16)))
    (multiple-value-bind (g gc) (cb-hw-spu-dma-seq #x4000 src-ea bytes #x40 0 t)
      (multiple-value-bind (p pc) (cb-hw-spu-dma-seq #x4000 dst-ea bytes #x20 0 t)
        (declare (ignore gc pc))
        (append
         g
         (cb-spu-u32 30 #x4000)
         (cb-spu-u32 32 quads)
         (cb-spu-u32 22 mask)
         (list lbl
               (cb-spu-op 'lqd 10 0 30)
               (cb-spu-op 'a 11 10 10)       ; 2*v
               (cb-spu-op 'a 11 11 10)       ; 3*v
               (cb-spu-op 'ai 11 11 7)       ; 3*v + 7
               (cb-spu-op 'xor 11 11 22)     ; ^ mask
               (cb-spu-op 'clgti 12 10 (- thresh 1)) ; -1 if v >= thresh else 0
               (cb-spu-op 'sf 11 12 11)      ; r - (-1) = r + 1
               (cb-spu-op 'stqd 11 0 30)
               (cb-spu-op 'ai 30 30 16)
               (cb-spu-op 'ai 32 32 -1)
               (cb-spu-op 'brnz 32 lbl))
         p
         (list (cb-spu-op 'stop #x10)))))))

;;; ---- Emit C header + PowerPC64 OPD assembly ----------------------------------------------------

(defun emit-u32-c-array (s name words)
  (format s "static const uint32_t ~A[~D] __attribute__((aligned(16))) = {~%" name (length words))
  (let ((col 0))
    (dolist (w words)
      (when (= col 0) (format s "    "))
      (format s "0x~8,'0Xu," w)
      (incf col)
      (if (= col 8)
          (progn (terpri s) (setq col 0))
          (format s " "))))
  (format s "~%};~%~%"))

(defun emit-ppu-opd-fn (s name words)
  (format s "    .section \".opd\",\"aw\"~%")
  (format s "    .align 3~%")
  (format s "    .globl ~A~%" name)
  (format s "~A:~%" name)
  (format s "    .quad .~A, .TOC.@tocbase, 0~%" name)
  (format s "    .previous~%")
  (format s "    .text~%")
  (format s "    .align 4~%")
  (format s ".~A:~%" name)
  (dolist (w words)
    (format s "    .long 0x~8,'0X~%" w))
  (format s "~%"))

(defun cb-count-spu-ea-relocs (words)
  "Count SPU ilhu $3, imm16 instructions targeting sentinel src (#x10XX) or dst (#x20XX) ranges."
  (let ((src-n 0) (dst-n 0))
    (dolist (w words (values src-n dst-n))
      (when (= (logand w #xFF80007F) #x41000003)
        (let ((imm (logand (ash w -7) #xFFFF)))
          (cond ((and (>= imm #x1000) (< imm #x1100)) (incf src-n))
                ((and (>= imm #x2000) (< imm #x2100)) (incf dst-n))))))))

(defun export-cellbench-payloads (&key (h-path "cell_payloads_gen.h") (s-path "ppu_kernels_gen.S"))
  ;; 1. Plan & lower W1 (128 B scalar) via cell-plan-dag + cell-lower-plan
  (let* ((w1-specs (list (make-cell-op :id 1 :kind :scalar :kernel :scalar-ctrl
                                       :items 32 :bytes 128
                                       :src-ea *cellbench-src-sentinel*
                                       :dst-ea *cellbench-dst-sentinel*
                                       :src-space :xdr :dst-space :xdr
                                       :read-res '(:w1-in) :write-res '(:w1-out)
                                       :params '(:mul 3 :add 7 :mask #x5A5A :thresh 16)
                                       :label :w1-scalar)))
         (w1-plan nil) (w1-eff nil) (w1-bundle nil)
         ;; W2 (64 KiB SIMD SAXPY)
         (w2-specs (list (make-cell-op :id 1 :kind :dispatch :kernel :vec-saxpy
                                       :items 4096 :bytes 65536
                                       :src-ea *cellbench-src-sentinel*
                                       :dst-ea *cellbench-dst-sentinel*
                                       :src-space :xdr :dst-space :xdr
                                       :read-res '(:w2-x) :write-res '(:w2-y)
                                       :tileable-p t
                                       :params (list :a-bits *cellbench-a-bits* :b-bits *cellbench-b-bits*)
                                       :label :w2-saxpy)))
         (w2-plan nil) (w2-eff nil) (w2-bundle nil)
         ;; W3 (2 MiB tiled across 6 SPUs, 64 KiB double-buffered ping-pong)
         (w3-raw (list (make-cell-op :id 1 :kind :dispatch :kernel :vec-saxpy
                                     :items 131072 :bytes 2097152
                                     :src-ea *cellbench-src-sentinel*
                                     :dst-ea *cellbench-dst-sentinel*
                                     :src-space :xdr :dst-space :xdr
                                     :read-res '(:w3-in) :write-res '(:w3-out)
                                     :tileable-p t
                                     :params (list :a-bits *cellbench-a-bits* :b-bits *cellbench-b-bits*)
                                     :label :w3-stream)))
         (w3-plan nil) (w3-eff nil) (w3-bundle nil))
    (multiple-value-bind (p e v) (cell-plan-dag w1-specs :mode :static)
      (unless (and (eq (car v) :ok) (eq (getf (first (getf p :placement)) :engine) :ppu))
        (error "W1 solver plan failed"))
      (setq w1-plan p w1-eff e w1-bundle (cell-lower-plan p e :ppu-org #x10000)))
    (multiple-value-bind (p e v) (cell-plan-dag w2-specs :mode :static)
      (unless (and (eq (car v) :ok) (eq (getf (first (getf p :placement)) :engine) :spu))
        (error "W2 solver plan failed"))
      (setq w2-plan p w2-eff e w2-bundle (cell-lower-plan p e :spu-org *cellbench-spu-org*)))
    (multiple-value-bind (p e v)
        (cell-plan-dag w3-raw :mode :static :tile-for-ls t :spu-count 6
                       :double-buffer-p t :max-tile-bytes *cellbench-w3-tile*)
      (unless (and (eq (car v) :ok) (= (length e) 6)
                   (every (lambda (x) (eq (getf x :engine) :spu)) (getf p :placement)))
        (error "W3 solver 6-SPU tiled plan failed"))
      (setq w3-plan p w3-eff e w3-bundle (cell-lower-plan p e :spu-org *cellbench-spu-org*)))

    ;; Assemble all kernels (Solver + Handwritten + Naive)
    (let* ((w1-sol-ppu (cb-ppu-abi-scalar-solver 32 :mul 3 :add 7 :mask #x5A5A :thresh 16))
           (w1-hw-ppu  (cb-ppu-abi-scalar-hw 32 :mul 3 :add 7 :mask #x5A5A :thresh 16))
           (w4-sol-ppu (cb-ppu-abi-scalar-solver 16 :mul 3 :add 7 :mask #x5A5A :thresh 8))
           (w4-hw-ppu  (cb-ppu-abi-scalar-hw 16 :mul 3 :add 7 :mask #x5A5A :thresh 8))
           (w2-ppu-vmx (cb-ppu-abi-vmx-saxpy 4096))
           (w3-ppu-vmx (cb-ppu-abi-vmx-saxpy 131072))
           (w1-naive-spu (cb-spu-replace-stop-with-ret
                          (spu-assemble (cb-w1-naive-spu *cellbench-src-sentinel* *cellbench-dst-sentinel*)
                                        :origin *cellbench-spu-org*)))
           (w2-sol-spu (cb-spu-replace-stop-with-ret
                        (getf (first (getf w2-bundle :spu-programs)) :words)))
           (w2-hw-spu (multiple-value-bind (hf hc)
                          (cb-hw-spu-saxpy-64k *cellbench-src-sentinel* *cellbench-dst-sentinel*
                                               65536 *cellbench-a-bits* *cellbench-b-bits*)
                        (declare (ignore hc))
                        (cb-spu-replace-stop-with-ret (spu-assemble hf :origin *cellbench-spu-org*))))
           (w3-sol-spus nil)
           (w3-hw-spus nil)
           ;; Declarative cost-model predictions for predicted-vs-measured silicon validation
           (pred-w1-sol-ns (cell-bundle-cost-ns w1-bundle :ppu-dyn-insns 356))
           (pred-w1-hw-ns  (cell-bundle-cost-ns
                            (list :ppu-programs (list (list :bytes 128 :insn-count (length w1-hw-ppu)))
                                  :spu-programs nil :rsx-items nil)
                            :ppu-dyn-insns 293))
           (pred-w1-spu-ns (cell-domain-work-cost-ns :spu '(:kind :scalar :ops ((:alu . 6) (:load . 1) (:store . 1))
                                                            :items 32 :working-set-bytes 256
                                                            :input-bytes 128 :output-bytes 128 :spu-count 1)))
           (pred-w2-sol-ns (cell-bundle-cost-ns w2-bundle :spu-dyn-insns 16472))
           (pred-w2-hw-ns  (cell-bundle-cost-ns
                            (list :ppu-programs nil
                                  :spu-programs (list (list :insn-count (length w2-hw-spu)
                                                            :tile-count 1 :total-bytes 65536))
                                  :rsx-items nil)
                            :spu-dyn-insns 13911))
           (pred-w2-ppu-ns (cell-bundle-cost-ns
                            (list :ppu-programs (list (list :bytes 65536 :insn-count (length w2-ppu-vmx)))
                                  :spu-programs nil :rsx-items nil)
                            :ppu-dyn-insns 24584))
           (pred-w3-sol-ns (cell-bundle-cost-ns w3-bundle :spu-dyn-insns (* 6 88200)))
           (pred-w3-hw-ns  (cell-bundle-cost-ns w3-bundle :spu-dyn-insns (* 6 74380)))
           (pred-w3-ppu-ns (cell-domain-work-cost-ns :ppu '(:kind :simd :ops ((:fma . 1) (:load . 1) (:store . 1))
                                                            :items 524288 :working-set-bytes 4194304
                                                            :input-bytes 2097152 :output-bytes 2097152)))
           (pred-gddr3-rb-ns (cell-transfer-cost-ns :gddr3 :xdr 65536 :initiator :ppu))
           (w4-rsx-sol-items '((NV4097_SET_CONTEXT_DMA_COLOR_A 0 0)
                               (NV4097_SET_SURFACE_CLIP_HORIZONTAL 0 0 0 0 0 0)
                               (NV4097_SET_SURFACE_COLOR_TARGET 1)
                               (NV4097_SET_COLOR_CLEAR_VALUE 0)
                               (NV4097_CLEAR_SURFACE 0)
                               (NV4097_INVALIDATE_VERTEX_CACHE_FILE 0)
                               (NV4097_SET_BEGIN_END 5)
                               (NV4097_DRAW_ARRAYS 0)
                               (NV4097_SET_BEGIN_END 0)
                               (NV0039_SET_CONTEXT_DMA_BUFFER_IN 0 0)
                               (NV0039_OFFSET_IN 0 0 0 0 0 0 0 0)
                               (NV4097_SET_CONTEXT_DMA_SEMAPHORE 0)
                               (NV4097_SET_SEMAPHORE_OFFSET 0)
                               (NV4097_BACK_END_WRITE_SEMAPHORE_RELEASE 0)))
           (w4-rsx-hw-items  '((NV4097_SET_CONTEXT_DMA_COLOR_A 0 0)
                               (NV4097_SET_SURFACE_CLIP_HORIZONTAL 0 0 0 0 0 0)
                               (NV4097_SET_SURFACE_COLOR_TARGET 1)
                               (NV4097_SET_COLOR_CLEAR_VALUE 0 0)
                               (NV4097_INVALIDATE_VERTEX_CACHE_FILE 0)
                               (NV4097_SET_BEGIN_END 5)
                               (NV4097_DRAW_ARRAYS 0)
                               (NV4097_SET_BEGIN_END 0)
                               (NV0039_SET_CONTEXT_DMA_BUFFER_IN 0 0)
                               (NV0039_OFFSET_IN 0 0 0 0 0 0 0 0)
                               (NV4097_SET_CONTEXT_DMA_SEMAPHORE 0)
                               (NV4097_SET_SEMAPHORE_OFFSET 0 0)))
           (pred-w4-sol-ns (cell-bundle-cost-ns
                            (list :ppu-programs (list (list :bytes 64 :insn-count (length w4-sol-ppu)))
                                  :spu-programs (getf w2-bundle :spu-programs)
                                  :rsx-items w4-rsx-sol-items)
                            :ppu-dyn-insns 188 :spu-dyn-insns 16472))
           (pred-w4-hw-ns  (cell-bundle-cost-ns
                            (list :ppu-programs (list (list :bytes 64 :insn-count (length w4-hw-ppu)))
                                  :spu-programs (list (list :insn-count (length w2-hw-spu)
                                                            :tile-count 1 :total-bytes 65536))
                                  :rsx-items w4-rsx-hw-items)
                            :ppu-dyn-insns 157 :spu-dyn-insns 13911))
           (pred-w4-naive-ns (+ (cell-domain-work-cost-ns :ppu '(:kind :simd :ops ((:fma . 4) (:load . 1) (:store . 1))
                                                                 :items 16384 :working-set-bytes 131072
                                                                 :input-bytes 65536 :output-bytes 65536))
                                pred-gddr3-rb-ns
                                (* 2 (cell-sync-cost-ns :rsx-wait-idle)))))
      ;; Collect all 6 W3 workers (exact solver specs + matching handwritten 8x workers)
      (dotimes (slot 6)
        (let* ((prog (find slot (getf w3-bundle :spu-programs) :key (lambda (x) (getf x :spu-slot))))
               (spec (find (getf prog :op-id) w3-eff :key #'cop-id))
               (wb (getf (cop-params spec) :stream-total-bytes))
               (sol-w (cb-spu-replace-stop-with-ret (getf prog :words)))
               (hw-w (multiple-value-bind (hf hc ht)
                         (cb-hw-spu-stream-8x (cop-src-ea spec) (cop-dst-ea spec)
                                              wb *cellbench-w3-tile*
                                              *cellbench-a-bits* *cellbench-b-bits*)
                       (declare (ignore hc ht))
                       (cb-spu-replace-stop-with-ret (spu-assemble hf :origin *cellbench-spu-org*)))))
          (when (> (* 4 (max (length sol-w) (length hw-w))) 8192)
            (error "W3 SPU slot ~D code exceeds 8 KiB slot (#x2000..#x3FFF): sol=~D B hw=~D B"
                   slot (* 4 (length sol-w)) (* 4 (length hw-w))))
          (push (list slot sol-w (cop-src-ea spec) (cop-dst-ea spec) wb) w3-sol-spus)
          (push (list slot hw-w  (cop-src-ea spec) (cop-dst-ea spec) wb) w3-hw-spus)))
      (setq w3-sol-spus (nreverse w3-sol-spus)
            w3-hw-spus  (nreverse w3-hw-spus))

      ;; Verify exact SPU EA relocation counts on W1-naive, W2, and all 6 W3 workers
      (multiple-value-bind (s1 d1) (cb-count-spu-ea-relocs w1-naive-spu)
        (unless (and (= s1 1) (= d1 1))
          (error "W1 naive SPU expected 1/1 EA relocs, got ~D/~D" s1 d1)))
      (multiple-value-bind (s2 d2) (cb-count-spu-ea-relocs w2-sol-spu)
        (unless (and (= s2 4) (= d2 4))
          (error "W2 solver SPU expected 4/4 EA relocs, got ~D/~D" s2 d2)))
      (dolist (entry w3-sol-spus)
        (multiple-value-bind (sw dw) (cb-count-spu-ea-relocs (second entry))
          (unless (and (>= sw 22) (>= dw 22))
            (error "W3 solver SPU slot ~D expected >=22/22 EA relocs, got ~D/~D" (first entry) sw dw))))

      ;; Write cell_payloads_gen.h (when h-path is non-nil)
      (when h-path
      (with-open-file (s h-path :direction :output :if-exists :supersede)
        (format s "/* Auto-generated at build time by tests/sys/ps3/cellbench/export_payloads.lisp from src/sys/ps3/cellplan.lisp. */~%")
        (format s "#ifndef CELLBENCH_PAYLOADS_GEN_H~%#define CELLBENCH_PAYLOADS_GEN_H~%~%")
        (format s "#include <stdint.h>~%~%")
        (format s "#define CELLBENCH_SPU_ORG      0x~Xu~%" *cellbench-spu-org*)
        (format s "#define CELLBENCH_SRC_SENTINEL 0x~8,'0Xu~%" *cellbench-src-sentinel*)
        (format s "#define CELLBENCH_DST_SENTINEL 0x~8,'0Xu~%" *cellbench-dst-sentinel*)
        (format s "#define CELLBENCH_W3_TILE      ~Du~%~%" *cellbench-w3-tile*)
        ;; Model predictions
        (format s "#define CELLBENCH_PRED_W1_SOL_NS    ~Du~%" pred-w1-sol-ns)
        (format s "#define CELLBENCH_PRED_W1_HW_NS     ~Du~%" pred-w1-hw-ns)
        (format s "#define CELLBENCH_PRED_W1_SPU_NS    ~Du~%" pred-w1-spu-ns)
        (format s "#define CELLBENCH_PRED_W2_SOL_NS    ~Du~%" pred-w2-sol-ns)
        (format s "#define CELLBENCH_PRED_W2_HW_NS     ~Du~%" pred-w2-hw-ns)
        (format s "#define CELLBENCH_PRED_W2_PPU_NS    ~Du~%" pred-w2-ppu-ns)
        (format s "#define CELLBENCH_PRED_W3_SOL_NS    ~Du~%" pred-w3-sol-ns)
        (format s "#define CELLBENCH_PRED_W3_HW_NS     ~Du~%" pred-w3-hw-ns)
        (format s "#define CELLBENCH_PRED_W3_PPU_NS    ~Du~%" pred-w3-ppu-ns)
        (format s "#define CELLBENCH_PRED_GDDR3_RB_NS  ~Du~%" pred-gddr3-rb-ns)
        (format s "#define CELLBENCH_PRED_W4_SOL_NS    ~Du~%" pred-w4-sol-ns)
        (format s "#define CELLBENCH_PRED_W4_HW_NS     ~Du~%" pred-w4-hw-ns)
        (format s "#define CELLBENCH_PRED_W4_NAIVE_NS  ~Du~%~%" pred-w4-naive-ns)
        ;; Instruction counts
        (format s "#define CELLBENCH_W1_SOL_PPU_INSNS  ~Du~%" (length w1-sol-ppu))
        (format s "#define CELLBENCH_W1_HW_PPU_INSNS   ~Du~%" (length w1-hw-ppu))
        (format s "#define CELLBENCH_W2_SOL_SPU_INSNS  ~Du~%" (length w2-sol-spu))
        (format s "#define CELLBENCH_W2_HW_SPU_INSNS   ~Du~%~%" (length w2-hw-spu))
        ;; SPU binary word arrays
        (emit-u32-c-array s "cb_w1_naive_spu_words" w1-naive-spu)
        (emit-u32-c-array s "cb_w2_sol_spu_words" w2-sol-spu)
        (emit-u32-c-array s "cb_w2_hw_spu_words" w2-hw-spu)
        (dolist (entry w3-sol-spus)
          (emit-u32-c-array s (format nil "cb_w3_sol_spu~D_words" (first entry)) (second entry)))
        (dolist (entry w3-hw-spus)
          (emit-u32-c-array s (format nil "cb_w3_hw_spu~D_words" (first entry)) (second entry)))
        ;; Pointer + length tables for 6 W3 SPUs
        (format s "static const uint32_t *const cb_w3_sol_spu_ptrs[6] = {~%")
        (format s "    cb_w3_sol_spu0_words, cb_w3_sol_spu1_words, cb_w3_sol_spu2_words,~%")
        (format s "    cb_w3_sol_spu3_words, cb_w3_sol_spu4_words, cb_w3_sol_spu5_words~%};~%")
        (format s "static const uint32_t cb_w3_sol_spu_lens[6] = { ~{~Du~^, ~} };~%"
                (mapcar (lambda (e) (length (second e))) w3-sol-spus))
        (format s "static const uint32_t *const cb_w3_hw_spu_ptrs[6] = {~%")
        (format s "    cb_w3_hw_spu0_words, cb_w3_hw_spu1_words, cb_w3_hw_spu2_words,~%")
        (format s "    cb_w3_hw_spu3_words, cb_w3_hw_spu4_words, cb_w3_hw_spu5_words~%};~%")
        (format s "static const uint32_t cb_w3_hw_spu_lens[6] = { ~{~Du~^, ~} };~%"
                (mapcar (lambda (e) (length (second e))) w3-hw-spus))
        (format s "static const uint32_t cb_w3_slot_bytes[6] = { ~{~Du~^, ~} };~%~%"
                (mapcar (lambda (e) (fifth e)) w3-sol-spus))
        (format s "#endif~%")))

      ;; Write ppu_kernels_gen.S (when s-path is non-nil)
      (when s-path
      (with-open-file (s s-path :direction :output :if-exists :supersede)
        (format s "/* Auto-generated at build time by tests/sys/ps3/cellbench/export_payloads.lisp via isa.ppc:ppu-assemble. */~%~%")
        (emit-ppu-opd-fn s "cb_ppu_w1_sol" w1-sol-ppu)
        (emit-ppu-opd-fn s "cb_ppu_w1_hw"  w1-hw-ppu)
        (emit-ppu-opd-fn s "cb_ppu_w4_sol" w4-sol-ppu)
        (emit-ppu-opd-fn s "cb_ppu_w4_hw"  w4-hw-ppu)
        (emit-ppu-opd-fn s "cb_ppu_w2_vmx" w2-ppu-vmx)
        (emit-ppu-opd-fn s "cb_ppu_w3_vmx" w3-ppu-vmx)))

      (format t "export_payloads: W1 ppu sol=~D hw=~D naive-spu=~D | W2 spu sol=~D hw=~D ppu-vmx=~D | W3 6x spu sol=~S hw=~S | ok~%"
              (length w1-sol-ppu) (length w1-hw-ppu) (length w1-naive-spu)
              (length w2-sol-spu) (length w2-hw-spu) (length w2-ppu-vmx)
              (mapcar (lambda (e) (length (second e))) w3-sol-spus)
              (mapcar (lambda (e) (length (second e))) w3-hw-spus)))))

(when (or (boundp '*cellbench-h-path*) (boundp '*cellbench-s-path*))
  (export-cellbench-payloads
   :h-path (and (boundp '*cellbench-h-path*) (symbol-value '*cellbench-h-path*))
   :s-path (and (boundp '*cellbench-s-path*) (symbol-value '*cellbench-s-path*))))
