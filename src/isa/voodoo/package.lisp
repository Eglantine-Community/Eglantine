;;;; package.lisp - the 3dfx Voodoo Graphics (SST-1) and Voodoo2, described as an ISA.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.voodoo
  (:use :cl :core)
  (:export
   ;; the machine and its state
   #:voodoo #:vd #:make-vd #:vd-gfx #:vd-fb #:vd-tex #:vd-reg #:vd-treg #:vd-clut #:vd-reset #:vd-model-tmus
   #:vd-pixels-in #:vd-pixels-out #:vd-zfunc-fail #:vd-afunc-fail #:vd-chroma-fail #:vd-triangles
   #:vd-swaps #:vd-front #:vd-refused
   ;; the register table and the fields
   #:vd-register-table #:vd-bit-table #:vd-registers #:vd-bit-tables #:vd-reg-address #:vd-reg-name
   #:vd-field #:vd-fields #:vd-field-list #:vd-set-field
   ;; the instructions: register writes and the memory ports
   #:defvd #:vd-write #:vd-read #:vd-write-float #:vd-lfb-write16 #:vd-lfb-read16 #:vd-tex-write
   #:vd-commands #:vd-sem-body #:vd-writes #:vd-command-of
   ;; the combine units, as semantics
   #:vd-cc #:vd-combine #:vd-combine-expr #:vd-combine-config #:vd-combine-configs #:vd-tc
   ;; the reference rasterizer
   #:vd-pixel #:vd-buffer-base #:vd-row-pixels #:vd-texel #:vd-dither #:vd-fog-alpha #:vd-wfloat #:vd-blend-1
   ;; costs and plans
   #:vd-cost #:vd-op-plan #:vd-op-commands #:*vd-cost-classes*
   ;; the platform
   #:host-pci-find #:host-pci-read32 #:host-pci-write32 #:host-phys-map #:host-phys-unmap
   #:host-vd-write32 #:host-vd-write16 #:host-vd-read32 #:vd-card-open
   ;; the card as a display (display.lisp)
   #:vd-display-open #:vd-display-begin #:vd-display-put2 #:vd-display-swap #:vd-display-close
   #:vd-rgb565 #:vd-out #:vd-in #:vd-lfb-in #:vd-lfb-in16 #:vd-fifo-wait #:vd-idle #:*vd-card* #:*vd-ref*
   #:vd-display-use #:vd-display-layout #:vd-out16 #:vd-restore #:*vd-shadow* #:*vd-scale* #:+vd-lfb-base+
   #:*vd-chip-shadow* #:*vd-chip-shadow-set* #:vd-shadow-reset #:vd-shadow-write #:vd-shadow-write-state
   #:vd-lfb-out #:vd-lfb-out16 #:vd-lfb-mode-val #:vd-shadow-clip #:vd-shadow-fastfill #:do-vd-lfb-read-box
   #:vd-texel-encode #:vd-texel-decode-error #:vd-choose-tex-format
   #:+vd-tex-base-idx+ #:+vd-tex-w+ #:+vd-tex-h+ #:+vd-tex-format+ #:+vd-tex-lod+
   #:+vd-tex-aspect+ #:+vd-tex-wider+ #:+vd-tex-clamp-s+ #:+vd-tex-clamp-t+
   #:*vd-tmu-last-texels* #:*vd-tmu-wrapped*
   #:vd-pow2 #:vd-log2 #:vd-round-div
   #:vd-tmu-reset #:vd-tmu-regs #:vd-tmu-lod-offset #:vd-tmu-upload
   #:vd-swap-pair #:vd-shadow-plane #:vd-tri-plane-12 #:vd-tri-vertices #:vd-with-tri-12-4
   #:+vd-screen-w+ #:+vd-screen-h+ #:vd-state-plan #:vd-cost-model #:vd-config-register))
