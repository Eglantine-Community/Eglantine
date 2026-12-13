;;;; package.lisp - the ISA.RDNA package: AMD's RDNA shader ISA (gfx10: encodings, a decoder, semantics).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.rdna
  (:use :cl :core)
  (:export
    ;; the render-target tiling (tile.lisp)
    #:rt-tile-offset #:+tile-mode-render-target+
    #:std-tile-offset #:+tile-mode-std-256b+ #:+tile-mode-std-4kb+ #:+tile-mode-std-64kb+
    ;; the descriptors' formats (desc.lisp)
    #:rdna-desc-format
    ;; the state (state.lisp)
    #:rdna #:make-rdna #:rdna-p #:copy-rdna #:rdna-gfx
    #:rdna-sgpr #:rdna-vgpr #:rdna-scc #:rdna-wave64 #:rdna-mode #:rdna-status #:rdna-trapsts
    #:rdna-pc #:rdna-npc #:rdna-exc
    #:+exc-none+ #:+exc-illegal+ #:+rdna-lanes+ #:+rdna-vgprs+ #:rdna-vgpr-index
    #:+src-vcc-lo+ #:+src-vcc-hi+ #:+src-ttmp0+ #:+src-m0+ #:+src-null+ #:+src-exec-lo+ #:+src-exec-hi+
    #:+src-zero+ #:+src-sdwa+ #:+src-dpp16+ #:+src-dpp8+ #:+src-dpp8fi+ #:+src-vccz+ #:+src-execz+
    #:+src-scc+ #:+src-literal+ #:+src-vgpr0+
    ;; the encoding families and the opcode table (defrdna.lisp)
    #:defrdnafmt #:defrdnaenc #:rdna-format #:rdna-formats #:rdna-format-index #:rdna-format-fields
    #:rdna-encoding #:rdna-encodings #:rdna-field #:define-rdna-classifier
    #:defrdnavop3 #:defrdnatail #:rdna-vop3-forms #:rdna-tail
    ;; the run-time classifier (formats.lisp) and the decoder (decode.lisp)
    #:rdna-format-of #:rdna-format-dwords #:rdna-decode #:rdna-insn-dwords #:rdna-say-op
    ;; the ROCm host's combinations (rop.lisp)
    #:*rocm-combinations* #:rocm-combination-roles #:rocm-rop-plan
    ;; the cost models (cost.lisp, cost/<vendor>/<family>/<chip>.lisp)
    #:defrdnacost #:*rdna-cost* #:rdna-op-cost-units
    ;; the code object ROCm loads (elf.lisp)
    #:rdna-code-object
    ;; semantics (sem.lisp, gen/sem-<table>.lisp)
    #:defrdnasem #:defrdnasem-hand #:find-rdna-sem #:rdna-sem-list #:rdnas-name #:rdnas-width #:rdnas-body
    #:rdnas-hand #:rdna-int-valu #:rdna-float-valu #:rdna-forms-named
    ;; amdgpu DRM kernel interface (kmd.lisp) and GFX10 compute PM4 builder (pm4.lisp)
    #:amdgpu #:make-amdgpu #:amdgpu-open #:amdgpu-query-info #:amdgpu-query-memory #:amdgpu-vram-visible-p
    #:amdgpu-ctx-create #:amdgpu-ctx-destroy
    #:amdgpu-syncobj-create #:amdgpu-syncobj-destroy #:amdgpu-bo-alloc #:amdgpu-bo-userptr #:amdgpu-bo-free
    #:amdgpu-bo-export-dmabuf #:amdgpu-bo-import-dmabuf
    #:amdgpu-submit #:amdgpu-submit-at #:amdgpu-wait-cs #:amdgpu-wait-syncobj #:amdgpu-close
    #:amdgpu-fd #:amdgpu-ctx #:amdgpu-device-id #:amdgpu-family #:amdgpu-cu-count
    #:amdgpu-ids-flags #:amdgpu-pcie-gen #:amdgpu-pcie-num-lanes #:amdgpu-vram-total #:amdgpu-vram-visible
    #:amdgpu-gpu-counter-freq #:amdgpu-wave-size #:amdgpu-gc-major #:amdgpu-gc-minor
    #:amdgpu-ib-size-align #:amdgpu-compute-rings #:amdgpu-seq
    #:amdgpu-bo-va #:amdgpu-bo-map #:amdgpu-bo-handle #:amdgpu-bo-bytes #:amdgpu-bo-userptr-addr #:amdgpu-cs-userptr
    #:host-amdgpu-close
    #:host-amdgpu-map-write32 #:host-amdgpu-map-write64 #:host-amdgpu-map-read32 #:host-amdgpu-map-read64
    #:host-amdgpu-map-put-span #:host-amdgpu-map-put-pages #:host-amdgpu-map-put-span64 #:host-amdgpu-map-get-span
    #:host-amdgpu-pages-addr
    #:host-amdgpu-now-ns #:host-amdgpu-map-to-guest #:host-amdgpu-map-to-host #:amdgpu-const
    ;; the encoder (encode.lisp): a kernel of our own written at build time (src/present/amframe.lisp)
    #:rdna-encode #:rdna-encode-vop3 #:rdna-inline-operand #:rdna-vgpr-operand
    #:rdna-ib #:make-rdna-ib #:rdna-ib-base #:rdna-ib-pos #:rdna-ib-reset #:rdna-ib-reset-at #:rdna-ib-emit #:rdna-ib-write-data32
    #:rdna-ib-cs-flush #:rdna-ib-acquire-mem #:rdna-ib-release-ts #:rdna-ib-pad
    #:rdna-ib-dispatch-w32 #:rdna-ib-dispatch-w32-mode #:rdna-ib-dispatch-w32-2d #:rdna-ib-dispatch-w32-2d-nosync
    #:+pm4-acquire-mem+ #:+gcr-gl0-gl1-inv+ #:+gcr-icache-inv+ #:+gcr-gl2-wb-inv+ #:+gcr-all-inv+
    #:+gfx10-rsrc1-base+ #:+gfx12-rsrc1-base+ #:+rdna-rsrc1-base+
    ;; the wave executor (rdnaexec.lisp)
    #:+rdna-exec-running+ #:+rdna-exec-ended+ #:+rdna-exec-refused+ #:+rdna-exec-limit+ #:+rdna-exec-fault+
    #:*rdna-exec-faults* #:*rdna-exec-status* #:*rdna-exec-steps* #:*rdna-exec-bad-op*
    #:rdna-exec-reset-mem #:rdna-exec-map-va
    #:rdna-exec-mem-read8 #:rdna-exec-mem-write8 #:rdna-exec-mem-read16 #:rdna-exec-mem-write16
    #:rdna-exec-mem-read32 #:rdna-exec-mem-write32 #:rdna-exec-mem-read64 #:rdna-exec-mem-write64
    #:rdna-exec-prog-put #:rdna-exec-set-nprog #:rdna-exec-init
    #:rdna-sgpr-get32 #:rdna-sgpr-set32 #:rdna-sgpr-get64 #:rdna-sgpr-set64
    #:rdna-vgpr-get32 #:rdna-vgpr-set32 #:rdna-vgpr-get64 #:rdna-vgpr-set64
    #:rdna-exec-mask #:rdna-vcc-mask #:rdna-set-exec-mask #:rdna-set-vcc-mask
    #:rdna-exec-step #:rdna-exec-run #:rdna-exec-dispatch-w32))
