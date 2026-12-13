;;;; costmanifest.lisp - test driver for tools/cost-manifest.lisp (test cost_manifest).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded after XSPE_CORE, representative CPU/GPU/NPU/coproc/bufplan/passplan/hostisa files, and
;;;; tools/cost-manifest.lisp. Adds a small bufplan host, shared bus contention model, and synthetic
;;;; network/storage peripheral calls (including unmeasured nil entries) to prove any new peripheral
;;;; or cost key flows automatically into cost-manifest.json without editing tools/cost-manifest.lisp.

(in-package :core)

(define-buffer-host :manifest-test-gpu
  :memories ((:host-wc :where :host :cpu :wc :gpu :local)
             (:host-wb :where :host :cpu :cached :gpu :local :ops (:clean :inv))
             (:device  :where :device :cpu :none :gpu :local))
  :rates (((:cpu :write :host-wc) 60000)
          ((:cpu :read :host-wb) 100000)
          ((:gpu :read :device) nil)
          ((:display :fetch :linear) 2))
  :engines ((:cpu-copy) (:gpu-copy) (:gpu-compute))
  :in-flight 2)

(defcontend manifest-bus
  :algorithm :share
  :resources ((:dram :mbps 25600 :efficiency-permille 750)
              (:pcie-gen4 :mbps nil)))

(defapicall :network "udp_loopback_rtt"
  :kind :sync :on :round-trip
  :cost (:cpu 4200 :p99 9500)
  :doc "Synthetic network loopback round-trip probe")

(defapicall :storage "nvme_rand_read_4k"
  :kind :sync :on :kernel
  :cost (:cpu nil)
  :doc "Synthetic unmeasured storage random read probe")

(emit-cost-manifest *standard-output*)
