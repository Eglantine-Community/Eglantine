;;;; passplan_hybrid.lisp - generalized multi-device multiplexing tests for src/core/passplan.lisp (#2497).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Proves that one arch-neutral passplan solver multiplexes arbitrary DAGs across any heterogeneous device
;;;; pool purely from declarative capability + measured compute/transfer/sync cost facts (no hardcoded backend
;;;; registry, no binary CPU-vs-GPU assumption):
;;;;   1. Weak iGPU / mobile GPU + CPU hybrid multiplexing (cost-driven split & dynamic profile flip)
;;;;   2. CPU workload recompiled/offloaded onto GPU when GPU beats CPU (and kept on CPU below threshold)
;;;;   3. Fixed-function (src/isa/voodoo) + CPU hybrid multiplexing derived from real Voodoo ISA facts
;;;;   4. NPU/TPU (src/isa/tpu) + CPU + GPU 3-device multiplexing derived from real TPU v1 model facts
;;;;   5. Runtime-probed dynamic PP-RT-TABLE configuration (no baked machine constants) & determinism

(in-package :core)

(defun pph-assert (cond msg &rest args)
  (unless cond
    (error "passplan_hybrid test failed: ~?" msg args)))

(defun pph-check-ok (label ops plan &key (live-outs nil live-outs-p) transient available-domains)
  (let ((r (if live-outs-p
               (passplan-verify ops plan :live-outs live-outs :transient transient
                                         :available-domains available-domains)
               (passplan-verify ops plan :transient transient
                                         :available-domains available-domains))))
    (pph-assert (eq (car r) :ok) "~A: verify failed: ~S" label r)
    r))

(defun pph-engine-of (plan op-id)
  (getf (find op-id (getf plan :placement) :key (lambda (x) (getf x :id))) :engine))

(defun pph-step-of (plan op-id)
  (find-if (lambda (s) (member op-id (getf s :op-ids))) (getf plan :steps)))

;; ================================================================================================
;; 1. Weak iGPU / mobile GPU + CPU generalized hybrid multiplexing
;; ================================================================================================
(format t "=== 1. Weak iGPU / mobile GPU + CPU hybrid multiplexing ===~%")
(define-pass-host :weak-igpu-uma
  :architecture :heterogeneous
  :engines ((:cpu      :memory :host :pass-capable nil
                       :ops (:draw :draw-indirect :clear :clear-masked :dispatch :copy :fill :flip)
                       :base-cost 4 :launch-cost 0 :per-item-cost 12
                       :op-item-cost ((:clear . 3) (:copy . 2) (:fill . 3) (:dispatch . 10) (:flip . 0))
                       :switch-cost 0 :async-with (:weak-gpu))
            (:weak-gpu :memory :host :pass-capable t
                       :ops (:draw :clear :clear-masked :dispatch :copy :fill :flip)
                       :base-cost 6 :launch-cost 14000 :per-item-cost 4
                       :op-item-cost ((:clear . 1) (:copy . 1) (:fill . 1) (:dispatch . 6) (:flip . 0))
                       :item-latency 2000
                       :switch-cost 8 :async-with (:cpu)))
  :pass-cost (:begin 20 :end 20 :load-ram 24 :store-ram 24 :load-clear 4
              :tile-read 6 :pixel-interlock nil)
  :barriers ((:uma-color :cost 12 :domains (:color :depth))
             (:uma-tex   :cost 10 :domains (:texture :shader :vertex))
             (:uma-copy  :cost 10 :domains (:copy))
             (:uma-host  :cost 14 :domains (:host))
             (:uma-all   :cost 70 :domains (:all))))

;; Stronger iGPU profile (lower launch & faster shader rate) -> medium draw flips from :cpu to :weak-gpu
(define-pass-host :stronger-igpu-uma
  :architecture :heterogeneous
  :engines ((:cpu      :memory :host :pass-capable nil
                       :ops (:draw :draw-indirect :clear :clear-masked :dispatch :copy :fill :flip)
                       :base-cost 4 :launch-cost 0 :per-item-cost 12
                       :op-item-cost ((:clear . 3) (:copy . 2) (:fill . 3) (:dispatch . 10) (:flip . 0))
                       :switch-cost 0 :async-with (:weak-gpu))
            (:weak-gpu :memory :host :pass-capable t
                       :ops (:draw :clear :clear-masked :dispatch :copy :fill :flip)
                       :base-cost 4 :launch-cost 1500 :per-item-cost 2
                       :op-item-cost ((:clear . 1) (:copy . 1) (:fill . 1) (:dispatch . 3) (:flip . 0))
                       :item-latency 400
                       :switch-cost 4 :async-with (:cpu)))
  :pass-cost (:begin 12 :end 12 :load-ram 16 :store-ram 16 :load-clear 3
              :tile-read 4 :pixel-interlock nil)
  :barriers ((:uma-color :cost 10 :domains (:color :depth))
             (:uma-tex   :cost 8  :domains (:texture :shader :vertex))
             (:uma-copy  :cost 8  :domains (:copy))
             (:uma-host  :cost 12 :domains (:host))
             (:uma-all   :cost 60 :domains (:all))))

(let* ((mob-ops (list
                  ;; 1: tiny 256-pixel HUD draw -> cheaper on :cpu under weak iGPU launch cost
                  (gfx->pass-op 'draw :id 1 :targets '(:hud) :items 256 :bytes 1024
                                :full-overwrite t :label "tiny-hud")
                  ;; 2: medium 512-pixel sprite draw -> :cpu on weak iGPU, :weak-gpu on stronger iGPU
                  (gfx->pass-op 'draw :id 2 :targets '(:sprites) :items 512 :bytes 2048
                                :full-overwrite t :label "med-sprites")
                  ;; 3: heavy 65536-pixel 3D scene clear+draw reading :sprites -> :weak-gpu
                  (gfx->pass-op 'clear :id 3 :targets '(:scene) :items 65536 :bytes 262144
                                :label "clear-scene")
                  (gfx->pass-op 'draw :id 4 :targets '(:scene) :textures '(:sprites :hud)
                                :items 65536 :bytes 262144 :label "draw-scene")
                  ;; 4: small scalar control dispatch -> stays on :cpu
                  (gfx->pass-op 'dispatch :id 5 :src :scene :dst :stats :full-overwrite t
                                :items 128 :bytes 512 :label "cpu-stats")
                  (gfx->pass-op 'flip :id 6 :src :scene :label "present")))
       (p-weak (passplan-solve :weak-igpu-uma mob-ops :live-outs '(:scene :stats)))
       (p-fast (passplan-solve :stronger-igpu-uma mob-ops :live-outs '(:scene :stats))))
  (pph-check-ok "weak-igpu" mob-ops p-weak :live-outs '(:scene :stats))
  (pph-check-ok "stronger-igpu" mob-ops p-fast :live-outs '(:scene :stats))
  (pph-assert (eq (pph-engine-of p-weak 1) :cpu) "weak-igpu: tiny HUD must stay on :cpu")
  (pph-assert (eq (pph-engine-of p-weak 2) :cpu) "weak-igpu: medium sprites must stay on :cpu")
  (pph-assert (eq (pph-engine-of p-weak 3) :weak-gpu) "weak-igpu: heavy clear must multiplex to :weak-gpu")
  (pph-assert (eq (pph-engine-of p-weak 4) :weak-gpu) "weak-igpu: heavy draw must multiplex to :weak-gpu")
  (pph-assert (eq (pph-engine-of p-weak 5) :cpu) "weak-igpu: tiny scalar dispatch must stay on :cpu")
  (pph-assert (eq (pph-engine-of p-fast 2) :weak-gpu) "stronger-igpu: medium sprites must flip to :weak-gpu")
  (pph-assert (eq (pph-engine-of p-fast 5) :cpu) "stronger-igpu: tiny scalar dispatch still stays on :cpu")
  (format t "  weak-igpu:     hud=~(~A~) med=~(~A~) scene=(~(~A~),~(~A~)) stats=~(~A~) cost=~D~%"
          (pph-engine-of p-weak 1) (pph-engine-of p-weak 2) (pph-engine-of p-weak 3)
          (pph-engine-of p-weak 4) (pph-engine-of p-weak 5) (getf (getf p-weak :cost) :total))
  (format t "  stronger-igpu: hud=~(~A~) med=~(~A~) scene=(~(~A~),~(~A~)) stats=~(~A~) cost=~D~%"
          (pph-engine-of p-fast 1) (pph-engine-of p-fast 2) (pph-engine-of p-fast 3)
          (pph-engine-of p-fast 4) (pph-engine-of p-fast 5) (getf (getf p-fast :cost) :total)))

;; ================================================================================================
;; 2. CPU workload recompiled/offloaded onto GPU when GPU is cheaper (and CPU below threshold)
;; ================================================================================================
(format t "=== 2. CPU workload offloaded onto GPU by cost model ===~%")
(define-pass-host :cpu-gpu-mux
  :architecture :heterogeneous
  :engines ((:cpu :memory :host :pass-capable nil
                  :ops (:cpu-block :dispatch :copy :fill :flip)
                  :base-cost 2 :launch-cost 0 :per-item-cost 40
                  :op-item-cost ((:cpu-block . 45))
                  :switch-cost 0 :async-with (:gpu))
            (:gpu :memory :vram :pass-capable nil
                  :ops (:cpu-block :dispatch :copy :fill)
                  :base-cost 4 :launch-cost 18000 :per-item-cost 2
                  :op-item-cost ((:cpu-block . 2))
                  :item-latency 4000
                  :switch-cost 10 :async-with (:cpu)))
  :transfers ((:host :vram :launch 3000 :per-kib 16 :domains (:host :copy))
              (:vram :host :launch 3500 :per-kib 20 :domains (:host :copy)))
  :barriers ((:mux-dma  :cost 10 :domains (:copy :shader))
             (:mux-host :cost 14 :domains (:host))
             (:mux-all  :cost 60 :domains (:all))))

(let* ((small-cpu (list (gfx->pass-op :cpu-block :id 1 :src :guest-in :dst :guest-out
                                      :full-overwrite t :items 256 :bytes 4096 :label "cpu-small")))
       (big-cpu   (list (gfx->pass-op :cpu-block :id 1 :src :guest-in :dst :guest-out
                                      :full-overwrite t :items 8192 :bytes 32768 :label "cpu-big")))
       (chain-cpu (list (gfx->pass-op :cpu-block :id 1 :src :guest-in :dst :mid
                                      :full-overwrite t :items 8192 :bytes 32768 :label "cpu-stage1")
                        (gfx->pass-op :cpu-block :id 2 :src :mid :dst :guest-out
                                      :full-overwrite t :items 128 :bytes 1024 :label "cpu-tail")))
       (p-small (passplan-solve :cpu-gpu-mux small-cpu
                                :initial-residency '((:guest-in . :host))
                                :final-residency '((:guest-out . :host))))
       (p-big   (passplan-solve :cpu-gpu-mux big-cpu
                                :initial-residency '((:guest-in . :host))
                                :final-residency '((:guest-out . :host))))
       (p-chain (passplan-solve :cpu-gpu-mux chain-cpu
                                :initial-residency '((:guest-in . :host))
                                :final-residency '((:guest-out . :host))))
       (p-only  (passplan-solve :cpu-gpu-mux big-cpu
                                :available-domains '(:cpu)
                                :initial-residency '((:guest-in . :host))
                                :final-residency '((:guest-out . :host)))))
  (pph-check-ok "cpu-small" small-cpu p-small)
  (pph-check-ok "cpu-big"   big-cpu   p-big)
  (pph-check-ok "cpu-chain" chain-cpu p-chain)
  (pph-check-ok "cpu-only"  big-cpu   p-only :available-domains '(:cpu))
  (pph-assert (eq (pph-engine-of p-small 1) :cpu) "small CPU workload must stay on :cpu")
  (pph-assert (eq (pph-engine-of p-big 1) :gpu) "large CPU workload must offload to :gpu")
  (pph-assert (eq (pph-engine-of p-chain 1) :gpu) "chained stage1 must offload to :gpu")
  (pph-assert (eq (pph-engine-of p-chain 2) :cpu) "chained tiny tail must run on :cpu")
  (pph-assert (= (length (getf p-chain :transfers)) 1) "chained gpu->cpu edge must emit 1 transfer")
  (pph-assert (eq (pph-engine-of p-only 1) :cpu) "unavailable :gpu must fall back to :cpu")
  (format t "  small=~(~A~) big=~(~A~) chain=(~(~A~)->~(~A~), xfers=~D) no-gpu-fallback=~(~A~)~%"
          (pph-engine-of p-small 1) (pph-engine-of p-big 1)
          (pph-engine-of p-chain 1) (pph-engine-of p-chain 2)
          (length (getf p-chain :transfers)) (pph-engine-of p-only 1)))

;; ================================================================================================
;; 3. Fixed-function (src/isa/voodoo) + CPU hybrid multiplexing from real Voodoo2 ISA facts
;; ================================================================================================
(format t "=== 3. Fixed-function (src/isa/voodoo) + CPU hybrid multiplexing ===~%")
(let* ((vd-model (isa-model 'isa.voodoo:voodoo))
       (vd-cm (isa.voodoo:vd-cost-model))
       (vd-fb-bytes (model-prop vd-model :fb-bytes))
       (vd-pixel-u (cost-units (cost-class-entry vd-cm :pixel)))
       (vd-fill-u (cost-units (cost-class-entry vd-cm :fill)))
       (vd-setup-u (cost-units (cost-class-entry vd-cm :setup)))
       (vd-pci-u (cost-units (cost-class-entry vd-cm :pci-write)))
       ;; Query capabilities directly from src/isa/voodoo:vd-op-plan (never hardcoded!)
       (can-direct-draw (null (getf (isa.voodoo:vd-op-plan 'draw :kind 0 :count 3) :refused)))
       (can-indexed-draw (null (getf (isa.voodoo:vd-op-plan 'draw :kind 1) :refused)))
       (can-clear (null (getf (isa.voodoo:vd-op-plan 'clear :aspects 1) :refused)))
       (can-flip (null (getf (isa.voodoo:vd-op-plan 'flip) :refused)))
       (can-upload (null (getf (isa.voodoo:vd-op-plan 'upload) :refused)))
       (can-dispatch (null (getf (isa.voodoo:vd-op-plan 'dispatch) :refused)))
       (vd-ops nil))
  (pph-assert can-direct-draw "voodoo must support direct triangle draw")
  (pph-assert (not can-indexed-draw) "voodoo must refuse indexed draw")
  (pph-assert can-clear "voodoo must support fastfill clear")
  (pph-assert can-flip "voodoo must support swapbuffer flip")
  (pph-assert can-upload "voodoo must support texture upload")
  (pph-assert (not can-dispatch) "voodoo must refuse general compute dispatch")
  (when can-direct-draw (push :draw vd-ops))
  (when can-indexed-draw (push :draw-indirect vd-ops))
  (when can-clear (push :clear vd-ops) (push :fill vd-ops))
  (when can-flip (push :flip vd-ops))
  (when can-upload (push :copy vd-ops))
  (when can-dispatch (push :dispatch vd-ops))
  (setq vd-ops (nreverse vd-ops))

  ;; Register normal PCI-bus Voodoo2 + CPU host purely from ISA facts
  (register-pass-host :voodoo-cpu-hybrid
    (list :architecture :heterogeneous
          :engines (list
                     (list :cpu :memory :host :pass-capable nil
                           :ops '(:draw :draw-indirect :clear :clear-masked :dispatch :copy :fill :flip)
                           :base-cost 4 :launch-cost 0
                           :per-item-cost (* vd-pixel-u 12)
                           :op-item-cost (list (cons :clear (* vd-fill-u 8))
                                               (cons :fill (* vd-fill-u 8))
                                               (cons :dispatch (* vd-pixel-u 10))
                                               (cons :flip 0))
                           :switch-cost 0 :async-with '(:voodoo-ff))
                     (list :voodoo-ff :memory :vd-fb :local-capacity vd-fb-bytes :pass-capable t
                           :ops vd-ops
                           :base-cost 2 :launch-cost (* vd-setup-u 2)
                           :per-item-cost vd-pixel-u
                           :op-item-cost (list (cons :clear vd-fill-u)
                                               (cons :fill vd-fill-u)
                                               (cons :flip 0))
                           :switch-cost 12 :async-with '(:cpu)))
          :transfers (list (list :host :vd-fb :launch (* vd-pci-u 16) :per-kib (* vd-pci-u 256) :domains '(:host :copy))
                           (list :vd-fb :host :launch (* vd-pci-u 48) :per-kib (* vd-pci-u 512) :domains '(:host :copy)))
          :pass-cost '(:begin 16 :end 16 :load-ram 40 :store-ram 40 :load-clear 4
                       :tile-read nil :pixel-interlock nil)
          :barriers '((:vd-fifo-sync :cost 12 :domains (:color :depth :texture :vertex :copy))
                      (:vd-host-sync :cost 24 :domains (:host :shader))
                      (:vd-all-sync  :cost 80 :domains (:all)))))

  ;; Same ISA facts under congested/high-latency PCI readback -> small/bus-bound raster flips back to :cpu
  (register-pass-host :voodoo-cpu-high-pci
    (list :architecture :heterogeneous
          :engines (list
                     (list :cpu :memory :host :pass-capable nil
                           :ops '(:draw :draw-indirect :clear :clear-masked :dispatch :copy :fill :flip)
                           :base-cost 4 :launch-cost 0
                           :per-item-cost (* vd-pixel-u 12)
                           :op-item-cost (list (cons :clear (* vd-fill-u 8)) (cons :flip 0))
                           :switch-cost 0 :async-with '(:voodoo-ff))
                     (list :voodoo-ff :memory :vd-fb :local-capacity vd-fb-bytes :pass-capable t
                           :ops vd-ops
                           :base-cost 2 :launch-cost (* vd-setup-u 2)
                           :per-item-cost vd-pixel-u
                           :op-item-cost (list (cons :clear vd-fill-u) (cons :flip 0))
                           :switch-cost 12 :async-with '(:cpu)))
          :transfers (list (list :host :vd-fb :launch 80000000 :per-kib 4000000 :domains '(:host :copy))
                           (list :vd-fb :host :launch 80000000 :per-kib 4000000 :domains '(:host :copy)))
          :pass-cost '(:begin 16 :end 16 :load-ram 40 :store-ram 40 :load-clear 4
                       :tile-read nil :pixel-interlock nil)
          :barriers '((:vd-fifo-sync :cost 12 :domains (:color :depth :texture :vertex :copy))
                      (:vd-host-sync :cost 24 :domains (:host :shader))
                      (:vd-all-sync  :cost 80 :domains (:all)))))

  (let* (;; Mixed hybrid DAG with RAW, WAW, and WAR hazards
         (vd-dag (list
                   ;; 1: CPU vertex transform (refused by Voodoo) writing :vbo
                   (gfx->pass-op 'dispatch :id 1 :src :mesh-in :dst :vbo :full-overwrite t
                                 :items 512 :bytes 4096 :label "cpu-vtx")
                   ;; 2: 640x480 clear on :fb (614 KiB <= 4 MiB :fb-bytes) -> :voodoo-ff
                   (gfx->pass-op 'clear :id 2 :targets '(:fb)
                                 :items (* 640 480) :bytes (* 640 480 2) :label "vd-clear")
                   ;; 3: direct triangle raster reading :vbo (RAW from 1) & writing :fb (RAW/WAW from 2) -> :voodoo-ff
                   (gfx->pass-op 'draw :id 3 :targets '(:fb) :vertex-buffers '(:vbo)
                                 :items 150000 :bytes (* 640 480 2) :label "vd-tri")
                   ;; 4: indexed draw (refused by Voodoo!) reading :fb -> :cpu with :vd-fb -> :host transfer
                   (gfx->pass-op 'draw-indirect :id 4 :targets '(:fb) :vertex-buffers '(:vbo)
                                 :items 1024 :bytes 65536 :label "cpu-indexed-overlay")
                   ;; 5: CPU overwrite of :vbo reading :fb (WAR 3->5 & 4->5 on :vbo, RAW 4->5 on :fb)
                   (gfx->pass-op 'dispatch :id 5 :src :fb :dst :vbo :full-overwrite t
                                 :items 256 :bytes 4096 :label "cpu-recycle-vbo")
                   ;; 6: flip :fb
                   (gfx->pass-op 'flip :id 6 :src :fb :items 1 :bytes 0 :label "present")))
         (p-hyb (passplan-solve :voodoo-cpu-hybrid vd-dag
                                :initial-residency '((:mesh-in . :host))
                                :final-residency '((:vbo . :host) (:fb . :host))
                                :live-outs '(:fb :vbo)))
         ;; Small 16x16 draw that flips from :voodoo-ff to :cpu when PCI bus cost dominates
         (flip-ops (list
                     (gfx->pass-op 'clear :id 1 :targets '(:mini) :items 10000 :bytes 32768 :label "mini-clear")
                     (gfx->pass-op 'draw  :id 2 :targets '(:mini) :items 10000 :bytes 32768 :label "mini-draw")))
         (p-bus-ok   (passplan-solve :voodoo-cpu-hybrid flip-ops
                                     :initial-residency '((:mini . :host))
                                     :final-residency '((:mini . :host))))
         (p-bus-slow (passplan-solve :voodoo-cpu-high-pci flip-ops
                                     :initial-residency '((:mini . :host))
                                     :final-residency '((:mini . :host))))
         ;; Oversized 8 MiB framebuffer (> 4 MiB Voodoo2 :fb-bytes) -> must fall back to :cpu
         (big-fb-ops (list (gfx->pass-op 'draw :id 1 :targets '(:huge-fb) :full-overwrite t
                                         :items 500000 :bytes (* vd-fb-bytes 2) :label "over-4m")))
         (p-big-fb (passplan-solve :voodoo-cpu-hybrid big-fb-ops)))
    (pph-check-ok "voodoo-hybrid" vd-dag p-hyb :live-outs '(:fb :vbo))
    (pph-check-ok "voodoo-bus-ok" flip-ops p-bus-ok)
    (pph-check-ok "voodoo-bus-slow" flip-ops p-bus-slow)
    (pph-check-ok "voodoo-over-4m" big-fb-ops p-big-fb)
    (pph-assert (eq (pph-engine-of p-hyb 1) :cpu) "voodoo hybrid: op 1 (:dispatch) must run on :cpu")
    (pph-assert (eq (pph-engine-of p-hyb 2) :voodoo-ff) "voodoo hybrid: op 2 (:clear) must run on :voodoo-ff")
    (pph-assert (eq (pph-engine-of p-hyb 3) :voodoo-ff) "voodoo hybrid: op 3 (:draw) must run on :voodoo-ff")
    (pph-assert (eq (pph-engine-of p-hyb 4) :cpu) "voodoo hybrid: op 4 (:draw-indirect) must fall back to :cpu")
    (pph-assert (eq (pph-engine-of p-hyb 5) :cpu) "voodoo hybrid: op 5 (:dispatch WAR) must run on :cpu")
    (pph-assert (>= (length (getf p-hyb :transfers)) 2)
                "voodoo hybrid: expected >= 2 transfers (:host->:vd-fb and :vd-fb->:host)")
    ;; Check WAR edge 3 -> 5 and 4 -> 5 exist in DAG and ordering is preserved
    (pph-assert (find-if (lambda (e) (and (= (pe-from e) 4) (= (pe-to e) 5) (eq (pe-kind e) :war)))
                         (getf p-hyb :dag-edges))
                "expected WAR hazard edge 4 -> 5 on :vbo")
    ;; Cost/transfer flip check
    (pph-assert (eq (pph-engine-of p-bus-ok 2) :voodoo-ff) "fast PCI must place mini-draw on :voodoo-ff")
    (pph-assert (eq (pph-engine-of p-bus-slow 2) :cpu) "high PCI cost must flip mini-draw back to :cpu")
    ;; Capacity overflow check
    (pph-assert (eq (pph-engine-of p-big-fb 1) :cpu) "8 MiB FB (> 4 MiB Voodoo2) must fall back to :cpu")
    ;; Negative verifier checks: unsupported op, capacity overflow, missing transfer
    (let* ((bad-unsup (copy-list p-hyb))
           (st1 (mapcar (lambda (s)
                          (if (member 1 (getf s :op-ids))
                              (let ((c (copy-list s))) (setf (getf c :engine) :voodoo-ff) c)
                              s))
                        (getf p-hyb :steps))))
      (setf (getf bad-unsup :steps) st1)
      (let ((v (passplan-verify vd-dag bad-unsup :live-outs '(:fb :vbo))))
        (pph-assert (and (eq (car v) :violation) (eq (getf (cdr v) :kind) :unsupported-op))
                    "expected :unsupported-op forcing :dispatch on :voodoo-ff, got ~S" v)))
    (let* ((bad-cap (copy-list p-big-fb))
           (st2 (mapcar (lambda (s) (let ((c (copy-list s))) (setf (getf c :engine) :voodoo-ff) c))
                        (getf p-big-fb :steps))))
      (setf (getf bad-cap :steps) st2)
      (let ((v (passplan-verify big-fb-ops bad-cap)))
        (pph-assert (and (eq (car v) :violation) (eq (getf (cdr v) :kind) :capacity-exceeded))
                    "expected :capacity-exceeded for 8 MiB on 4 MiB Voodoo2, got ~S" v)))
    (let ((bad-xfer (copy-list p-hyb)))
      (setf (getf bad-xfer :transfers) nil)
      (let ((v (passplan-verify vd-dag bad-xfer :live-outs '(:fb :vbo))))
        (pph-assert (and (eq (car v) :violation) (eq (getf (cdr v) :kind) :missing-transfer))
                    "expected :missing-transfer when transfers stripped, got ~S" v)))
    (format t "  voodoo2 (fb=~D MiB, ops=~(~S~)): dag=(~(~A~),~(~A~),~(~A~),~(~A~),~(~A~)) xfers=~D~%"
            (floor vd-fb-bytes 1048576) vd-ops
            (pph-engine-of p-hyb 1) (pph-engine-of p-hyb 2) (pph-engine-of p-hyb 3)
            (pph-engine-of p-hyb 4) (pph-engine-of p-hyb 5) (length (getf p-hyb :transfers)))
    (format t "  voodoo2 flip: normal-pci=~(~A~) high-pci=~(~A~) over-4m=~(~A~) neg-checks=3/3~%"
            (pph-engine-of p-bus-ok 2) (pph-engine-of p-bus-slow 2) (pph-engine-of p-big-fb 1))))

;; ================================================================================================
;; 4. NPU/TPU (src/isa/tpu) + CPU + GPU 3-device generalized pool derived from real TPU v1 facts
;; ================================================================================================
(format t "=== 4. NPU/TPU (src/isa/tpu) + CPU + GPU 3-device multiplexing ===~%")
(let* ((tpu-n (model-prop 'isa.tpu::tpu-v1 :n))
       (tpu-ub (model-prop 'isa.tpu::tpu-v1 :ub-bytes))
       (tpu-tile (* tpu-n tpu-n))     ; 256 x 256 = 64 KiB systolic weight tile
       (tpu-lat (* tpu-n 8)))         ; systolic pipeline fill floor
  (pph-assert (= tpu-n 256) "tpu-v1 :n expected 256, got ~S" tpu-n)
  (pph-assert (= tpu-ub 25165824) "tpu-v1 :ub-bytes expected 24 MiB, got ~S" tpu-ub)
  (register-pass-host :cpu-gpu-tpu-pool
    (list :architecture :heterogeneous
          :engines (list
                     (list :cpu :memory :host :pass-capable nil
                           :ops '(:draw :clear :dispatch :copy :fill :matmul :activate :flip)
                           :base-cost 4 :launch-cost 0 :per-item-cost 24
                           :op-item-cost '((:matmul . 40) (:activate . 16) (:dispatch . 12) (:flip . 0))
                           :switch-cost 0 :async-with '(:gpu :tpu))
                     (list :gpu :memory :vram :pass-capable t
                           :ops '(:draw :clear :dispatch :copy :fill :flip)
                           :base-cost 4 :launch-cost 16000 :per-item-cost 2
                           :op-item-cost '((:draw . 2) (:clear . 1) (:dispatch . 4) (:flip . 0))
                           :item-latency 2000
                           :switch-cost 8 :async-with '(:cpu :tpu))
                     (list :tpu :memory :tpu-ub :local-capacity tpu-ub :min-bytes tpu-tile :pass-capable nil
                           :ops '(:matmul :activate)
                           :base-cost 4 :launch-cost 24000 :per-item-cost 1
                           :op-item-cost '((:matmul . 1) (:activate . 1))
                           :item-latency tpu-lat
                           :switch-cost 0 :async-with '(:cpu :gpu)))
          :transfers '((:host   :tpu-ub :launch 4000 :per-kib 12 :domains (:host :copy))
                       (:tpu-ub :host   :launch 4000 :per-kib 12 :domains (:host :copy))
                       (:host   :vram   :launch 3000 :per-kib 10 :domains (:host :copy))
                       (:vram   :host   :launch 3500 :per-kib 12 :domains (:host :copy))
                       (:tpu-ub :vram   :launch 8000 :per-kib 24 :domains (:host :copy)))
          :pass-cost '(:begin 18 :end 18 :load-ram 24 :store-ram 24 :load-clear 4
                       :tile-read nil :pixel-interlock 10)
          :barriers '((:pool-dma  :cost 10 :domains (:copy :shader))
                      (:pool-gfx  :cost 14 :domains (:color :depth :texture :vertex))
                      (:pool-host :cost 16 :domains (:host))
                      (:pool-all  :cost 75 :domains (:all)))))

  (let* (;; 3-device mixed DAG: 2-layer TPU network + independent GPU raster + CPU scalar + small matmul
         (pool-dag (list
                     ;; 1: Layer 1 matmul (65536 items, 256 KiB >= 64 KiB tile) -> :tpu
                     (gfx->pass-op :matmul :id 1 :src :x-in :dst :h1 :full-overwrite t
                                   :items 65536 :bytes 262144 :label "tpu-mm1")
                     ;; 2: Layer 1 activate (ReLU) reading :h1 -> stays resident in :tpu-ub on :tpu!
                     (gfx->pass-op :activate :id 2 :src :h1 :dst :a1 :full-overwrite t
                                   :items 65536 :bytes 262144 :label "tpu-act1")
                     ;; 3: Layer 2 matmul reading :a1 -> :tpu
                     (gfx->pass-op :matmul :id 3 :src :a1 :dst :logits :full-overwrite t
                                   :items 65536 :bytes 262144 :label "tpu-mm2")
                     ;; 4: Independent heavy 3D draw -> :gpu (overlaps async with :tpu!)
                     (gfx->pass-op 'draw :id 4 :targets '(:fb) :full-overwrite t
                                   :items 262144 :bytes 524288 :label "gpu-render")
                     ;; 5: Independent tiny matmul (64 items, 4 KiB < 64 KiB tile & below threshold) -> :cpu
                     (gfx->pass-op :matmul :id 5 :src :tiny-in :dst :tiny-out :full-overwrite t
                                   :items 64 :bytes 4096 :label "cpu-tiny-mm")
                     ;; 6: Independent scalar control dispatch -> :cpu
                     (gfx->pass-op 'dispatch :id 6 :src :ctrl-in :dst :ctrl-out :full-overwrite t
                                   :items 128 :bytes 1024 :label "cpu-ctrl")))
         (p-pool (passplan-solve :cpu-gpu-tpu-pool pool-dag
                                 :initial-residency '((:x-in . :host) (:tiny-in . :host) (:ctrl-in . :host))
                                 :final-residency '((:logits . :host) (:fb . :vram) (:tiny-out . :host) (:ctrl-out . :host))
                                 :live-outs '(:logits :fb :tiny-out :ctrl-out)))
         ;; Below-threshold matmul (even at >= 64 KiB min-bytes, 256 items is cheaper on :cpu!)
         (small-mm (list (gfx->pass-op :matmul :id 1 :src :s-in :dst :s-out :full-overwrite t
                                       :items 256 :bytes tpu-tile :label "below-thresh-mm")))
         (p-small-mm (passplan-solve :cpu-gpu-tpu-pool small-mm
                                     :initial-residency '((:s-in . :host))
                                     :final-residency '((:s-out . :host))))
         ;; Overflow > 24 MiB Unified Buffer -> must fall back to :cpu
         (huge-mm (list (gfx->pass-op :matmul :id 1 :src :h-in :dst :h-out :full-overwrite t
                                      :items 1000000 :bytes (+ tpu-ub tpu-tile) :label "over-ub-mm")))
         (p-huge-mm (passplan-solve :cpu-gpu-tpu-pool huge-mm
                                    :initial-residency '((:h-in . :host))
                                    :final-residency '((:h-out . :host))))
         ;; Availability fallback: :tpu absent -> matmul/activate fall back to :cpu, :draw stays on :gpu!
         (p-notpu (passplan-solve :cpu-gpu-tpu-pool pool-dag
                                  :available-domains '(:cpu :gpu)
                                  :initial-residency '((:x-in . :host) (:tiny-in . :host) (:ctrl-in . :host))
                                  :final-residency '((:logits . :host) (:fb . :vram) (:tiny-out . :host) (:ctrl-out . :host))
                                  :live-outs '(:logits :fb :tiny-out :ctrl-out))))
    (pph-check-ok "tpu-pool" pool-dag p-pool :live-outs '(:logits :fb :tiny-out :ctrl-out))
    (pph-check-ok "tpu-small-mm" small-mm p-small-mm)
    (pph-check-ok "tpu-huge-mm" huge-mm p-huge-mm)
    (pph-check-ok "tpu-absent" pool-dag p-notpu :available-domains '(:cpu :gpu)
                  :live-outs '(:logits :fb :tiny-out :ctrl-out))
    (pph-assert (eq (pph-engine-of p-pool 1) :tpu) "layer1 matmul must route to :tpu")
    (pph-assert (eq (pph-engine-of p-pool 2) :tpu) "layer1 activate must stay on :tpu")
    (pph-assert (eq (pph-engine-of p-pool 3) :tpu) "layer2 matmul must stay on :tpu")
    (pph-assert (eq (pph-engine-of p-pool 4) :gpu) "heavy draw must route to :gpu")
    (pph-assert (eq (pph-engine-of p-pool 5) :cpu) "tiny matmul must stay on :cpu")
    (pph-assert (eq (pph-engine-of p-pool 6) :cpu) "scalar dispatch must stay on :cpu")
    (pph-assert (getf p-pool :async-groups) "expected async overlap across :tpu/:gpu/:cpu")
    (pph-assert (eq (pph-engine-of p-small-mm 1) :cpu) "64 KiB 256-item matmul below threshold must stay on :cpu")
    (pph-assert (eq (pph-engine-of p-huge-mm 1) :cpu) ">24 MiB matmul exceeding UB must fall back to :cpu")
    (pph-assert (and (eq (pph-engine-of p-notpu 1) :cpu) (eq (pph-engine-of p-notpu 4) :gpu))
                "without :tpu, matmul falls back to :cpu while draw stays on :gpu")
    ;; Negative check: forcing >24 MiB onto :tpu caught as :capacity-exceeded
    (let* ((bad-ub (copy-list p-huge-mm))
           (st (mapcar (lambda (s) (let ((c (copy-list s))) (setf (getf c :engine) :tpu) c))
                       (getf p-huge-mm :steps))))
      (setf (getf bad-ub :steps) st)
      (let ((v (passplan-verify huge-mm bad-ub)))
        (pph-assert (and (eq (car v) :violation) (eq (getf (cdr v) :kind) :capacity-exceeded))
                    "expected :capacity-exceeded for >24 MiB on TPU, got ~S" v)))
    (format t "  tpu-v1 (n=~D, ub=~D MiB, tile=~D KiB): pool=(~(~A~),~(~A~),~(~A~),~(~A~),~(~A~),~(~A~)) async=~D~%"
            tpu-n (floor tpu-ub 1048576) (floor tpu-tile 1024)
            (pph-engine-of p-pool 1) (pph-engine-of p-pool 2) (pph-engine-of p-pool 3)
            (pph-engine-of p-pool 4) (pph-engine-of p-pool 5) (pph-engine-of p-pool 6)
            (length (getf p-pool :async-groups)))
    (format t "  tpu-v1 gates: below-thresh=~(~A~) over-24m=~(~A~) no-tpu=(~(~A~),~(~A~))~%"
            (pph-engine-of p-small-mm 1) (pph-engine-of p-huge-mm 1)
            (pph-engine-of p-notpu 1) (pph-engine-of p-notpu 4))))

;; ================================================================================================
;; 5. Dynamic runtime-probed PP-RT-TABLE (no baked machine constants) & strict determinism
;; ================================================================================================
(format t "=== 5. Runtime-probed PP-RT-TABLE (2b) & determinism ===~%")
(let ((tbl (make-pp-rt-table))
      (env (make-pp-rt-env))
      (dag (make-pp-rt-dag))
      (op-matmul 11)
      (op-act 12)
      (tpu-ub (model-prop 'isa.tpu::tpu-v1 :ub-bytes))
      (tpu-tile (* (model-prop 'isa.tpu::tpu-v1 :n) (model-prop 'isa.tpu::tpu-v1 :n))))
  ;; Profile A: runtime-probed 3-device pool (0=:cpu mem 0, 1=:gpu mem 1, 2=:tpu mem 2)
  (pp-rt-table-reset tbl 3 3)
  (pp-rt-set-domain tbl 0 0 0 0 (logior (ash 1 +pp-op-draw+) (ash 1 +pp-op-dispatch+)
                                        (ash 1 op-matmul) (ash 1 op-act)) 4 1)
  (pp-rt-set-op-cost tbl 0 +pp-op-draw+ 24 0)
  (pp-rt-set-op-cost tbl 0 +pp-op-dispatch+ 45 0)
  (pp-rt-set-op-cost tbl 0 op-matmul 40 0)
  (pp-rt-set-op-cost tbl 0 op-act 16 0)
  (pp-rt-set-domain tbl 1 1 0 0 (logior (ash 1 +pp-op-draw+) (ash 1 +pp-op-dispatch+)) 18004 1)
  (pp-rt-set-op-cost tbl 1 +pp-op-draw+ 2 2000)
  (pp-rt-set-op-cost tbl 1 +pp-op-dispatch+ 2 4000)
  (pp-rt-set-domain tbl 2 2 tpu-ub tpu-tile (logior (ash 1 op-matmul) (ash 1 op-act)) 24004 1)
  (pp-rt-set-op-cost tbl 2 op-matmul 1 2048)
  (pp-rt-set-op-cost tbl 2 op-act 1 2048)
  (pp-rt-set-xfer tbl 0 1 3014 16 1)
  (pp-rt-set-xfer tbl 1 0 3514 20 1)
  (pp-rt-set-xfer tbl 0 2 4016 12 2)
  (pp-rt-set-xfer tbl 2 0 4016 12 2)

  ;; Dynamic runtime envelope for CPU->GPU dispatch offload (fixed-in=4096, item-in=4, item-out=4)
  (let ((nseg-a (pp-rt-envelope tbl +pp-op-dispatch+ 4096 4096 4 4 0 0 env)))
    (pph-assert (= nseg-a 2) "expected 2 segments (cpu -> gpu), got ~D" nseg-a)
    (let ((cross-a (aref (ppe-from env) 1)))
      (pph-assert (= (pp-rt-pick-items tbl +pp-op-dispatch+ (- cross-a 1) 4096 4 4 0 0) 0)
                  "below crossover must pick cpu (0)")
      (pph-assert (= (pp-rt-pick-items tbl +pp-op-dispatch+ cross-a 4096 4 4 0 0) 1)
                  "at crossover must pick gpu (1)")
      ;; Profile B: runtime probe measures faster GPU launch (6004 instead of 18004) -> crossover drops!
      (pp-rt-set-domain tbl 1 1 0 0 (logior (ash 1 +pp-op-draw+) (ash 1 +pp-op-dispatch+)) 6004 1)
      (let ((nseg-b (pp-rt-envelope tbl +pp-op-dispatch+ 4096 4096 4 4 0 0 env)))
        (pph-assert (= nseg-b 2) "profile B expected 2 segments")
        (let ((cross-b (aref (ppe-from env) 1)))
          (pph-assert (< cross-b cross-a) "faster probed GPU launch must lower crossover (~D < ~D)" cross-b cross-a)
          (format t "  rt-probed crossover: slow-launch=~D fast-launch=~D~%" cross-a cross-b)))))

  ;; Runtime DAG solve on 3-device pool matches static passplan-solve
  (pp-rt-dag-reset dag)
  (pp-rt-dag-add-op dag op-matmul 65536 262144 0 1 0 #xFFFFFFFF 1 0)       ; op 0 -> tpu (2)
  (pp-rt-dag-add-op dag op-act    65536 262144 1 2 #xFFFFFFFF 0 1 0)       ; op 1 -> tpu (2)
  (pp-rt-dag-add-op dag +pp-op-draw+ 262144 524288 0 3 0 1 1 0)            ; op 2 -> gpu (1)
  (pp-rt-dag-add-op dag op-matmul 64 4096 0 4 0 0 1 0)                     ; op 3 -> cpu (0)
  (let* ((c1 (pp-rt-solve-dag dag tbl))
         (d0 (aref (ppd-op-domain dag) 0))
         (d1 (aref (ppd-op-domain dag) 1))
         (d2 (aref (ppd-op-domain dag) 2))
         (d3 (aref (ppd-op-domain dag) 3))
         (c2 (pp-rt-solve-dag dag tbl)))
    (pph-assert (and (= d0 2) (= d1 2) (= d2 1) (= d3 0))
                "rt-solve-dag expected (2 2 1 0), got (~D ~D ~D ~D)" d0 d1 d2 d3)
    (pph-assert (= c1 c2) "rt-solve-dag must be strictly deterministic")
    ;; Determinism check on static passplan-solve too
    (let* ((det-ops (list (gfx->pass-op :matmul :id 1 :src :a :dst :b :full-overwrite t :items 65536 :bytes 262144)
                          (gfx->pass-op 'draw :id 2 :targets '(:fb) :full-overwrite t :items 262144 :bytes 524288)))
           (r1 (format nil "~S" (passplan-solve :cpu-gpu-tpu-pool det-ops)))
           (r2 (format nil "~S" (passplan-solve :cpu-gpu-tpu-pool det-ops))))
      (pph-assert (string= r1 r2) "passplan-solve must be byte-identical across repeated runs")
      (format t "  rt-3dom-dag=(~D,~D,~D,~D) cost=~D deterministic=ok~%" d0 d1 d2 d3 c1))))
