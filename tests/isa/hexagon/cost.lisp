;;;; cost.lisp - declarative Hexagon NPU / cDSP / aDSP cost model and pass-planner integration tests.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.hexagon)

(defun ccheck (cond msg &rest args)
  (unless cond (error "hexagon cost test failed: ~?" msg args)))

;; 1. Verify core cost model registration & HVX 1024-bit vectorisation pricing
(format t "=== 1. Core cost models & HVX pricing ===~%")
(let ((cdsp68-alu (cost-kind-units 'hexagon-cdsp-v68 :alu))
      (cdsp73-fma (cost-kind-units 'hexagon-cdsp-v73 :fma))
      (adsp68-alu (cost-kind-units 'hexagon-adsp-v68 :alu))
      (adsp68-fma (cost-kind-units 'hexagon-adsp-v68 :fma)))
  (format t "hexagon-cdsp-v68 :alu=~,5F, hexagon-adsp-v68 :alu=~,5F~%" cdsp68-alu adsp68-alu)
  (format t "hexagon-cdsp-v73 :fma=~,5F, hexagon-adsp-v68 :fma=~,5F~%" cdsp73-fma adsp68-fma)
  (ccheck (< cdsp68-alu adsp68-alu) "128 B HVX cDSP :alu must be cheaper per lane than scalar aDSP")
  (ccheck (< cdsp73-fma adsp68-fma) "128 B HVX cDSP :fma must be cheaper per lane than scalar aDSP"))

;; 2. Verify host CPU vs cDSP vs aDSP offload selection
(format t "~%=== 2. Host CPU vs cDSP vs aDSP offload decisions ===~%")
(let* ((small (hex-choose-target :scalar 64 :in-bytes 256 :out-bytes 256 :working-set 512 :zero-copy t))
       (hvx-sub (hex-choose-target :hvx-i8 2097152 :in-bytes 1048576 :out-bytes 1048576
                                   :working-set 2097152 :zero-copy t :cdsp :cdsp-v68))
       (hvx-wide (hex-choose-target :hvx-i8 16777216 :in-bytes 1048576 :out-bytes 1048576
                                    :working-set 2097152 :zero-copy t :cdsp :cdsp-v68))
       (hmx-tensor (hex-choose-target :hmx-matmul 67108864 :in-bytes 1048576 :out-bytes 1048576
                                      :working-set 2097152 :zero-copy t :cdsp :cdsp-v73)))
  (format t "small scalar (64 ops): target=~(~A~) cost=~D ns~%" (getf small :target) (getf small :cost-ns))
  (format t "sub-crossover HVX i8 (2M ops): target=~(~A~) cost=~D ns~%" (getf hvx-sub :target) (getf hvx-sub :cost-ns))
  (format t "wide HVX i8 (16M ops, zero-copy, VTCM): target=~(~A~) cost=~D ns~%"
          (getf hvx-wide :target) (getf hvx-wide :cost-ns))
  (format t "HMX tensor (64M MACs, zero-copy, VTCM): target=~(~A~) cost=~D ns~%"
          (getf hmx-tensor :target) (getf hmx-tensor :cost-ns))
  (ccheck (eq (getf small :target) :cpu)
          "small scalar op must stay on :cpu (FastRPC latency dominates), got ~S" (getf small :target))
  (ccheck (eq (getf hvx-sub :target) :cpu)
          "sub-crossover 2M HVX batch must stay on :cpu (below FastRPC round-trip break-even), got ~S"
          (getf hvx-sub :target))
  (ccheck (eq (getf hvx-wide :target) :cdsp-v68)
          "wide 128 B HVX batch must win on :cdsp-v68, got ~S" (getf hvx-wide :target))
  (ccheck (eq (getf hmx-tensor :target) :cdsp-v73)
          "HMX tensor batch must win on :cdsp-v73, got ~S" (getf hmx-tensor :target)))

;; 3. Verify zero-copy DMA-buf vs bounce copy and VTCM fit vs DDR spill
(format t "~%=== 3. DMA-buf zero-copy vs copy & VTCM capacity ===~%")
(let ((zc (hex-offload-cost :cdsp-v68 :hvx-f16 1048576 :in-bytes 2097152 :out-bytes 2097152
                            :working-set 2097152 :zero-copy t))
      (cp (hex-offload-cost :cdsp-v68 :hvx-f16 1048576 :in-bytes 2097152 :out-bytes 2097152
                            :working-set 2097152 :zero-copy nil))
      (vtcm-in (hex-offload-cost :cdsp-v68 :hvx-i8 4194304 :in-bytes 1048576 :out-bytes 1048576
                                 :working-set 4194304 :zero-copy t))
      (vtcm-out (hex-offload-cost :cdsp-v68 :hvx-i8 4194304 :in-bytes 1048576 :out-bytes 1048576
                                  :working-set 8388608 :zero-copy t)))
  (format t "DMA-buf zero-copy=~D ns (xfer ~D) vs bounce copy=~D ns (xfer ~D)~%"
          (getf zc :total-ns) (getf zc :transfer-ns) (getf cp :total-ns) (getf cp :transfer-ns))
  (format t "VTCM fit (4 MiB)=~D ns (fit=~A) vs DDR spill (8 MiB)=~D ns (fit=~A)~%"
          (getf vtcm-in :total-ns) (getf vtcm-in :vtcm-fit)
          (getf vtcm-out :total-ns) (getf vtcm-out :vtcm-fit))
  (ccheck (< (getf zc :total-ns) (getf cp :total-ns)) "zero-copy DMA-buf must beat bounce copy")
  (ccheck (getf vtcm-in :vtcm-fit) "4 MiB working set must fit in v68 4 MiB VTCM")
  (ccheck (not (getf vtcm-out :vtcm-fit)) "8 MiB working set must spill v68 4 MiB VTCM")
  (ccheck (< (getf vtcm-in :compute-ns) (getf vtcm-out :compute-ns)) "VTCM hit must beat DDR spill"))

;; 4. Verify passplan.lisp DAG solver integration on :hexagon-cdsp and :hexagon-adsp
(format t "~%=== 4. Generalised DAG passplan integration ===~%")
(let ((ops (list
             (gfx->pass-op 'copy :id 1 :src :host-in-a :dst :vtcm-a :label "dma-load-a")
             (gfx->pass-op 'copy :id 2 :src :host-in-b :dst :vtcm-b :label "dma-load-b")
             (gfx->pass-op 'dispatch :id 3 :buffers '((:vtcm-a :mode :read) (:vtcm-tmp :mode :write))
                           :label "hvx-stage1")
             (gfx->pass-op 'dispatch :id 4 :buffers '((:vtcm-tmp :mode :read) (:vtcm-b :mode :read)
                                                      (:vtcm-out :mode :write))
                           :label "hvx-stage2")
             (gfx->pass-op 'write-back :id 5 :src :vtcm-out :dst :host-out :label "dmabuf-writeback"))))
  (dolist (host '(:hexagon-cdsp :hexagon-adsp))
    (let* ((plan (passplan-solve host ops))
           (ver (passplan-verify ops plan)))
      (ccheck (eq (car ver) :ok) "~A: passplan-verify failed: ~S" host ver)
      (format t "~(~A~): steps=~D total-cost=~D (naive=~D) verify=ok~%"
              host (length (getf plan :steps))
              (getf (getf plan :cost) :total)
              (getf (getf plan :naive-cost) :total))
      (ccheck (<= (getf (getf plan :cost) :total) (getf (getf plan :naive-cost) :total))
              "~A: planned cost must not exceed naive cost" host))))

;; 5. Verify DEFAPICALL FastRPC entries exist
(let ((inv (api-call-props :fastrpc "FASTRPC_IOCTL_INVOKE"))
      (alc (api-call-props :fastrpc "FASTRPC_IOCTL_ALLOC_DMA_BUFF")))
  (ccheck (and inv (eq (getf inv :kind) :sync)) "FASTRPC_IOCTL_INVOKE api-call missing")
  (ccheck (and alc (eq (getf alc :kind) :issue)) "FASTRPC_IOCTL_ALLOC_DMA_BUFF api-call missing")
  (format t "api-calls: INVOKE=~(~A~) ALLOC_DMA_BUFF=~(~A~)~%" (getf inv :kind) (getf alc :kind)))
