;;;; cost.lisp - Declarative Qualcomm Hexagon NPU / cDSP / aDSP cost model, FastRPC latency/coherency pricing, and pass-planner host facts (src/core/passplan.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Models Qualcomm Hexagon subsystems declaratively so schedulers and DAG planners can decide
;;;; whether a compute / SIMD / tensor / audio workload belongs on the host CPU, cDSP (HVX 128 B
;;;; SIMD + optional HMX tensor accelerator + VTCM local SRAM + 4-6 hardware threads), or aDSP
;;;; (low-power audio/DSP threads), accounting for:
;;;;   - FastRPC ioctl submission round-trip latency;
;;;;   - Zero-copy DMA-buf / ION cache coherency sync vs copy-in/copy-out bounce overhead;
;;;;   - On-chip VTCM SRAM capacity (256 KiB - 8 MiB per generation) vs DDR spill penalty;
;;;;   - HVX 128-byte vector throughput (128x i8, 64x i16/f16, 32x i32/f32 lanes per pipe) and
;;;;     HMX matrix/tensor throughput on v68+.
;;;;
;;;; Core cost models are registered without overwriting *COST-GPU* (as src/isa/rdna/cost.lisp
;;;; does), so loading Hexagon never alters another host's selected GPU cost model.

(in-package :isa.hexagon)

;;; ---- pass-planner host declarations (src/core/passplan.lisp) -------------------------------------
;;;
;;; Compute + asynchronous DMA (:copy) DSP hosts for the generalised DAG planner (#1695):
;;;   - :hexagon-cdsp: 128 B HVX / HMX compute threads overlapping with Hexagon DMA (Y6_dm*)
;;;     transfers between DDR and on-chip VTCM SRAM; surgical VTCM / DMA / L2 / DMA-buf barriers
;;;     versus a full FastRPC ioctl round-trip sync.
;;;   - :hexagon-adsp: low-power audio/DSP threads with higher FastRPC dispatch latency and no
;;;     VTCM scratchpad.

(define-pass-host :hexagon-cdsp
  :architecture :imr
  :engines ((:compute :ops (:dispatch :dispatch-indirect :copy :fill :write-back)
                      :base-cost 8 :op-cost ((:copy . 10) (:fill . 8) (:write-back . 12))
                      :switch-cost 18 :async-with (:copy))
            (:copy    :ops (:copy :fill :write-back)
                      :base-cost 3 :switch-cost 6 :async-with (:compute)))
  :pass-cost (:begin 35 :end 35 :load-ram 48 :store-ram 48 :load-clear 6
              :tile-read nil :pixel-interlock nil)
  :barriers ((:hex-vtcm-sync           :cost 8   :domains (:shader))
             (:hex-dma-wait            :cost 12  :domains (:copy))
             (:hex-l2-inv              :cost 20  :domains (:shader :copy))
             (:hex-fastrpc-dmabuf-sync :cost 36  :domains (:host))
             (:hex-fastrpc-roundtrip   :cost 120 :domains (:all))))

(define-pass-host :hexagon-adsp
  :architecture :imr
  :engines ((:compute :ops (:dispatch :dispatch-indirect :copy :fill :write-back)
                      :base-cost 14 :op-cost ((:copy . 14) (:fill . 10) (:write-back . 16))
                      :switch-cost 22 :async-with (:copy))
            (:copy    :ops (:copy :fill :write-back)
                      :base-cost 5 :switch-cost 8 :async-with (:compute)))
  :pass-cost (:begin 50 :end 50 :load-ram 64 :store-ram 64 :load-clear 8
              :tile-read nil :pixel-interlock nil)
  :barriers ((:hex-adsp-l2-sync        :cost 18  :domains (:shader :copy))
             (:hex-adsp-dmabuf-sync    :cost 44  :domains (:host))
             (:hex-adsp-fastrpc-sync   :cost 150 :domains (:all))))

;;; ---- FastRPC host-API call vocabulary (src/core/cost.lisp DEFAPICALL) ----------------------------

(defapicall :fastrpc "FASTRPC_IOCTL_INVOKE"
  :kind :sync :on :round-trip
  :cost (:cpu 35000 :p99 65000)
  :doc "Synchronous FastRPC remote method invocation over SMD/GLINK to Hexagon cDSP/aDSP")

(defapicall :fastrpc "FASTRPC_IOCTL_ALLOC_DMA_BUFF"
  :kind :issue
  :cost (:cpu 12000 :p99 25000)
  :doc "Allocate a zero-copy DMA-buf shared between host CPU and DSP SMMU")

(defapicall :fastrpc "FASTRPC_IOCTL_MEM_MAP"
  :kind :issue
  :cost (:cpu 8000 :p99 18000)
  :doc "Map an existing DMA-buf FD into the DSP SMMU virtual address space")

(defapicall :fastrpc "FASTRPC_IOCTL_INIT_CREATE"
  :kind :sync :on :kernel
  :cost (:cpu 2500000 :p99 5000000)
  :doc "Create an unsigned Protection Domain on the DSP from a Hexagon ELF32 payload")

(defapicall :fastrpc "FASTRPC_IOCTL_GET_DSP_INFO"
  :kind :issue
  :cost (:cpu 4000 :p99 10000)
  :doc "Query cached DSP hardware capabilities (HVX, VTCM, architecture version, unsigned PD)")

;;; ---- core cost models & kinds (without clobbering *COST-GPU*) ------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *hexagon-cost* nil "Last registered Hexagon core cost model (a symbol)")

  (defun register-hexagon-cost (name unit doc props rows)
    (let ((gpu *cost-gpu*))
      (core::register-cost-model name :hexagon :gpu unit doc props rows)
      (setq *cost-gpu* gpu *hexagon-cost* name)
      name)))

(defmacro defhexagoncost (name &key unit doc props rows)
  "Register Hexagon core cost model NAME without changing *COST-GPU*"
  `(eval-when (:compile-toplevel :load-toplevel :execute)
     (register-hexagon-cost ',name ,unit ,doc ',props ',rows)))

;; Core vocabulary -> Hexagon cost classes (1024-bit HVX = 128 B vector width)
(defcostkinds :hexagon
  :widths ((:x 32 nil) (:hvx1024 1024 "hvx128"))
  :rows ((:alu :alu 32)
         (:mul :mul 32)
         (:fadd :fadd 32)
         (:fmul :fmul 32)
         (:fma :fma 32)
         (:load :load 32)
         (:store :store 32)))

(defhexagoncost hexagon-cdsp-v68
  :unit :cycle
  :doc "Qualcomm Hexagon V68 cDSP (6 threads, 4x 128 B HVX pipes, HMX v1, 4 MiB VTCM)"
  :props (:features ("hvx128" "hmx" "vtcm") :threads 6 :hvx-bytes 128 :vtcm-bytes 4194304)
  :rows ((:alu   (:x 1 0.25 1 "S0 S1 M0 M1" :model) (:hvx1024 2 0.25 1 "HVX0..3" :model))
         (:mul   (:x 2 0.50 1 "M0 M1" :model)       (:hvx1024 3 0.50 1 "HVX0..3" :model))
         (:fadd  (:x 3 0.50 1 "M0 M1" :model)       (:hvx1024 4 0.50 1 "HVX0..3" :model))
         (:fmul  (:x 3 0.50 1 "M0 M1" :model)       (:hvx1024 4 0.50 1 "HVX0..3" :model))
         (:fma   (:x 4 0.50 1 "M0 M1" :model)       (:hvx1024 4 0.50 1 "HVX0..3" :model))
         (:load  (:x 3 0.50 1 "LD0 LD1" :model)     (:hvx1024 4 0.50 1 "VTCM0..1" :model))
         (:store (:x 2 0.50 1 "ST0 ST1" :model)     (:hvx1024 2 0.50 1 "VTCM0..1" :model))))

(defhexagoncost hexagon-cdsp-v73
  :unit :cycle
  :doc "Qualcomm Hexagon V73 cDSP (6 threads, 4x 128 B HVX pipes, HMX v2, 8 MiB VTCM)"
  :props (:features ("hvx128" "hmx" "vtcm" "bf16") :threads 6 :hvx-bytes 128 :vtcm-bytes 8388608)
  :rows ((:alu   (:x 1 0.25 1 "S0 S1 M0 M1" :model) (:hvx1024 2 0.25 1 "HVX0..3" :model))
         (:mul   (:x 2 0.50 1 "M0 M1" :model)       (:hvx1024 3 0.50 1 "HVX0..3" :model))
         (:fadd  (:x 3 0.50 1 "M0 M1" :model)       (:hvx1024 3 0.50 1 "HVX0..3" :model))
         (:fmul  (:x 3 0.50 1 "M0 M1" :model)       (:hvx1024 3 0.50 1 "HVX0..3" :model))
         (:fma   (:x 4 0.50 1 "M0 M1" :model)       (:hvx1024 3 0.50 1 "HVX0..3" :model))
         (:load  (:x 3 0.50 1 "LD0 LD1" :model)     (:hvx1024 3 0.50 1 "VTCM0..1" :model))
         (:store (:x 2 0.50 1 "ST0 ST1" :model)     (:hvx1024 2 0.50 1 "VTCM0..1" :model))))

(defhexagoncost hexagon-adsp-v68
  :unit :cycle
  :doc "Qualcomm Hexagon V68 aDSP (4 low-power audio/DSP threads, scalar-only baseline, no VTCM)"
  :props (:features nil :threads 4 :hvx-bytes 0 :vtcm-bytes 0)
  :rows ((:alu   (:x 1 0.50 1 "S0 M0" :model))
         (:mul   (:x 2 1.00 1 "M0" :model))
         (:fadd  (:x 4 1.00 1 "M0" :model))
         (:fmul  (:x 4 1.00 1 "M0" :model))
         (:fma   (:x 5 1.00 1 "M0" :model))
         (:load  (:x 4 0.50 1 "LD0 LD1" :model))
         (:store (:x 2 1.00 1 "ST0" :model))))

;;; ---- declarative subsystem profiles & FastRPC offload cost estimator -----------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *hex-cost-profiles*
    '((:cdsp-v66 :domain :cdsp :version 66 :threads 4 :hvx-bytes 128 :hvx-pipes 2
                 :hmx-macs-per-cycle 0 :vtcm-bytes 262144 :clock-ghz 1.0d0
                 :ioctl-ns 45000 :dmabuf-sync-fixed-ns 2000 :dmabuf-sync-ns-per-kb 40
                 :copy-fixed-ns 5000 :copy-ns-per-kb 260 :ddr-spill-factor 2.5d0)
      (:cdsp-v68 :domain :cdsp :version 68 :threads 6 :hvx-bytes 128 :hvx-pipes 4
                 :hmx-macs-per-cycle 2048 :vtcm-bytes 4194304 :clock-ghz 1.2d0
                 :ioctl-ns 35000 :dmabuf-sync-fixed-ns 1500 :dmabuf-sync-ns-per-kb 32
                 :copy-fixed-ns 4000 :copy-ns-per-kb 220 :ddr-spill-factor 2.2d0)
      (:cdsp-v73 :domain :cdsp :version 73 :threads 6 :hvx-bytes 128 :hvx-pipes 4
                 :hmx-macs-per-cycle 4096 :vtcm-bytes 8388608 :clock-ghz 1.4d0
                 :ioctl-ns 28000 :dmabuf-sync-fixed-ns 1200 :dmabuf-sync-ns-per-kb 24
                 :copy-fixed-ns 3500 :copy-ns-per-kb 180 :ddr-spill-factor 2.0d0)
      (:cdsp-v79 :domain :cdsp :version 79 :threads 6 :hvx-bytes 128 :hvx-pipes 6
                 :hmx-macs-per-cycle 8192 :vtcm-bytes 8388608 :clock-ghz 1.6d0
                 :ioctl-ns 25000 :dmabuf-sync-fixed-ns 1000 :dmabuf-sync-ns-per-kb 20
                 :copy-fixed-ns 3000 :copy-ns-per-kb 160 :ddr-spill-factor 2.0d0)
      (:adsp-v68 :domain :adsp :version 68 :threads 4 :hvx-bytes 0 :hvx-pipes 0
                 :hmx-macs-per-cycle 0 :vtcm-bytes 0 :clock-ghz 0.6d0
                 :ioctl-ns 65000 :dmabuf-sync-fixed-ns 2500 :dmabuf-sync-ns-per-kb 60
                 :copy-fixed-ns 6000 :copy-ns-per-kb 320 :ddr-spill-factor 1.5d0))
    "Declarative Hexagon NPU/cDSP/aDSP hardware profiles (all latencies in nanoseconds).
     VTCM sizes: 256 KiB (v66), 4 MiB (v68), 8 MiB (v73/v79). FastRPC ioctl and DMA-buf/copy
     numbers are conservative model estimates (unverified on hardware until profiled on device).")

  (defun hex-cost-profile (name)
    "Return the hardware profile plist for NAME (e.g. :cdsp-v68, :adsp-v68)"
    (or (cdr (assoc name *hex-cost-profiles*))
        (error "hexagon cost: unknown profile ~S (known: ~{~S~^ ~})"
               name (mapcar #'car *hex-cost-profiles*))))

  (defun hex-vtcm-fits-p (profile working-set-bytes)
    "T when WORKING-SET-BYTES fits inside PROFILE's on-chip VTCM SRAM"
    (let* ((p (if (keywordp profile) (hex-cost-profile profile) profile))
           (vtcm (getf p :vtcm-bytes)))
      (and (> vtcm 0) (<= working-set-bytes vtcm))))

  (defun hex-transfer-cost-ns (profile bytes &key (zero-copy t))
    "Estimated memory transfer / cache-coherency cost in nanoseconds for BYTES.
     ZERO-COPY t models DMA-buf/ION SMMU mapping (cache clean/invalidate only);
     ZERO-COPY nil models copy-in/copy-out bounce buffering."
    (if (<= bytes 0)
        0
        (let* ((p (if (keywordp profile) (hex-cost-profile profile) profile))
               (kb (/ (float bytes 1d0) 1024.0d0)))
          (round (if zero-copy
                     (+ (getf p :dmabuf-sync-fixed-ns) (* kb (getf p :dmabuf-sync-ns-per-kb)))
                     (+ (getf p :copy-fixed-ns) (* kb (getf p :copy-ns-per-kb))))))))

  (defun hex-compute-cost-ns (profile op-kind count &key (working-set 0))
    "Estimated DSP execution time in nanoseconds for COUNT operations of OP-KIND on PROFILE.
     OP-KIND: :scalar, :audio-fir, :hvx-i8, :hvx-i16, :hvx-i32, :hvx-f16, :hvx-f32, :hmx-matmul."
    (let* ((p (if (keywordp profile) (hex-cost-profile profile) profile))
           (clk (getf p :clock-ghz))
           (threads (getf p :threads))
           (hvx-b (getf p :hvx-bytes))
           (hvx-p (getf p :hvx-pipes))
           (hmx (getf p :hmx-macs-per-cycle))
           (vtcm-fit (hex-vtcm-fits-p p working-set))
           (mem-mult (if (or (= working-set 0) vtcm-fit) 1.0d0 (getf p :ddr-spill-factor)))
           (unit :scalar)
           (ops-per-cycle 1.0d0))
      (ecase op-kind
        (:scalar
         ;; Single-thread scalar ALU (VLIW up to 2 scalar ALUs/cycle)
         (setq unit :scalar ops-per-cycle 2.0d0))
        (:audio-fir
         ;; Parallel audio DSP MACs across threads (2 MACs/cycle/thread)
         (setq unit :dsp-threads ops-per-cycle (* 2.0d0 threads)))
        (:hvx-i8
         (if (> hvx-p 0)
             (setq unit :hvx ops-per-cycle (* (float hvx-b 1d0) hvx-p))
             (setq unit :scalar ops-per-cycle (* 2.0d0 threads))))
        ((:hvx-i16 :hvx-f16)
         (if (> hvx-p 0)
             (setq unit :hvx ops-per-cycle (* (/ (float hvx-b 1d0) 2.0d0) hvx-p))
             (setq unit :scalar ops-per-cycle (* 1.5d0 threads))))
        ((:hvx-i32 :hvx-f32)
         (if (> hvx-p 0)
             (setq unit :hvx ops-per-cycle (* (/ (float hvx-b 1d0) 4.0d0) hvx-p))
             (setq unit :scalar ops-per-cycle (* 1.0d0 threads))))
        (:hmx-matmul
         (cond ((> hmx 0)
                (setq unit :hmx ops-per-cycle (float hmx 1d0)))
               ((> hvx-p 0)
                (setq unit :hvx ops-per-cycle (* (float hvx-b 1d0) hvx-p)))
               (t
                (setq unit :scalar ops-per-cycle (* 2.0d0 threads))))))
      (let* ((cycles (* (/ (float (max 1 count) 1d0) ops-per-cycle) mem-mult))
             (ns (max 1 (round (/ cycles clk)))))
        (values ns unit vtcm-fit))))

  (defun hex-offload-cost (profile op-kind count &key (in-bytes 0) (out-bytes 0) (working-set 0) (zero-copy t))
    "Total FastRPC offload cost breakdown on PROFILE for COUNT ops of OP-KIND:
     returns (:profile P :total-ns N :ioctl-ns I :transfer-ns T :compute-ns C :vtcm-fit BOOL :unit U)."
    (let* ((p (if (keywordp profile) (hex-cost-profile profile) profile))
           (ioctl-ns (getf p :ioctl-ns))
           (xfer-ns (hex-transfer-cost-ns p (+ in-bytes out-bytes) :zero-copy zero-copy)))
      (multiple-value-bind (comp-ns unit vtcm-fit)
          (hex-compute-cost-ns p op-kind count :working-set working-set)
        (list :profile (if (keywordp profile) profile (getf p :domain))
              :total-ns (+ ioctl-ns xfer-ns comp-ns)
              :ioctl-ns ioctl-ns
              :transfer-ns xfer-ns
              :compute-ns comp-ns
              :vtcm-fit vtcm-fit
              :unit unit))))

  (defun hex-host-cpu-cost-ns (op-kind count &key (cpu-ghz 2.4d0) (simd-bytes 16))
    "Baseline host CPU (e.g. A64 128-bit NEON) cost in nanoseconds with zero RPC latency"
    (let ((ops-per-cycle
            (ecase op-kind
              (:scalar 3.0d0)
              (:audio-fir 4.0d0)
              (:hvx-i8 (* 2.0d0 (float simd-bytes 1d0)))
              ((:hvx-i16 :hvx-f16) (* 2.0d0 (/ (float simd-bytes 1d0) 2.0d0)))
              ((:hvx-i32 :hvx-f32) (* 2.0d0 (/ (float simd-bytes 1d0) 4.0d0)))
              (:hmx-matmul (* 2.0d0 (float simd-bytes 1d0))))))
      (max 1 (round (/ (/ (float (max 1 count) 1d0) ops-per-cycle) cpu-ghz)))))

  (defun hex-choose-target (op-kind count &key (in-bytes 0) (out-bytes 0) (working-set 0)
                                               (zero-copy t) (cdsp :cdsp-v68) (adsp :adsp-v68)
                                               (cpu-ghz 2.4d0) (simd-bytes 16))
    "Compare host :cpu vs CDSP and ADSP offload for a workload; returns (:target T :cost-ns N :candidates ...)"
    (let* ((cpu-ns (hex-host-cpu-cost-ns op-kind count :cpu-ghz cpu-ghz :simd-bytes simd-bytes))
           (cdsp-r (hex-offload-cost cdsp op-kind count :in-bytes in-bytes :out-bytes out-bytes
                                     :working-set working-set :zero-copy zero-copy))
           (adsp-r (hex-offload-cost adsp op-kind count :in-bytes in-bytes :out-bytes out-bytes
                                     :working-set working-set :zero-copy zero-copy))
           (cands (list (list :target :cpu :total-ns cpu-ns :ioctl-ns 0 :transfer-ns 0 :compute-ns cpu-ns)
                        (list* :target cdsp cdsp-r)
                        (list* :target adsp adsp-r)))
           (best (car (stable-sort (copy-list cands) #'< :key (lambda (c) (getf c :total-ns))))))
      (list :target (getf best :target)
            :cost-ns (getf best :total-ns)
            :candidates cands))))
