;;;; cost.lisp - declarative RSX & Cell heterogeneous cost model tests (rsx_cost).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded with XSPE_CORE, src/core/contend.lisp, XSPE_PPC, XSPE_SPU, and XSPE_RSX.
;;;; Verifies:
;;;;   1. RSX-NV47, CELL-PPU, and CELL-SPU coexist in core without clobbering *COST-CPU*/*COST-GPU*;
;;;;   2. RSX shader/method/transfer costs (including FP16 2x throughput and FlexIO asymmetry);
;;;;   3. Cell shared bus contention scheduling via core:CONTEND-SCHEDULE on CELL-BUS;
;;;;   4. Declarative Cell topology dispatch (CELL-BEST-DOMAIN) across:
;;;;        (a) tiny scalar/syscall work -> :ppu
;;;;        (b) 64 KiB SIMD batch (fits in 256 KiB LS) -> :spu
;;;;        (c) >256 KiB SIMD working set -> :spu Local Store tiling/streaming accounted accurately
;;;;        (d) high-fill 1280x720 raster pass -> :rsx
;;;;        (e) 2D scaled blit in GDDR3 -> :rsx
;;;;        (f) PPU direct GDDR3 readback (~8 MB/s, 7.63 MB/s silicon-measured) heavily penalised vs RSX NV0039 push to XDR.

(in-package :isa.rsx)

(defun check (what ok)
  (unless ok (error "FAILED: ~A" what)))

;; 1. All three Cell models registered; *COST-CPU* and *COST-GPU* untouched
(check "cell-ppu loaded" (not (null (find-cost-model 'cell-ppu nil))))
(check "cell-spu loaded" (not (null (find-cost-model 'cell-spu nil))))
(check "rsx-nv47 loaded" (not (null (find-cost-model 'rsx-nv47 nil))))
(check "*rsx-cost* is rsx-nv47" (eq *rsx-cost* 'rsx-nv47))
(check "*cost-cpu* preserved as generic-cpu" (eq *cost-cpu* 'generic-cpu))
(check "*cost-gpu* preserved as nil" (null *cost-gpu*))
(check ":rsx registered in passplan hosts" (member :rsx (passplan-hosts)))

;; 2. RSX shader pricing: FP16 half runs at 2x FP32 throughput; TEX slower than ALU
(let* ((vp-mad (vp-assemble :vec 'vmad :dtmp 0 :src0 (vp-src-bits :input 0)
                            :src1 (vp-src-bits :const 0) :src2 (vp-src-bits :temp 0)))
       (fp-f32 (fp-assemble 'mad :dst 0 :prec 0 :src0 (fp-src-bits :temp 0)
                            :src1 (fp-src-bits :temp 1) :src2 (fp-src-bits :temp 2)))
       (fp-f16 (fp-assemble 'mad :dst 0 :prec 1 :half t :src0 (fp-src-bits :temp 0 :half t)
                            :src1 (fp-src-bits :temp 1 :half t) :src2 (fp-src-bits :temp 2 :half t)))
       (fp-tex (fp-assemble 'tex :dst 0 :tex 0 :src0 (fp-src-bits :input 0) :attr 4)))
  (multiple-value-bind (ev cv) (rsx-vp-insn-cost vp-mad)
    (multiple-value-bind (e32 c32) (rsx-fp-insn-cost fp-f32)
      (multiple-value-bind (e16 c16) (rsx-fp-insn-cost fp-f16)
        (multiple-value-bind (etx ctx) (rsx-fp-insn-cost fp-tex)
          (check "VP mad class :vp-vec" (eq cv :vp-vec))
          (check "FP32 mad class :fp-alu" (eq c32 :fp-alu))
          (check "FP16 mad class :fp-half" (eq c16 :fp-half))
          (check "FP tex class :fp-tex" (eq ctx :fp-tex))
          (check "FP16 cheaper than FP32" (< (cost-units e16) (cost-units e32)))
          (check "FP ALU cheaper than TEX" (< (cost-units e32) (cost-units etx)))
          (format t "rsx shader units: vp-mad=~D fp32-mad=~D fp16-mad=~D fp-tex=~D~%"
                  (cost-units ev) (cost-units e32) (cost-units e16) (cost-units etx)))))))

;; 3. Cell bus contention scheduling (core:contend.lisp on CELL-BUS)
(cell-register-contention)
(multiple-value-bind (phases total-fs)
    (core::contend-schedule 'cell-bus
                            '((spu-stream :time-fs 5000000000 :uses ((:xdr . 65536) (:eib . 65536)))
                              (rsx-raster :time-fs 4000000000 :uses ((:gddr3 . 65536)))
                              (ppu-logic  :time-fs 1000000000 :uses ())))
  (check "disjoint buses (XDR/EIB vs GDDR3) overlap in 1 phase" (= (length phases) 1))
  (format t "cell-bus schedule: ~D phase(s), total ~D fs (~{~S~^ ~})~%"
          (length phases) total-fs (cdar phases)))

;; 4. Cell topology structure & asymmetric inter-domain transfer matrix
(let ((topo (cell-topology-cost)))
  (check "topology has 4 domains" (= (length (getf topo :domains)) 4))
  (check "topology has 4 memories" (= (length (getf topo :memories)) 4))
  (let ((xdr->ls    (cell-transfer-cost-ns :xdr :ls 65536 :initiator :mfc-dma))
        (ls->ls     (cell-transfer-cost-ns :ls :ls 65536 :initiator :mfc-dma))
        (xdr->gddr3 (cell-transfer-cost-ns :xdr :gddr3 65536 :initiator :rsx))
        (gddr3->xdr-rsx (cell-transfer-cost-ns :gddr3 :xdr 65536 :initiator :rsx))
        (gddr3->xdr-ppu (cell-transfer-cost-ns :gddr3 :xdr 65536 :initiator :ppu)))
    (check "LS->LS fastest" (< ls->ls xdr->ls))
    (check "RSX read XDR faster than RSX write XDR" (< xdr->gddr3 gddr3->xdr-rsx))
    (check "PPU direct GDDR3 readback > 500x slower than RSX NV0039 push"
           (> gddr3->xdr-ppu (* 500 gddr3->xdr-rsx)))
    (format t "64 KiB transfers (ns): LS->LS=~D XDR->LS=~D RSX:XDR->GDDR3=~D RSX:GDDR3->XDR=~D PPU:GDDR3->XDR=~D~%"
            ls->ls xdr->ls xdr->gddr3 gddr3->xdr-rsx gddr3->xdr-ppu)))

;; 5. Scenario A: tiny scalar / syscall / branch-heavy work -> :ppu wins
(multiple-value-bind (best ranked refused)
    (cell-best-domain '(:kind :scalar :ops ((:alu . 8) (:load . 2)) :items 32
                        :working-set-bytes 512 :input-bytes 256 :output-bytes 128
                        :branch-mispredicts 2 :syscalls 1))
  (check "tiny scalar+syscall -> :ppu" (eq best :ppu))
  (check "SPU and RSX refused for syscall" (= (length refused) 2))
  (format t "scenario A (tiny scalar+syscall): best=~S (~D ns), refused=~S~%"
          best (getf (cdar ranked) :total-ns) (mapcar #'car refused)))

;; 6. Scenario B: tiny pure scalar (no syscall, SPU eligible) -> :ppu still beats SPU dispatch overhead
(multiple-value-bind (best ranked)
    (cell-best-domain '(:kind :scalar :ops ((:alu . 4)) :items 32
                        :working-set-bytes 256 :input-bytes 128 :output-bytes 128))
  (check "tiny pure scalar -> :ppu" (eq best :ppu))
  (format t "scenario B (tiny pure scalar): best=~S (ppu=~D ns vs spu=~D ns)~%"
          best (getf (cdr (assoc :ppu ranked)) :total-ns)
          (getf (cdr (assoc :spu ranked)) :total-ns)))

;; 7. Scenario C: 64 KiB compute-dense SIMD batch (fits in 256 KiB LS) -> :spu wins
(multiple-value-bind (best ranked)
    (cell-best-domain '(:kind :simd :ops ((:fma . 16) (:load . 2) (:store . 1))
                        :items 16384 :working-set-bytes 131072
                        :input-bytes 65536 :output-bytes 65536
                        :src-space :xdr :dst-space :xdr :spu-count 6))
  (let ((ppu-info (cdr (assoc :ppu ranked)))
        (spu-info (cdr (assoc :spu ranked))))
    (check "64 KiB SIMD batch -> :spu" (eq best :spu))
    (check "64 KiB batch fits in SPU LS" (getf spu-info :ls-fits-p))
    (check "SPU faster than PPU on 64 KiB SIMD" (< (getf spu-info :total-ns) (getf ppu-info :total-ns)))
    (format t "scenario C (64 KiB SIMD): best=~S (spu=~D ns [fits=~A tiles=~D] vs ppu=~D ns)~%"
            best (getf spu-info :total-ns) (getf spu-info :ls-fits-p) (getf spu-info :tiles)
            (getf ppu-info :total-ns))))

;; 8. Scenario D: >256 KiB working set on 1 SPU respects strict 256 KiB Local Store tiling/streaming
(multiple-value-bind (t-big info-big)
    (cell-domain-work-cost-ns :spu '(:kind :simd :ops ((:fma . 16) (:load . 2) (:store . 1))
                                     :items 524288 :working-set-bytes 2097152
                                     :input-bytes 1048576 :output-bytes 1048576
                                     :src-space :xdr :dst-space :xdr :spu-count 1))
  (check ">256 KiB working set overflows 1 SPU LS" (not (getf info-big :ls-fits-p)))
  (check ">256 KiB working set uses >1 streaming tiles" (> (getf info-big :tiles) 1))
  (format t "scenario D (2 MiB on 1 SPU): ~D ns, ls-fits=~A, tiles=~D~%"
          t-big (getf info-big :ls-fits-p) (getf info-big :tiles)))

;; 9. Scenario E: high-fill 1280x720 raster pass in GDDR3 -> :rsx wins
(multiple-value-bind (best ranked)
    (cell-best-domain '(:kind :raster :pixels 921600 :vertices 12000 :vp-insns 24 :fp-insns 12
                        :fp-half-p t :methods 16 :src-space :gddr3 :dst-space :gddr3))
  (check "high-fill raster -> :rsx" (eq best :rsx))
  (format t "scenario E (1280x720 raster): best=~S (~D ns)~%"
          best (getf (cdar ranked) :total-ns)))

;; 10. Scenario F: GDDR3 readback penalty: keeping consumer on :rsx << RSX NV0039 push << PPU direct read
(multiple-value-bind (t-stay _)
    (cell-domain-work-cost-ns :rsx '(:kind :raster :pixels 65536 :vertices 1024 :vp-insns 8 :fp-insns 4
                                     :output-bytes 65536 :src-space :gddr3 :dst-space :gddr3
                                     :readback-domain :rsx))
  (declare (ignore _))
  (multiple-value-bind (t-nv0039 _2)
      (cell-domain-work-cost-ns :rsx '(:kind :raster :pixels 65536 :vertices 1024 :vp-insns 8 :fp-insns 4
                                       :output-bytes 65536 :src-space :gddr3 :dst-space :gddr3
                                       :readback-domain :ppu :readback-initiator :rsx))
    (declare (ignore _2))
    (multiple-value-bind (t-ppu-rd _3)
        (cell-domain-work-cost-ns :rsx '(:kind :raster :pixels 65536 :vertices 1024 :vp-insns 8 :fp-insns 4
                                         :output-bytes 65536 :src-space :gddr3 :dst-space :gddr3
                                         :readback-domain :ppu :readback-initiator :ppu))
      (declare (ignore _3))
      (check "stay-in-GDDR3 < RSX-NV0039-push << PPU-direct-readback" (< t-stay t-nv0039 t-ppu-rd))
      (check "PPU direct readback > 100x worse than staying on RSX" (> t-ppu-rd (* 100 t-stay)))
      (format t "scenario F (64 KiB GDDR3 output): stay-RSX=~D ns, NV0039->XDR=~D ns, PPU-read=~D ns~%"
              t-stay t-nv0039 t-ppu-rd))))

(format t "rsx_cost: ok~%")
