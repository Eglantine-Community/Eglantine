;;;; passplan.lisp - Lowered C99 test for the zero-allocation Data-Oriented heterogeneous DAG evaluator
;;;; (pp-rt-table, pp-rt-dag, pp-rt-pick-domain, pp-rt-set-domain-avail, pp-rt-solve-dag in src/core/passplan.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :core)

;; Declarative 3-domain asymmetric topology (PPU / SPU 256 KiB Local Store / RSX)
(define-pass-host :rt-cell
  :architecture :heterogeneous
  :engines ((:ppu :memory :xdr :pass-capable nil
                  :ops (:dispatch :copy :fill :clear :write-back :flip)
                  :base-cost 10 :launch-cost 0 :per-item-cost 40
                  :switch-cost 0 :async-with (:spu :rsx))
            (:spu :memory :local-store :local-capacity 262144 :pass-capable nil
                  :ops (:dispatch :copy :fill)
                  :base-cost 4 :launch-cost 4000 :per-item-cost 3
                  :switch-cost 0 :async-with (:ppu :rsx))
            (:rsx :memory :gddr3 :pass-capable t
                  :ops (:draw :clear :resolve :flip)
                  :base-cost 4 :launch-cost 18000 :per-item-cost 1
                  :switch-cost 10 :async-with (:ppu :spu)))
  :transfers ((:xdr         :local-store :launch 800  :per-kib 12 :domains (:host :copy))
              (:local-store :xdr         :launch 800  :per-kib 12 :domains (:host :copy))
              (:local-store :gddr3       :launch 2000 :per-kib 30 :domains (:copy :vertex))
              (:xdr         :gddr3       :launch 3000 :per-kib 40 :domains (:host :copy)))
  :barriers ((:rt-mfc-sync  :cost 8  :domains (:copy :shader :vertex))
             (:rt-rsx-sync  :cost 16 :domains (:color :depth :texture))
             (:rt-host-sync :cost 20 :domains (:host))
             (:rt-all-sync  :cost 90 :domains (:all))))

;; Declarative specialised accelerator topology (CPU + NPU + userspace Crypto engine)
(define-pass-host :rt-edge
  :architecture :heterogeneous
  :engines ((:cpu    :memory :host :pass-capable nil
                     :ops (:dispatch :copy :fill :tensor :matmul :crypto-aes :crypto-sha)
                     :base-cost 10 :launch-cost 0 :per-item-cost 20
                     :op-item-cost ((:crypto-aes . 12) (:matmul . 30))
                     :switch-cost 0 :async-with (:npu :crypto))
            (:npu    :memory :npu-sram :local-capacity 4194304 :min-bytes 4096 :pass-capable nil
                     :ops (:tensor :matmul)
                     :base-cost 5 :launch-cost 20000 :per-item-cost 1
                     :switch-cost 0 :async-with (:cpu :crypto))
            (:crypto :memory :host :min-bytes 1024 :pass-capable nil
                     :ops (:crypto-aes :crypto-sha)
                     :base-cost 4 :launch-cost 8000 :per-item-cost 1
                     :switch-cost 0 :async-with (:cpu :npu)))
  :transfers ((:host     :npu-sram :launch 2000 :per-kib 10 :domains (:host :copy))
              (:npu-sram :host     :launch 2000 :per-kib 10 :domains (:host :copy)))
  :barriers ((:edge-dma  :cost 10 :domains (:copy :shader))
             (:edge-host :cost 14 :domains (:host))
             (:edge-all  :cost 80 :domains (:all))))

(define-passplan-rt-table init-rt-rdna :rdna)
(define-passplan-rt-table init-rt-apu  :rdna-apu)
(define-passplan-rt-table init-rt-cell :rt-cell)
(define-passplan-rt-table init-rt-edge :rt-edge)

(defconstant +rdna-host+  (passplan-mem-index :rdna :host))
(defconstant +rdna-dev+   (passplan-mem-index :rdna :device))
(defconstant +apu-host+   (passplan-mem-index :rdna-apu :host))
(defconstant +cell-xdr+   (passplan-mem-index :rt-cell :xdr))
(defconstant +cell-gddr+  (passplan-mem-index :rt-cell :gddr3))
(defconstant +edge-host+  (passplan-mem-index :rt-edge :host))
(defconstant +edge-crypto+ (passplan-domain-index :rt-edge :crypto))
(defconstant +edge-npu+    (passplan-domain-index :rt-edge :npu))
(defconstant +op-aes+     (passplan-op-code :rt-edge :crypto-aes))
(defconstant +op-matmul+  (passplan-op-code :rt-edge :matmul))

(defvar *rt-rdna* (make-pp-rt-table))
(defvar *rt-apu*  (make-pp-rt-table))
(defvar *rt-cell* (make-pp-rt-table))
(defvar *rt-edge* (make-pp-rt-table))
(defvar *rt-dag*  (make-pp-rt-dag))
(declaim (type pp-rt-table *rt-rdna* *rt-apu* *rt-cell* *rt-edge*)
         (type pp-rt-dag *rt-dag*))

(defun show-u32 (label v)
  (declare (type string label) (type u32 v))
  (host-write-string label)
  (host-write-udec v)
  (host-newline))

(define-entry main "main" ()
  (init-rt-rdna *rt-rdna*)
  (init-rt-apu  *rt-apu*)
  (init-rt-cell *rt-cell*)
  (init-rt-edge *rt-edge*)

  ;; 1. Discrete PCIe (:rdna) vs Unified Memory (:rdna-apu)
  ;;    domain 0 = :cpu, domain 1 = :graphics
  (show-u32 "rdna-small-draw: "
            (pp-rt-pick-domain *rt-rdna* +pp-op-draw+ 512 1024 +rdna-host+ +rdna-host+))
  (show-u32 "apu-small-draw: "
            (pp-rt-pick-domain *rt-apu*  +pp-op-draw+ 512 1024 +apu-host+  +apu-host+))
  (show-u32 "rdna-big-draw: "
            (pp-rt-pick-domain *rt-rdna* +pp-op-draw+ 1000000 1048576 +rdna-host+ +rdna-dev+))
  (show-u32 "rdna-small-clear: "
            (pp-rt-pick-domain *rt-rdna* +pp-op-clear+ 1024 4096 #xFFFFFFFF #xFFFFFFFF))
  (show-u32 "rdna-big-clear: "
            (pp-rt-pick-domain *rt-rdna* +pp-op-clear+ 262144 1048576 #xFFFFFFFF #xFFFFFFFF))

  ;; 2. Runtime DAG solver: dead clear DCE + cross-memory min-cut + transfer flags
  (pp-rt-dag-reset *rt-dag*)
  ;; op 0: dead clear on res 1 (overwritten by op 1)
  (pp-rt-dag-add-op *rt-dag* +pp-op-clear+ 262144 1048576 0 1 #xFFFFFFFF #xFFFFFFFF 1 0)
  ;; op 1: live clear on res 1
  (pp-rt-dag-add-op *rt-dag* +pp-op-clear+ 262144 1048576 0 1 #xFFFFFFFF #xFFFFFFFF 1 0)
  ;; op 2: small host fill on res 2 -> :cpu (0)
  (pp-rt-dag-add-op *rt-dag* +pp-op-fill+ 256 4096 0 2 +rdna-host+ #xFFFFFFFF 1 0)
  ;; op 3: heavy draw reading res 2 -> :graphics (1) with xfer-in = 1
  (pp-rt-dag-add-op *rt-dag* +pp-op-draw+ 500000 4096 2 1 #xFFFFFFFF +rdna-dev+ 0 0)
  (let ((cost (pp-rt-solve-dag *rt-dag* *rt-rdna*)))
    (declare (type u64 cost))
    (host-write-string "dag-cost-nonzero: ")
    (host-write-udec (if (> cost 0) 1 0))
    (host-newline)
    (show-u32 "dag-op0-dead: " (aref (ppd-op-dead *rt-dag*) 0))
    (show-u32 "dag-op1-dead: " (aref (ppd-op-dead *rt-dag*) 1))
    (show-u32 "dag-op2-dom: "  (aref (ppd-op-domain *rt-dag*) 2))
    (show-u32 "dag-op3-dom: "  (aref (ppd-op-domain *rt-dag*) 3))
    (show-u32 "dag-op3-xfer: " (aref (ppd-op-xfer-in *rt-dag*) 3)))

  ;; 3. 3-domain asymmetric topology (0=:ppu, 1=:spu 256 KiB cap, 2=:rsx)
  (show-u32 "cell-64k-dispatch: "
            (pp-rt-pick-domain *rt-cell* +pp-op-dispatch+ 20000 65536 +cell-xdr+ +cell-xdr+))
  (show-u32 "cell-512k-dispatch: "
            (pp-rt-pick-domain *rt-cell* +pp-op-dispatch+ 20000 524288 +cell-xdr+ +cell-xdr+))
  (show-u32 "cell-draw: "
            (pp-rt-pick-domain *rt-cell* +pp-op-draw+ 200000 65536 +cell-xdr+ +cell-gddr+))

  ;; 4. Specialised accelerators (0=:cpu, 1=:npu, 2=:crypto) + runtime availability toggle
  (show-u32 "edge-small-aes: "
            (pp-rt-pick-domain *rt-edge* +op-aes+ 256 256 +edge-host+ +edge-host+))
  (show-u32 "edge-large-aes: "
            (pp-rt-pick-domain *rt-edge* +op-aes+ 65536 65536 +edge-host+ +edge-host+))
  (show-u32 "edge-matmul: "
            (pp-rt-pick-domain *rt-edge* +op-matmul+ 16384 65536 +edge-host+ +edge-host+))
  ;; Disable :crypto and :npu at runtime (e.g. device node absent / inaccessible) -> CPU fallback (0)!
  (pp-rt-set-domain-avail *rt-edge* +edge-crypto+ 0)
  (pp-rt-set-domain-avail *rt-edge* +edge-npu+ 0)
  (show-u32 "edge-large-aes-fallback: "
            (pp-rt-pick-domain *rt-edge* +op-aes+ 65536 65536 +edge-host+ +edge-host+))
  (show-u32 "edge-matmul-fallback: "
            (pp-rt-pick-domain *rt-edge* +op-matmul+ 16384 65536 +edge-host+ +edge-host+)))
