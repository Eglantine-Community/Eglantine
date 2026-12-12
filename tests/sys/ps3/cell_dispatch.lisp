;;;; cell_dispatch.lisp - Bidirectional Cell (PPU + 6x SPU + RSX) multi-domain passplan dispatch,
;;;; real ISA lowering, bit-exact multi-engine execution, and benchmark against handwritten Cell assembly.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.ps3.cellplan)

(defun check (what ok)
  (unless ok (error "FAILED: ~A" what)))

(defun seed-u32-array (ea count &key (seed 1))
  (dotimes (i count)
    (mem-write 32 (+ ea (* 4 i)) (logand (+ seed (* i 5)) #xFFFFFFFF))))

(defun seed-f32-dyadic (ea count)
  "Seed COUNT exact dyadic IEEE-754 f32 values (0.5, 1.0, ..., 32.0 repeating) so PPU VMX
   vmaddfp and SPU fma produce 100% bit-exact identical IEEE-754 outputs."
  (let ((lut (coerce (loop for k from 1 to 64 collect (f32-bits (* 0.5 k))) 'vector)))
    (dotimes (i count)
      (mem-write 32 (+ ea (* 4 i)) (aref lut (logand i 63))))))

(defun compare-mem32 (ea1 ea2 count label)
  (dotimes (i count)
    (let ((v1 (mem-read 32 (+ ea1 (* 4 i))))
          (v2 (mem-read 32 (+ ea2 (* 4 i)))))
      (unless (= v1 v2)
        (error "BIT MISMATCH in ~A at word ~D: #x~8,'0X vs #x~8,'0X" label i v1 v2))))
  t)

(defun clear-mem32 (ea count)
  (dotimes (i count) (mem-write 32 (+ ea (* 4 i)) 0)))

(defun seed-saxpy-consts (const-ea a-bits b-bits)
  (dotimes (i 4)
    (mem-write 32 (+ const-ea (* 4 i)) a-bits)
    (mem-write 32 (+ const-ea 16 (* 4 i)) b-bits)))

(defun make-test-rsx ()
  (let ((r (make-rsx)))
    (setf (rsx-io-base r) #x10000000
          (rsx-io-size r) #x01000000
          (rsx-control r) #x0FFFF000
          (rsx-label-base r) #x0FF00000)
    r))

;;; ---- Genuine independent handwritten Cell assembly baselines ------------------------------------
;;; Written directly in PPU/SPU/RSX assembly using hand-tuned idioms (PowerPC lwzu/stwu update
;;; loads/stores, 8x-unrolled dual-pipe SPU SAXPY, and consecutive incrementing RSX FIFO packets).

(defun hw-ppu-load-u32 (reg val)
  (let ((hi (ldb (byte 16 16) val))
        (lo (ldb (byte 16 0) val)))
    (cond ((<= val #x7FFF) (list `(li ,reg ,val)))
          ((= hi 0)        (list `(li ,reg 0) `(ori ,reg ,reg ,lo)))
          ((= lo 0)        (list `(lis ,reg ,hi)))
          (t               (list `(lis ,reg ,hi) `(ori ,reg ,reg ,lo))))))

(defun hw-ppu-scalar-ctrl (src-ea dst-ea count &key (mul 3) (add 7) (mask #x5A5A) (thresh 16))
  "Hand-tuned PowerPC scalar loop using lwzu/stwu update addressing (saves 2 addi/iter vs generic)."
  (let ((lbl (gensym "HW_PPU_LOOP"))
        (skip (gensym "HW_PPU_SKIP")))
    (append
     (hw-ppu-load-u32 3 (- src-ea 4))
     (hw-ppu-load-u32 4 (- dst-ea 4))
     (hw-ppu-load-u32 5 count)
     (hw-ppu-load-u32 6 mul)
     (hw-ppu-load-u32 7 mask)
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
       (bdnz ,lbl)))))

(defun hw-spu-op (mn &rest args)
  (cons (intern (string-upcase (symbol-name mn)) :isa.spu) args))

(defun hw-spu-u32 (reg val)
  (let ((hi (ldb (byte 16 16) val))
        (lo (ldb (byte 16 0) val)))
    (cond ((<= val #x3FFFF) (list (hw-spu-op 'ila reg val)))
          ((= lo 0)         (list (hw-spu-op 'ilhu reg hi)))
          (t                (list (hw-spu-op 'ilhu reg hi) (hw-spu-op 'iohl reg lo))))))

(defun hw-spu-dma-seq (ls-addr ea bytes cmd tag wait-p)
  "Handwritten compact 16 KiB-chunked MFC DMA command sequence."
  (let ((forms (list (hw-spu-op 'il 2 0) (hw-spu-op 'wrch 17 2)
                     (hw-spu-op 'il 5 tag) (hw-spu-op 'wrch 20 5)
                     (hw-spu-op 'il 6 cmd)))
        (off 0) (chunks 0))
    (loop while (< off bytes) do
      (let ((sz (min 16384 (- bytes off))))
        (setq forms (append forms
                            (hw-spu-u32 1 (+ ls-addr off)) (list (hw-spu-op 'wrch 16 1))
                            (hw-spu-u32 3 (+ ea off))      (list (hw-spu-op 'wrch 18 3))
                            (hw-spu-u32 4 sz)              (list (hw-spu-op 'wrch 19 4)
                                                                 (hw-spu-op 'wrch 21 6))))
        (incf off sz)
        (incf chunks)))
    (when wait-p
      (setq forms (append forms
                          (list (hw-spu-op 'il 7 (ash 1 tag)) (hw-spu-op 'wrch 22 7)
                                (hw-spu-op 'il 8 2) (hw-spu-op 'wrch 23 8)
                                (hw-spu-op 'rdch 9 24)))))
    (values forms chunks)))

(defun hw-spu-saxpy-8x-loop (ls-buf quad-count)
  "Hand-tuned 8x-unrolled dual-pipe SPU SAXPY loop (27 insns / 8 quads = 3.375 insns/quad)."
  (let ((iters (floor quad-count 8))
        (lbl (gensym "HW_SPU8")))
    (append
     (hw-spu-u32 30 ls-buf)
     (hw-spu-u32 32 iters)
     (list lbl
           (hw-spu-op 'lqd 10 0 30)   (hw-spu-op 'lqd 11 16 30)
           (hw-spu-op 'lqd 12 32 30)  (hw-spu-op 'lqd 13 48 30)
           (hw-spu-op 'lqd 14 64 30)  (hw-spu-op 'lqd 15 80 30)
           (hw-spu-op 'lqd 16 96 30)  (hw-spu-op 'lqd 17 112 30)
           (hw-spu-op 'fma 10 10 20 21) (hw-spu-op 'stqd 10 0 30)
           (hw-spu-op 'fma 11 11 20 21) (hw-spu-op 'stqd 11 16 30)
           (hw-spu-op 'fma 12 12 20 21) (hw-spu-op 'stqd 12 32 30)
           (hw-spu-op 'fma 13 13 20 21) (hw-spu-op 'stqd 13 48 30)
           (hw-spu-op 'fma 14 14 20 21) (hw-spu-op 'stqd 14 64 30)
           (hw-spu-op 'fma 15 15 20 21) (hw-spu-op 'stqd 15 80 30)
           (hw-spu-op 'fma 16 16 20 21) (hw-spu-op 'stqd 16 96 30)
           (hw-spu-op 'fma 17 17 20 21) (hw-spu-op 'stqd 17 112 30)
           (hw-spu-op 'ai 30 30 128)
           (hw-spu-op 'ai 32 32 -1)
           (hw-spu-op 'brnz 32 lbl)))))

(defun hw-spu-saxpy-64k (src-ea dst-ea bytes a-bits b-bits)
  "Hand-tuned LS-resident 8x-unrolled SPU SAXPY with 16 KiB-chunked MFC DMA."
  (multiple-value-bind (g gc) (hw-spu-dma-seq #x4000 src-ea bytes #x40 0 t)
    (multiple-value-bind (p pc) (hw-spu-dma-seq #x4000 dst-ea bytes #x20 0 t)
      (values (append (hw-spu-u32 20 a-bits) (hw-spu-u32 21 b-bits)
                      g (hw-spu-saxpy-8x-loop #x4000 (floor bytes 16)) p
                      (list (hw-spu-op 'stop #x10)))
              (+ gc pc)))))

(defun hw-spu-stream-8x (src-ea dst-ea total-bytes tile-bytes a-bits b-bits)
  "Hand-tuned double-buffered ping-pong SPU streaming kernel with 8x-unrolled compute loop."
  (let* ((buf-a #x4000)
         (buf-b (+ buf-a tile-bytes))
         (ntiles (ceiling total-bytes tile-bytes))
         (forms (append (hw-spu-u32 20 a-bits) (hw-spu-u32 21 b-bits)))
         (chunks 0))
    (multiple-value-bind (g0 c0) (hw-spu-dma-seq buf-a src-ea tile-bytes #x40 0 nil)
      (setq forms (append forms g0)) (incf chunks c0))
    (dotimes (ti ntiles)
      (let* ((cb (if (evenp ti) buf-a buf-b))
             (ct (if (evenp ti) 0 1))
             (nb (if (evenp ti) buf-b buf-a))
             (nt (if (evenp ti) 1 0))
             (off (* ti tile-bytes)))
        (setq forms (append forms (list (hw-spu-op 'il 7 (ash 1 ct)) (hw-spu-op 'wrch 22 7)
                                        (hw-spu-op 'il 8 2) (hw-spu-op 'wrch 23 8)
                                        (hw-spu-op 'rdch 9 24))))
        (when (< (+ ti 1) ntiles)
          (when (>= ti 1)
            (setq forms (append forms (list (hw-spu-op 'il 7 (ash 1 nt)) (hw-spu-op 'wrch 22 7)
                                            (hw-spu-op 'il 8 2) (hw-spu-op 'wrch 23 8)
                                            (hw-spu-op 'rdch 9 24)))))
          (multiple-value-bind (gn cn)
              (hw-spu-dma-seq nb (+ src-ea (* (+ ti 1) tile-bytes)) tile-bytes #x40 nt nil)
            (setq forms (append forms gn)) (incf chunks cn)))
        (setq forms (append forms (hw-spu-saxpy-8x-loop cb (floor tile-bytes 16))))
        (multiple-value-bind (pp cp)
            (hw-spu-dma-seq cb (+ dst-ea off) tile-bytes #x20 ct nil)
          (setq forms (append forms pp)) (incf chunks cp))))
    (setq forms (append forms
                        (list (hw-spu-op 'il 7 3) (hw-spu-op 'wrch 22 7)
                              (hw-spu-op 'il 8 2) (hw-spu-op 'wrch 23 8)
                              (hw-spu-op 'rdch 9 24) (hw-spu-op 'stop #x10))))
    (values forms chunks ntiles)))

;; ============================================================================
;; 0. Verify :cell pass-host registration, capacities, and hybrid/dynamic modes
;; ============================================================================
(check ":cell registered in passplan-hosts" (member :cell (passplan-hosts)))
(check "SPU local-capacity == 256 KiB" (= (core::passplan-engine-capacity :cell :spu) 262144))
(check "RSX local-capacity == 256 MiB" (= (core::passplan-engine-capacity :cell :rsx) 268435456))
(check "PPU direct GDDR3 readback >> XDR->LS"
       (> (core::passplan-transfer-cost :cell :gddr3 :xdr 65536)
          (* 500 (core::passplan-transfer-cost :cell :xdr :ls 65536))))

;; Hybrid mode test (static scalar + dynamic-sized dispatch)
(let ((h-specs (list (make-cell-op :id 1 :kind :scalar :kernel :scalar-ctrl :items 16 :bytes 64
                                   :src-space :xdr :dst-space :xdr :read-res '(:in) :write-res '(:ctl))
                     (make-cell-op :id 2 :kind :dispatch :kernel :vec-saxpy :items :dynamic :bytes 65536
                                   :src-space :xdr :dst-space :xdr :read-res '(:ctl) :write-res '(:out)))))
  (multiple-value-bind (hplan _specs hver) (cell-plan-dag h-specs :mode :hybrid)
    (declare (ignore _specs))
    (check "hybrid mode verified" (eq (car hver) :ok))
    (check "hybrid splits static op 1 and dynamic op 2"
           (and (equal (getf hplan :static-op-ids) '(1))
                (equal (getf hplan :dynamic-op-ids) '(2))))
    (format t "cell host: :ppu/:spu(256KiB)/:rsx(256MiB) verified, hybrid static=~S dynamic=~S~%"
            (getf hplan :static-op-ids) (getf hplan :dynamic-op-ids))))

;; ============================================================================
;; Workload 1: Tiny Scalar Control (32 words = 128 B in XDR) -> Solver picks :ppu
;; ============================================================================
(let* ((src-ea #x200000)
       (dst-sol #x201000)
       (dst-hw  #x202000)
       (w1-specs (list (make-cell-op :id 1 :kind :scalar :kernel :scalar-ctrl
                                     :items 32 :bytes 128
                                     :src-ea src-ea :dst-ea dst-sol
                                     :src-space :xdr :dst-space :xdr
                                     :read-res '(:w1-in) :write-res '(:w1-out)
                                     :params '(:mul 3 :add 7 :mask #x5A5A :thresh 16)
                                     :label :w1-scalar))))
  (seed-u32-array src-ea 32 :seed 3)
  (clear-mem32 dst-sol 32)
  (clear-mem32 dst-hw 32)
  (multiple-value-bind (plan eff ver) (cell-plan-dag w1-specs :mode :static)
    (check "w1 verified" (eq (car ver) :ok))
    (check "w1 placed on :ppu" (eq (getf (first (getf plan :placement)) :engine) :ppu))
    (let* ((sol-bundle (cell-lower-plan plan eff :ppu-org #x10000))
           (sol-exec (cell-execute-bundle sol-bundle))
           (sol-ns (cell-bundle-cost-ns sol-bundle
                                        :ppu-dyn-insns (getf sol-exec :ppu-insns-executed)))
           ;; Genuine handwritten PowerPC lwzu/stwu scalar loop
           (hw-forms (hw-ppu-scalar-ctrl src-ea dst-hw 32 :mul 3 :add 7 :mask #x5A5A :thresh 16))
           (hw-words (ppu-assemble hw-forms #x12000))
           (hw-bundle (list :ppu-programs (list (list :label :hw-w1 :op-id 1 :org #x12000
                                                      :end (+ #x12000 (* 4 (length hw-words)))
                                                      :forms hw-forms :words hw-words
                                                      :insn-count (length hw-words) :bytes 128))
                            :spu-programs nil :rsx-items nil :rsx-words nil
                            :stats (list :ppu-static-insns (length hw-words))))
           (hw-exec (cell-execute-bundle hw-bundle))
           (hw-ns (cell-bundle-cost-ns hw-bundle
                                       :ppu-dyn-insns (getf hw-exec :ppu-insns-executed)))
           ;; Naive SPU-forced baseline for tiny 128 B work
           (spu-bad-ns (cell-domain-work-cost-ns :spu '(:kind :scalar :ops ((:alu . 6) (:load . 1) (:store . 1))
                                                        :items 32 :working-set-bytes 256
                                                        :input-bytes 128 :output-bytes 128 :spu-count 1))))
      (check "w1 bit-exact parity (solver == handwritten lwzu/stwu)" (compare-mem32 dst-sol dst-hw 32 "w1"))
      (check "w1 solver within 1.25x of hand-tuned lwzu/stwu" (<= sol-ns (ceiling (* 125 hw-ns) 100)))
      (check "w1 PPU beats naive SPU-offload on tiny scalar" (< sol-ns spu-bad-ns))
      (format t "W1 tiny-scalar (128B): domain=:PPU parity=EXACT insns sol=~D hw=~D dyn sol=~D hw=~D ns sol=~D hw=~D naive-spu=~D ratio=~,2Fx~%"
              (getf (getf sol-bundle :stats) :ppu-static-insns) (length hw-words)
              (getf sol-exec :ppu-insns-executed) (getf hw-exec :ppu-insns-executed)
              sol-ns hw-ns spu-bad-ns
              (/ (float sol-ns 1d0) (max 1.0d0 (float hw-ns 1d0)))))))

;; ============================================================================
;; Workload 2: 64 KiB SIMD Vector SAXPY (16384 f32 = 4096 quads in XDR) -> :spu
;; ============================================================================
(let* ((bytes 65536)
       (nfloats 16384)
       (nquads 4096)
       (a-bits #x40000000) ; 2.0f
       (b-bits #x3FC00000) ; 1.5f
       (src-ea   #x300000)
       (dst-sol  #x320000)
       (dst-hw   #x340000)
       (dst-ppu  #x360000)
       (const-ea #x380000)
       (w2-specs (list (make-cell-op :id 1 :kind :dispatch :kernel :vec-saxpy
                                     :items nquads :bytes bytes
                                     :src-ea src-ea :dst-ea dst-sol :aux-ea const-ea
                                     :src-space :xdr :dst-space :xdr
                                     :read-res '(:w2-x) :write-res '(:w2-y)
                                     :tileable-p t
                                     :params (list :a-bits a-bits :b-bits b-bits)
                                     :label :w2-saxpy))))
  (seed-f32-dyadic src-ea nfloats)
  (seed-saxpy-consts const-ea a-bits b-bits)
  (clear-mem32 dst-sol nfloats)
  (clear-mem32 dst-hw nfloats)
  (clear-mem32 dst-ppu nfloats)
  (multiple-value-bind (plan eff ver) (cell-plan-dag w2-specs :mode :static)
    (check "w2 verified" (eq (car ver) :ok))
    (check "w2 placed on :spu" (eq (getf (first (getf plan :placement)) :engine) :spu))
    (let* ((sol-bundle (cell-lower-plan plan eff))
           (sol-exec (cell-execute-bundle sol-bundle))
           (sol-spu-prog (first (getf sol-bundle :spu-programs)))
           (sol-ns (cell-bundle-cost-ns sol-bundle
                                        :spu-dyn-insns (getf sol-exec :spu-insns-executed))))
      ;; Genuine handwritten 8x-unrolled dual-pipe SPU assembly
      (multiple-value-bind (hw-forms hw-chunks)
          (hw-spu-saxpy-64k src-ea dst-hw bytes a-bits b-bits)
        (let* ((hw-words (spu-assemble hw-forms :origin 0))
               (hw-bundle (list :ppu-programs nil
                                :spu-programs (list (list :label :hw-w2 :op-id 1 :spu-slot 0 :org 0
                                                          :forms hw-forms :words hw-words
                                                          :insn-count (length hw-words)
                                                          :dma-chunks hw-chunks :dma-bytes (* 2 bytes)
                                                          :tile-count 1 :total-bytes bytes))
                                :rsx-items nil :rsx-words nil
                                :stats (list :spu-static-insns (length hw-words))))
               (hw-exec (cell-execute-bundle hw-bundle))
               (hw-ns (cell-bundle-cost-ns hw-bundle
                                           :spu-dyn-insns (getf hw-exec :spu-insns-executed)))
               ;; Naive PPU-only VMX baseline (real executable PPU VMX binary!)
               (ppu-forms (cell-emit-ppu-vmx-saxpy src-ea dst-ppu nquads const-ea))
               (ppu-words (ppu-assemble ppu-forms #x14000))
               (ppu-bundle (list :ppu-programs (list (list :label :naive-ppu-w2 :op-id 1 :org #x14000
                                                           :end (+ #x14000 (* 4 (length ppu-words)))
                                                           :forms ppu-forms :words ppu-words
                                                           :insn-count (length ppu-words) :bytes bytes))
                                 :spu-programs nil :rsx-items nil :rsx-words nil
                                 :stats (list :ppu-static-insns (length ppu-words))))
               (ppu-exec (cell-execute-bundle ppu-bundle))
               (ppu-ns (cell-bundle-cost-ns ppu-bundle
                                            :ppu-dyn-insns (getf ppu-exec :ppu-insns-executed))))
          (check "w2 bit-exact parity (solver SPU == handwritten 8x SPU)"
                 (compare-mem32 dst-sol dst-hw nfloats "w2-sol-vs-hw"))
          (check "w2 bit-exact parity (solver SPU == PPU VMX)"
                 (compare-mem32 dst-sol dst-ppu nfloats "w2-sol-vs-ppu"))
          (check "w2 64 KiB used 8 x 16 KiB MFC DMA chunks (4 get + 4 put)"
                 (= (getf sol-spu-prog :dma-chunks) 8))
          (check "w2 solver within 1.10x of hand-tuned 8x-unrolled SPU"
                 (<= sol-ns (ceiling (* 110 hw-ns) 100)))
          (check "w2 solver SPU beats PPU-only VMX" (< sol-ns ppu-ns))
          (multiple-value-bind (ev od) (cell-spu-pipe-balance (getf sol-spu-prog :forms))
            (format t "W2 simd-64k (64KiB): domain=:SPU parity=EXACT(16384 f32) dma-chunks=~D pipe(E/O)=~D/~D dyn-insns sol=~D hw=~D ppu=~D ns sol=~D hw=~D ppu=~D ratio=~,2Fx speedup=~,2Fx~%"
                    (getf sol-spu-prog :dma-chunks) ev od
                    (getf sol-exec :spu-insns-executed) (getf hw-exec :spu-insns-executed)
                    (getf ppu-exec :ppu-insns-executed)
                    sol-ns hw-ns ppu-ns
                    (/ (float sol-ns 1d0) (max 1.0d0 (float hw-ns 1d0)))
                    (/ (float ppu-ns 1d0) (max 1.0d0 (float sol-ns 1d0))))))))))

;; ============================================================================
;; Workload 3: 2 MiB Tiled SIMD Streaming (> 256 KiB SPU Local Store!)
;; ============================================================================
(let* ((total-bytes (* 2 1024 1024))
       (total-quads (floor total-bytes 16))
       (tile-bytes 16384)
       (slice-bytes 65536) ; live 4-tile double-buffered execution slice per worker
       (slice-floats 16384)
       (a-bits #x40000000)
       (b-bits #x3FC00000)
       (src-ea  #x400000)
       (dst-sol #x420000)
       (dst-hw  #x440000)
       (w3-raw (list (make-cell-op :id 1 :kind :dispatch :kernel :vec-saxpy
                                   :items total-quads :bytes total-bytes
                                   :src-ea src-ea :dst-ea dst-sol
                                   :src-space :xdr :dst-space :xdr
                                   :read-res '(:w3-in) :write-res '(:w3-out)
                                   :tileable-p t
                                   :params (list :a-bits a-bits :b-bits b-bits :exec-bytes slice-bytes)
                                   :label :w3-stream))))
  ;; 3a. Without tiling: strict 256 KiB LS capacity forces fallback to :ppu!
  (multiple-value-bind (raw-plan _rs raw-ver) (cell-plan-dag w3-raw :mode :static :tile-for-ls nil)
    (declare (ignore _rs))
    (check "w3 untiled verified" (eq (car raw-ver) :ok))
    (check "w3 untiled respects 256 KiB SPU cap -> :ppu fallback"
           (eq (getf (first (getf raw-plan :placement)) :engine) :ppu)))
  ;; 3b. With declarative LS tiling (:tile-for-ls t :spu-count 6): splits across 6 SPUs, all <= 256 KiB!
  (multiple-value-bind (tplan teff tver)
      (cell-plan-dag w3-raw :mode :static :tile-for-ls t :spu-count 6 :double-buffer-p t :max-tile-bytes tile-bytes)
    (check "w3 tiled verified" (eq (car tver) :ok))
    (check "w3 tiled into 6 parallel SPU workers" (= (length teff) 6))
    (check "w3 all 6 workers placed on :spu within 256 KiB LS"
           (every (lambda (p) (eq (getf p :engine) :spu)) (getf tplan :placement)))
    (seed-f32-dyadic src-ea slice-floats)
    (clear-mem32 dst-sol slice-floats)
    (clear-mem32 dst-hw slice-floats)
    (let* ((sol-bundle (cell-lower-plan tplan teff))
           (w0-prog (find 0 (getf sol-bundle :spu-programs) :key (lambda (x) (getf x :spu-slot))))
           (w0-bundle (list :ppu-programs nil :spu-programs (list w0-prog) :rsx-items nil :rsx-words nil))
           (w0-exec (cell-execute-bundle w0-bundle))
           (scale (/ (float (getf w0-prog :total-bytes) 1d0) (float slice-bytes 1d0)))
           (full-spu-dyn (* 6 (ceiling (* (getf w0-exec :spu-insns-executed) scale))))
           (sol-2m-ns (cell-bundle-cost-ns sol-bundle :spu-dyn-insns full-spu-dyn)))
      ;; Genuine handwritten 8x-unrolled double-buffered ping-pong SPU streaming kernel
      (multiple-value-bind (hw-forms hw-chunks hw-tiles)
          (hw-spu-stream-8x src-ea dst-hw slice-bytes tile-bytes a-bits b-bits)
        (let* ((hw-words (spu-assemble hw-forms :origin 0))
               (hw-prog (list :label :hw-w3 :op-id 1 :spu-slot 0 :org 0 :forms hw-forms :words hw-words
                              :insn-count (length hw-words) :dma-chunks hw-chunks :dma-bytes (* 2 slice-bytes)
                              :tile-count hw-tiles :total-bytes (getf w0-prog :total-bytes)))
               (hw-exec (cell-execute-bundle (list :ppu-programs nil :spu-programs (list hw-prog)
                                                   :rsx-items nil :rsx-words nil)))
               (hw-full-bundle (list :ppu-programs nil
                                     :spu-programs (make-list 6 :initial-element hw-prog)
                                     :rsx-items nil :rsx-words nil))
               (hw-2m-ns (cell-bundle-cost-ns hw-full-bundle
                                              :spu-dyn-insns (* 6 (ceiling (* (getf hw-exec :spu-insns-executed) scale)))))
               ;; Naive PPU-only 2 MiB XDR streaming baseline (exceeds 512 KiB L2!)
               (ppu-2m-ns (cell-domain-work-cost-ns :ppu '(:kind :simd :ops ((:fma . 1) (:load . 1) (:store . 1))
                                                           :items 524288 :working-set-bytes 4194304
                                                           :input-bytes 2097152 :output-bytes 2097152))))
          (check "w3 bit-exact parity (solver double-buffered SPU == handwritten 8x SPU)"
                 (compare-mem32 dst-sol dst-hw slice-floats "w3-sol-vs-hw"))
          (check "w3 solver within 1.10x of hand-tuned 8x SPU stream"
                 (<= sol-2m-ns (ceiling (* 110 hw-2m-ns) 100)))
          (check "w3 6x tiled SPU beats PPU-only L2-thrashing stream" (< sol-2m-ns ppu-2m-ns))
          (format t "W3 simd-2m-tiled (2MiB): untiled=:PPU tiled=6x:SPU(ping-pong) parity=EXACT(16384 f32 slice) dyn-slice sol=~D hw=~D ns sol=~D hw=~D ppu=~D ratio=~,2Fx speedup=~,2Fx~%"
                  (getf w0-exec :spu-insns-executed) (getf hw-exec :spu-insns-executed)
                  sol-2m-ns hw-2m-ns ppu-2m-ns
                  (/ (float sol-2m-ns 1d0) (max 1.0d0 (float hw-2m-ns 1d0)))
                  (/ (float ppu-2m-ns 1d0) (max 1.0d0 (float sol-2m-ns 1d0)))))))))

;; ============================================================================
;; Workload 4: Mixed-Domain Cell Frame (PPU prep + SPU 64 KiB vertex xform +
;;             RSX fused clear/draw + RSX NV0039 copy + surgical semaphore)
;; ============================================================================
(let* ((io-base #x10000000)
       (ctl-in   #x500000)
       (ctl-sol  #x501000)
       (ctl-hw   #x502000)
       (vtx-in   #x510000)
       (vtx-sol  (+ io-base #x20000))
       (vtx-hw   (+ io-base #x40000))
       (copy-src #x00600000)
       (copy-sol #x00620000)
       (copy-hw  #x00640000)
       (sem-off  #x40)
       (sem-val  #x00010001)
       (w4-specs (list (make-cell-op :id 1 :kind :scalar :kernel :scalar-ctrl
                                     :items 16 :bytes 64
                                     :src-ea ctl-in :dst-ea ctl-sol
                                     :src-space :xdr :dst-space :xdr
                                     :read-res '(:ctrl-in) :write-res '(:ctrl-out)
                                     :params '(:mul 3 :add 7 :mask #x5A5A :thresh 8)
                                     :label :frame-ppu-prep)
                       (make-cell-op :id 2 :kind :dispatch :kernel :vec-saxpy
                                     :items 4096 :bytes 65536
                                     :src-ea vtx-in :dst-ea vtx-sol
                                     :src-space :xdr :dst-space :xdr
                                     :read-res '(:vtx-raw) :write-res '(:vtx-xform)
                                     :params '(:a-bits #x40000000 :b-bits #x3FC00000)
                                     :label :frame-spu-skin)
                       (make-cell-op :id 3 :kind :clear :kernel :rsx-clear
                                     :items 65536 :bytes 262144
                                     :dst-ea #x00600000
                                     :src-space :gddr3 :dst-space :gddr3
                                     :write-res '(:rt0) :full-overwrite t
                                     :params '(:width 256 :height 256 :clear-color #xFF224466)
                                     :label :frame-rsx-clear)
                       (make-cell-op :id 4 :kind :draw :kernel :rsx-draw
                                     :items 65536 :bytes 65536
                                     :dst-ea #x00600000
                                     :src-space :gddr3 :dst-space :gddr3
                                     :read-res '(:vtx-xform) :write-res '(:rt0) :full-overwrite nil
                                     :params '(:width 256 :height 256 :first-vertex 0 :vertex-count 12)
                                     :label :frame-rsx-draw)
                       (make-cell-op :id 5 :kind :copy :kernel :rsx-copy
                                     :items 16384 :bytes 65536
                                     :src-ea copy-src :dst-ea copy-sol
                                     :src-space :gddr3 :dst-space :gddr3
                                     :read-res '(:rt0) :write-res '(:rt-copy) :full-overwrite t
                                     :label :frame-rsx-copy)
                       (make-cell-op :id 6 :kind :flip :kernel :rsx-flip
                                     :items 0 :bytes 0
                                     :src-space :gddr3 :dst-space :gddr3
                                     :read-res '(:rt-copy)
                                     :label :frame-flip))))
  (seed-u32-array ctl-in 16 :seed 1)
  (seed-f32-dyadic vtx-in 16384)
  (dotimes (i 256)
    (mem-write 32 (+ #xC0000000 copy-src (* 4 i)) (+ #xAA000000 i)))
  (clear-mem32 ctl-sol 16)
  (clear-mem32 ctl-hw 16)
  (clear-mem32 vtx-sol 16384)
  (clear-mem32 vtx-hw 16384)
  (clear-mem32 (+ #xC0000000 copy-sol) 256)
  (clear-mem32 (+ #xC0000000 copy-hw) 256)
  (mem-write 32 (+ #x0FF00000 sem-off) 0)

  (multiple-value-bind (plan eff ver)
      (cell-plan-dag w4-specs :mode :static
                     :initial-residency '((:ctrl-in . :xdr) (:vtx-raw . :xdr))
                     :final-residency '((:rt-copy . :gddr3)))
    (check "w4 verified" (eq (car ver) :ok))
    (let ((p-map (mapcar (lambda (p) (cons (getf p :id) (getf p :engine))) (getf plan :placement))))
      (check "w4 op 1 scalar prep -> :ppu" (eq (cdr (assoc 1 p-map)) :ppu))
      (check "w4 op 2 64KiB vertex xform -> :spu" (eq (cdr (assoc 2 p-map)) :spu))
      (check "w4 op 3 clear -> :rsx" (eq (cdr (assoc 3 p-map)) :rsx))
      (check "w4 op 4 draw -> :rsx" (eq (cdr (assoc 4 p-map)) :rsx))
      (check "w4 op 5 GDDR3 copy -> :rsx (zero PPU GDDR3 readback!)" (eq (cdr (assoc 5 p-map)) :rsx))
      (check "w4 clear + draw fused into 1 render pass" (= (getf plan :render-pass-count) 1))
      (check "w4 async PPU/SPU vs RSX overlap detected" (> (length (getf plan :async-groups)) 0)))
    (let* ((sol-bundle (cell-lower-plan plan eff :ppu-org #x16000 :rsx-io-org #x1000
                                        :rsx-control-ea #x0FFFF000 :rsx-label-offset sem-off
                                        :sem-value sem-val))
           (sol-rsx (make-test-rsx))
           (sol-exec (cell-execute-bundle sol-bundle :rsx sol-rsx))
           (sol-sem (mem-read 32 (+ #x0FF00000 sem-off)))
           (sol-ns (cell-bundle-cost-ns sol-bundle
                                        :ppu-dyn-insns (getf sol-exec :ppu-insns-executed)
                                        :spu-dyn-insns (getf sol-exec :spu-insns-executed))))
      (check "w4 solver uses surgical barriers (no WAIT_FOR_IDLE)"
             (not (member :cell-full-sync (getf sol-bundle :rsx-barriers))))
      (let* ((w1 (getf sol-bundle :rsx-words))
             (dis (rsx-disassemble-fifo #x1000 w1))
             (w2 (rsx-assemble #x1000 dis)))
        (check "w4 RSX pushbuffer round-trips identically" (equal w1 w2)))
      ;; Genuine handwritten optimal Cell Frame: lwzu/stwu PPU + 8x SPU + hand-packed incrementing RSX FIFO!
      (mem-write 32 (+ #x0FF00000 sem-off) 0)
      (let* ((hw-ppu-prep (hw-ppu-scalar-ctrl ctl-in ctl-hw 16 :mul 3 :add 7 :mask #x5A5A :thresh 8))
             ;; Hand-packed incrementing method packets: #x1D90+#x1D94 (clear value+surface) & #x1D6C+#x1D70 (sem off+release)
             (hw-rsx-items `((NV4097_SET_CONTEXT_DMA_COLOR_A #xFEED0000 #xFEED0000)
                             (NV4097_SET_SURFACE_CLIP_HORIZONTAL ,(ash 256 16) ,(ash 256 16) #x148 1024 0 #x00600000)
                             (NV4097_SET_SURFACE_COLOR_TARGET 1)
                             (NV4097_SET_COLOR_CLEAR_VALUE #xFF224466 #xF0)
                             (NV4097_INVALIDATE_VERTEX_CACHE_FILE 0)
                             (NV4097_SET_BEGIN_END 5)
                             (NV4097_DRAW_ARRAYS ,(ash 11 24))
                             (NV4097_SET_BEGIN_END 0)
                             (NV0039_SET_CONTEXT_DMA_BUFFER_IN #xFEED0000 #xFEED0000)
                             (NV0039_OFFSET_IN ,copy-src ,copy-hw 4096 4096 4096 16 #x101 0)
                             (NV4097_SET_CONTEXT_DMA_SEMAPHORE #x66606660)
                             (NV4097_SET_SEMAPHORE_OFFSET ,sem-off ,sem-val)))
             (hw-rsx-words (rsx-assemble #x2000 hw-rsx-items))
             (hw-ppu-kick (cell-emit-ppu-rsx-kick #x0FFFF000 (+ #x2000 (* 4 (length hw-rsx-words)))))
             (hw-prep-w (ppu-assemble hw-ppu-prep #x18000))
             (hw-kick-w (ppu-assemble hw-ppu-kick #x18400)))
        (multiple-value-bind (hw-spu-forms hw-spu-chunks)
            (hw-spu-saxpy-64k vtx-in vtx-hw 65536 #x40000000 #x3FC00000)
          (let* ((hw-spu-words (spu-assemble hw-spu-forms :origin 0))
                 (hw-bundle (list :ppu-programs (list (list :label :hw-prep :op-id 1 :org #x18000
                                                            :end (+ #x18000 (* 4 (length hw-prep-w)))
                                                            :forms hw-ppu-prep :words hw-prep-w
                                                            :insn-count (length hw-prep-w) :bytes 64)
                                                      (list :label :ppu-rsx-kick :op-id 0 :org #x18400
                                                            :end (+ #x18400 (* 4 (length hw-kick-w)))
                                                            :forms hw-ppu-kick :words hw-kick-w
                                                            :insn-count (length hw-kick-w) :bytes 0))
                                  :spu-programs (list (list :label :hw-skin :op-id 2 :spu-slot 0 :org 0
                                                            :forms hw-spu-forms :words hw-spu-words
                                                            :insn-count (length hw-spu-words)
                                                            :dma-chunks hw-spu-chunks :dma-bytes 131072
                                                            :tile-count 1 :total-bytes 65536))
                                  :rsx-io-org #x2000
                                  :rsx-items hw-rsx-items :rsx-words hw-rsx-words
                                  :stats (list :ppu-static-insns (+ (length hw-prep-w) (length hw-kick-w))
                                               :spu-static-insns (length hw-spu-words))))
                 (hw-rsx (make-test-rsx))
                 (hw-exec (cell-execute-bundle hw-bundle :rsx hw-rsx))
                 (hw-sem (mem-read 32 (+ #x0FF00000 sem-off)))
                 (hw-ns (cell-bundle-cost-ns hw-bundle
                                             :ppu-dyn-insns (getf hw-exec :ppu-insns-executed)
                                             :spu-dyn-insns (getf hw-exec :spu-insns-executed)))
                 ;; Naive unbatched baseline: PPU vertex xform + WAIT_FOR_IDLE + PPU GDDR3 readback!
                 (naive-ppu-vtx (cell-domain-work-cost-ns :ppu '(:kind :simd :ops ((:fma . 4) (:load . 1) (:store . 1))
                                                                 :items 16384 :working-set-bytes 131072
                                                                 :input-bytes 65536 :output-bytes 65536)))
                 (naive-gddr3-rb (cell-transfer-cost-ns :gddr3 :xdr 65536 :initiator :ppu))
                 (naive-idle (* 2 (cell-sync-cost-ns :rsx-wait-idle)))
                 (naive-ns (+ naive-ppu-vtx naive-gddr3-rb naive-idle)))
            (check "w4 PPU control output bit-exact" (compare-mem32 ctl-sol ctl-hw 16 "w4-ppu"))
            (check "w4 SPU 64 KiB vertex output bit-exact" (compare-mem32 vtx-sol vtx-hw 16384 "w4-spu"))
            (check "w4 RSX NV0039 GDDR3 copy bit-exact"
                   (compare-mem32 (+ #xC0000000 copy-sol) (+ #xC0000000 copy-hw) 256 "w4-rsx-copy"))
            (check "w4 RSX draw/clear/transfer counts exact"
                   (and (= (getf sol-exec :rsx-draws) (getf hw-exec :rsx-draws) 1)
                        (= (getf sol-exec :rsx-clears) (getf hw-exec :rsx-clears) 1)
                        (= (getf sol-exec :rsx-transfers) (getf hw-exec :rsx-transfers) 1)))
            (check "w4 RSX semaphore release bit-exact" (= sol-sem hw-sem sem-val))
            (check "w4 solver within 1.15x of hand-packed Cell frame"
                   (<= sol-ns (ceiling (* 115 hw-ns) 100)))
            (check "w4 solver crushes naive unbatched + GDDR3 readback (>100x)" (> naive-ns (* 100 sol-ns)))
            (format t "W4 mixed-frame (PPU+SPU+RSX): parity=EXACT(ppu+spu+rsx+sem) passes=1 async=~D rsx-words sol=~D hw=~D ns sol=~D hw=~D naive=~D ratio=~,2Fx speedup=~,1Fx~%"
                    (length (getf plan :async-groups))
                    (length (getf sol-bundle :rsx-words)) (length hw-rsx-words)
                    sol-ns hw-ns naive-ns
                    (/ (float sol-ns 1d0) (max 1.0d0 (float hw-ns 1d0)))
                    (/ (float naive-ns 1d0) (max 1.0d0 (float sol-ns 1d0))))))))))

(format t "ps3_cell_dispatch: ok~%")
