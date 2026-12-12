;;;; gpustate.lisp - Golden tests for declarative GPU state-shadow, context-roll elimination,
;;;; hazard-safe draw-batch grouping, and fast-clear/compression metadata state machine across
;;;; all six raw GPU backend profiles (:rdna, :adreno, :i915, :d3dkmt-nvidia, :mali, :rsx).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :core)

(defun gs-check (label got want)
  (if (equal got want)
      (format t "ok ~A: ~S~%" label got)
      (error "FAIL ~A: got ~S want ~S" label got want)))

(format t "=== 1. Declarative Profiles ===~%")
(let ((all-backends '(:rdna :adreno :i915 :d3dkmt-nvidia :mali :rsx)))
  (dolist (b all-backends)
    (let* ((sp (gpu-state-profile b))
           (mp (gpu-meta-profile b))
           (cm (getf mp :color-meta))
           (dm (getf mp :depth-meta)))
      (format t "profile ~(~A~): arch=~(~A~) roll-depth=~D groups=~D slots=~D color=~(~A~) depth=~(~A~)~%"
              b (getf sp :architecture) (getf sp :context-roll-depth)
              (getf sp :ngroups) (getf sp :nslots)
              (getf cm :scheme) (getf dm :scheme)))))

(format t "=== 2. State Diff, Context Rolls & Coalescing ===~%")
;; RDNA: mutating only SH constants & uconfig triggers ZERO context roll
(let* ((s0 '((:render-target 100 200 300 400) (:blend 1 2 3 4) (:sh-constants 10 20 30 40)))
       (s1 '((:render-target 100 200 300 400) (:blend 1 2 3 4) (:sh-constants 10 99 30 88) (:uconfig 5 6)))
       (d  (gpu-state-diff :rdna s0 s1)))
  (gs-check "rdna-sh-only-rolls" (getf d :rolls-context) nil)
  (gs-check "rdna-sh-only-emitted" (getf d :writes-emitted) 4)
  (gs-check "rdna-sh-only-saved" (getf d :writes-saved) 10)
  ;; sh-constants offsets 1 and 3 are non-contiguous (2 packets) + uconfig offsets 0,1 contiguous (1 packet) = 3
  (gs-check "rdna-coalesced-packets" (getf d :packets-emitted) 3))

;; RDNA: mutating blend triggers a context roll
(let* ((s0 '((:blend 1 2 3 4)))
       (s1 '((:blend 1 9 3 4)))
       (d  (gpu-state-diff :rdna s0 s1)))
  (gs-check "rdna-blend-rolls" (getf d :rolls-context) t)
  (gs-check "rdna-blend-stall-cost" (getf d :stall-cost) 35))

;; Intel i915: PIPELINE_SELECT change triggers high stall, 3DSTATE_CONSTANT_* triggers zero stall
(let* ((s0 '((:pipeline-select 1 0) (:sh-constants 1 2 3 4)))
       (s1 '((:pipeline-select 1 0) (:sh-constants 5 6 7 8)))
       (s2 '((:pipeline-select 2 0) (:sh-constants 5 6 7 8)))
       (d1 (gpu-state-diff :i915 s0 s1))
       (d2 (gpu-state-diff :i915 s1 s2)))
  (gs-check "i915-const-no-stall" (getf d1 :rolls-context) nil)
  (gs-check "i915-const-packets-uncoalesced" (getf d1 :packets-emitted) 4)
  (gs-check "i915-pipesel-stall" (getf d2 :rolls-context) t)
  (gs-check "i915-pipesel-cost" (getf d2 :stall-cost) 80))

(format t "=== 3. Batch Shadowing & Hazard-Safe Draw Reordering ===~%")
;; 6 draws alternating blend state A/B with independent targets on draws 1..4,
;; plus a strict RAW dependency from draw 5 -> draw 6 on resource :tex-a.
(let ((draws (list
               (list :id 1 :reads '(:vb1) :writes '(:rt1)
                     :groups '((:render-target 1 1) (:blend 10 20) (:sh-constants 1 2)))
               (list :id 2 :reads '(:vb2) :writes '(:rt2)
                     :groups '((:render-target 1 1) (:blend 30 40) (:sh-constants 3 4)))
               (list :id 3 :reads '(:vb3) :writes '(:rt3)
                     :groups '((:render-target 1 1) (:blend 10 20) (:sh-constants 5 6)))
               (list :id 4 :reads '(:vb4) :writes '(:rt4)
                     :groups '((:render-target 1 1) (:blend 30 40) (:sh-constants 7 8)))
               (list :id 5 :reads '(:vb5) :writes '(:tex-a)
                     :groups '((:render-target 2 2) (:blend 10 20) (:sh-constants 9 10)))
               (list :id 6 :reads '(:tex-a) :writes '(:rt5)
                     :groups '((:render-target 1 1) (:blend 10 20) (:sh-constants 11 12))))))
  (dolist (b '(:rdna :adreno :i915 :d3dkmt-nvidia :mali :rsx))
    (let* ((reord (gpu-state-reorder-draws b draws))
           (ver (gpu-state-verify-reorder draws reord))
           (base (gpu-state-batch-plan b draws))
           (opt (gpu-state-batch-plan b reord)))
      (gs-check (format nil "~(~A~)-verify-reorder" b) (car ver) :ok)
      (gs-check (format nil "~(~A~)-rolls-not-worse" b) (<= (getf opt :rolls-emitted) (getf base :rolls-emitted)) t)
      (format t "~A~%" (gpu-state-report b draws))))
  ;; Verify negative hazard detection: swapping draw 5 and draw 6 must fail verification
  (let* ((bad (list (nth 0 draws) (nth 1 draws) (nth 2 draws) (nth 3 draws) (nth 5 draws) (nth 4 draws)))
         (vbad (gpu-state-verify-reorder draws bad)))
    (gs-check "hazard-swap-rejected" (list (first vbad) (second vbad)) '(:fail :hazard-violated))))

(format t "=== 4. Fast-Clear & Compression Metadata State Machines ===~%")
;; 4a. RDNA: DCC arbitrary clear-color update once, elided on second sample; unsupported format decompresses;
;;     scanout with DCC modifier partial-resolves, without modifier decompresses; HTILE 0/1 vs 0.5 fallback
(multiple-value-bind (tbl pro) (gpu-meta-tracker :rdna)
  (let ((c-full (logior +gm-flag-compressible+ +gm-flag-sample-comp+ +gm-flag-scanout-comp+))
        (c-nosamp +gm-flag-compressible+)
        (d-htile (logior +gm-flag-depth+ +gm-flag-compressible+ +gm-flag-sample-comp+)))
    (gpumeta-register tbl 1 c-full)
    (gpumeta-register tbl 2 c-nosamp)
    (gpumeta-register tbl 3 d-htile)
    (gs-check "rdna-dcc-arb-clear" (gpumeta-on-clear tbl pro 1 #x3E800000 #x3F000000 #x3F400000 #x3F800000 1) +gm-act-meta-fast-clear+)
    (gs-check "rdna-dcc-sample1-color-upd" (gpumeta-on-use tbl pro 1 +gm-use-texture-sample+) +gm-act-fast-clear-color-update+)
    (gs-check "rdna-dcc-sample2-elided" (gpumeta-on-use tbl pro 1 +gm-use-texture-sample+) +gm-act-none+)
    (gs-check "rdna-dcc-scanout-mod-partial" (gpumeta-on-use tbl pro 1 +gm-use-scanout+) +gm-act-partial-resolve+)
    (gs-check "rdna-dcc-scanout2-elided" (gpumeta-on-use tbl pro 1 +gm-use-scanout+) +gm-act-none+)
    (gs-check "rdna-dcc-cpu-decompress" (gpumeta-on-use tbl pro 1 +gm-use-cpu-readback+) +gm-act-decompress+)
    (gs-check "rdna-dcc-cpu2-none" (gpumeta-on-use tbl pro 1 +gm-use-cpu-readback+) +gm-act-none+)
    ;; Unsupported texture format for DCC sampling
    (gs-check "rdna-nosamp-clear" (gpumeta-on-clear tbl pro 2 #x00000000 #x00000000 #x00000000 #x3F800000 1) +gm-act-meta-fast-clear+)
    (gs-check "rdna-nosamp-sample-decomp" (gpumeta-on-use tbl pro 2 +gm-use-texture-sample+) +gm-act-decompress+)
    ;; HTILE depth: 1.0f fast-clears, 0.5f falls back
    (gs-check "rdna-htile-1.0-fast" (gpumeta-on-clear tbl pro 3 #x3F800000 0 0 0 1) +gm-act-meta-fast-clear+)
    (gs-check "rdna-htile-0.5-fallback" (gpumeta-on-clear tbl pro 3 #x3F000000 0 0 0 1) +gm-act-fallback-clear+)
    (gs-check "rdna-htile-after-fallback-state" (gpumeta-state tbl 3) +gm-state-compressed+)))

;; 4b. Intel i915: CCS_E partial resolve on sample -> compressed, full resolve on CPU readback; HiZ depth
(multiple-value-bind (tbl pro) (gpu-meta-tracker :i915)
  (let ((c-ccs (logior +gm-flag-compressible+ +gm-flag-sample-comp+ +gm-flag-scanout-comp+))
        (d-hiz (logior +gm-flag-depth+ +gm-flag-compressible+ +gm-flag-sample-comp+)))
    (gpumeta-register tbl 1 c-ccs)
    (gpumeta-register tbl 2 d-hiz)
    (gs-check "i915-ccs-clear" (gpumeta-on-clear tbl pro 1 #x3F000000 #x3F000000 #x3F000000 #x3F800000 1) +gm-act-meta-fast-clear+)
    (gs-check "i915-ccs-sample1-partial" (gpumeta-on-use tbl pro 1 +gm-use-texture-sample+) +gm-act-partial-resolve+)
    (gs-check "i915-ccs-sample1-state" (gpumeta-state tbl 1) +gm-state-compressed+)
    (gs-check "i915-ccs-sample2-elided" (gpumeta-on-use tbl pro 1 +gm-use-texture-sample+) +gm-act-none+)
    (gs-check "i915-ccs-cpu-full-resolve" (gpumeta-on-use tbl pro 1 +gm-use-cpu-readback+) +gm-act-full-resolve+)
    (gs-check "i915-ccs-cpu-state" (gpumeta-state tbl 1) +gm-state-uncompressed+)
    (gs-check "i915-hiz-clear" (gpumeta-on-clear tbl pro 2 #x3F800000 0 0 0 1) +gm-act-meta-fast-clear+)
    (gs-check "i915-hiz-sample-full" (gpumeta-on-use tbl pro 2 +gm-use-texture-sample+) +gm-act-full-resolve+)))

;; 4c. NVIDIA D3DKMT: 16-entry ZBC table hit, fill, and 17th-color overflow fallback
(multiple-value-bind (tbl pro) (gpu-meta-tracker :d3dkmt-nvidia)
  (let ((c-zbc (logior +gm-flag-compressible+ +gm-flag-sample-comp+ +gm-flag-scanout-comp+)))
    (gpumeta-register tbl 1 c-zbc)
    (let ((ok-all 1))
      (dotimes (i 16)
        (unless (= (gpumeta-on-clear tbl pro 1 (+ #x1000 i) 0 0 #x3F800000 1) +gm-act-meta-fast-clear+)
          (setq ok-all 0)))
      (gs-check "nv-zbc-16-allocs" ok-all 1))
    ;; Repeat color #5 -> ZBC hit!
    (gs-check "nv-zbc-repeat-hit" (gpumeta-on-clear tbl pro 1 #x1005 0 0 #x3F800000 1) +gm-act-meta-fast-clear+)
    (gs-check "nv-zbc-hits-count" (gmt-zbc-hits tbl) 1)
    ;; Sample ZBC directly -> zero resolve
    (gs-check "nv-zbc-sample-direct" (gpumeta-on-use tbl pro 1 +gm-use-texture-sample+) +gm-act-none+)
    ;; 17th distinct color -> ZBC table full -> fallback clear!
    (gs-check "nv-zbc-17th-fallback" (gpumeta-on-clear tbl pro 1 #x9999 0 0 #x3F800000 1) +gm-act-fallback-clear+)
    (gs-check "nv-zbc-misses-count" (gmt-zbc-misses tbl) 1)
    ;; Pitch-linear copy-src triggers decompress
    (gs-check "nv-zbc-copy-src-decomp" (gpumeta-on-use tbl pro 1 +gm-use-copy-src+) +gm-act-decompress+)))

;; 4d. Adreno UBWC/LRZ, Mali AFBC, RSX ZCULL + partial-clear transition check
(multiple-value-bind (tbl pro) (gpu-meta-tracker :adreno)
  (let ((c-ubwc (logior +gm-flag-compressible+ +gm-flag-sample-comp+ +gm-flag-scanout-comp+)))
    (gpumeta-register tbl 1 c-ubwc)
    (gs-check "adreno-ubwc-clear" (gpumeta-on-clear tbl pro 1 0 0 0 #x3F800000 1) +gm-act-meta-fast-clear+)
    (gs-check "adreno-ubwc-sample-direct" (gpumeta-on-use tbl pro 1 +gm-use-texture-sample+) +gm-act-none+)
    (gs-check "adreno-ubwc-scanout-direct" (gpumeta-on-use tbl pro 1 +gm-use-scanout+) +gm-act-none+)
    ;; Partial clear must exit fast-cleared state
    (gs-check "adreno-ubwc-partial-clear" (gpumeta-on-clear tbl pro 1 #x3F800000 0 0 #x3F800000 0) +gm-act-fallback-clear+)
    (gs-check "adreno-ubwc-after-partial" (gpumeta-state tbl 1) +gm-state-compressed+)
    (gs-check "adreno-ubwc-cpu-decomp" (gpumeta-on-use tbl pro 1 +gm-use-cpu-readback+) +gm-act-decompress+)))

(multiple-value-bind (tbl pro) (gpu-meta-tracker :mali)
  (gpumeta-register tbl 1 (logior +gm-flag-compressible+ +gm-flag-sample-comp+ +gm-flag-scanout-comp+))
  (gs-check "mali-afbc-clear" (gpumeta-on-clear tbl pro 1 0 0 0 #x3F800000 1) +gm-act-meta-fast-clear+)
  (gs-check "mali-afbc-sample-direct" (gpumeta-on-use tbl pro 1 +gm-use-texture-sample+) +gm-act-none+)
  (gs-check "mali-afbc-cpu-decomp" (gpumeta-on-use tbl pro 1 +gm-use-cpu-readback+) +gm-act-decompress+))

(multiple-value-bind (tbl pro) (gpu-meta-tracker :rsx)
  (gpumeta-register tbl 1 (logior +gm-flag-depth+ +gm-flag-compressible+ +gm-flag-sample-comp+))
  (gs-check "rsx-zcull-clear" (gpumeta-on-clear tbl pro 1 #x3F800000 0 0 0 1) +gm-act-meta-fast-clear+)
  (gs-check "rsx-zcull-rt-none" (gpumeta-on-use tbl pro 1 +gm-use-render-target+) +gm-act-none+)
  (gs-check "rsx-zcull-clear2" (gpumeta-on-clear tbl pro 1 #x3F800000 0 0 0 1) +gm-act-meta-fast-clear+)
  (gs-check "rsx-zcull-sample-resolve" (gpumeta-on-use tbl pro 1 +gm-use-texture-sample+) +gm-act-full-resolve+))

(format t "=== 5. Bounded Exhaustive Metadata Soundness Verifier ===~%")
(dolist (b '(:rdna :adreno :i915 :d3dkmt-nvidia :mali :rsx))
  (let ((v (gpumeta-verify b :depth 3)))
    (gs-check (format nil "verify-~(~A~)" b) (car v) :ok)
    (format t "verified ~(~A~): states=~D transitions=~D~%"
            b (getf (cdr v) :states-checked) (getf (cdr v) :transitions-checked))))
