;;;; package.lisp - the ISA.HEXAGON package: Qualcomm's Hexagon DSP (QDSP6) on one description; its state contract.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.hexagon
  (:use :cl :core)
  (:export
    ;; CPU models (model.lisp, model/*.lisp): one per architecture version
    #:hexagon-models #:hexagon-model-isa #:hexagon-model-sub-isa #:with-hexagon-model
    #:v5 #:v55 #:v60 #:v62 #:v65 #:v66 #:v67 #:v68 #:v69 #:v71 #:v73 #:v75 #:v79 #:v81 #:v83 #:v85
    ;; the state (state.lisp)
    #:hexagon #:make-hexagon #:hexagon-p #:copy-hexagon
    #:hex-r #:hex-p #:hex-c #:hex-g #:hex-s #:hex-pc #:hex-npc #:hex-exc #:hex-faddr #:hex-stop
    #:hex-refused #:hex-refused-insn #:hex-trapno #:hex-packets
    ;; system mode (sys.lisp): a machine's view of a thread
    #:hex-sysmode #:hex-semi #:hex-tlb #:hex-tlbn #:hex-startmask #:hex-resumemask #:hex-nmimask
    #:hex-share-globals #:*hex-irq-lines* #:hex-dev-sreg-read #:hex-dev-sreg-write #:hex-dev-ciad #:hex-int-lowest-p
    #:+exc-trap0+
    ;; the encodings and semantics (defhex.lisp, gen/)
    #:defhexinsn #:hex-insn-info #:hex-insns
    ;; the guest role (packet.lisp, exec.lisp, asm.lisp), per model: v73-step, v73-run ...
    #:hex-start #:hex-encode #:hex-packet #:hex-assemble #:hex-insn-name
    ;; FastRPC kernel interface & raw Hexagon ELF32 packaging (kmd.lisp)
    #:*fastrpc-ioctls* #:*adsprpc-ioctls* #:*fastrpc-constants* #:*fastrpc-uapi-constants*
    #:*fastrpc-struct-names* #:*adsprpc-struct-names*
    #:fastrpc-ioctl-number #:adsprpc-ioctl-number #:fastrpc-constant
    #:fastrpc-ioctl #:adsprpc-ioctl #:fastrpc-const
    #:fastrpc-scalars #:fastrpc-scalars-ex
    #:fastrpc-scalars-attr #:fastrpc-scalars-method #:fastrpc-scalars-inbufs #:fastrpc-scalars-outbufs
    #:fastrpc-scalars-inhandles #:fastrpc-scalars-outhandles #:fastrpc-scalars-length
    #:*fastrpc-ref-kernel* #:*fastrpc-ref-trace*
    #:+fastrpc-abi-none+ #:+fastrpc-abi-mainline+ #:+fastrpc-abi-adsprpc+
    #:fastrpc-dev #:make-fastrpc-dev #:fastrpc-abi #:fastrpc-domain #:fastrpc-fd #:fastrpc-pd-ready
    #:fastrpc-arch-ver #:fastrpc-hvx-128b #:fastrpc-vtcm-page #:fastrpc-unsigned-pd-ok
    #:fastrpc-buf-fd #:fastrpc-buf-map #:fastrpc-buf-size #:fastrpc-buf-dsp-va
    #:fastrpc-open #:fastrpc-open-node #:fastrpc-close #:fastrpc-query-cap #:fastrpc-probe-caps
    #:fastrpc-alloc-dmabuf #:fastrpc-register-dmabuf #:fastrpc-mem-map #:fastrpc-mem-unmap #:fastrpc-free-buf
    #:fastrpc-init-attach #:fastrpc-init-unsigned-pd #:fastrpc-set-latency
    #:fastrpc-invoke-reset #:fastrpc-invoke-add-arg #:fastrpc-invoke-add-buf #:fastrpc-invoke-call
    #:+hex-elf-em-hexagon+ #:+hex-elf-et-exec+ #:+hex-elf-et-dyn+
    #:hex-elf #:make-hex-elf #:hex-elf-bytes #:hex-elf-size #:hex-elf-text-off #:hex-elf-text-size #:hex-elf-why
    #:hex-elf-mach-flags #:hex-elf-write #:hex-elf-pack-packets
    ;; declarative Hexagon NPU / cDSP / aDSP cost model (cost.lisp)
    #:*hexagon-cost* #:*hex-cost-profiles* #:defhexagoncost
    #:hex-cost-profile #:hex-vtcm-fits-p #:hex-transfer-cost-ns #:hex-compute-cost-ns
    #:hex-offload-cost #:hex-host-cpu-cost-ns #:hex-choose-target))
