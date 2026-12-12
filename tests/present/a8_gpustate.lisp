;;;; a8_gpustate.lisp - GPU-free test (present_a8_gpustate_{a610,a830}): Adreno raw 3D presenter
;;;; (a8raster.lisp) wired to core:gpustate (:adreno state-shadow, zero-context-roll 9-dword PM4
;;;; continuation draws, fast-clear gpumeta tracking + identical clear elision, and batched KGSL
;;;; IB submission), verified against the Lisp KGSL reference kernel on both A610 and A830.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :present-a8-gpustate-test
  (:use :cl :core :isa.adreno :present))

(in-package :present-a8-gpustate-test)

;; Provide a minimal valid 2-instruction ir3 fragment shader for testing a8raster.lisp GPU-free
(defparameter *test-fs-hash* #x1122334455667788)

(defun present::present-a8-fragment-hash (gfx)
  (declare (type gfx gfx) (ignorable gfx))
  *test-fs-hash*)

(defun present::present-a8-fragment-compile (gfx)
  (declare (type gfx gfx) (ignorable gfx))
  (setf (aref isel::*ad-code* 0) (ir3-encode "bary.f" :full 1 :repeat 3 :ei 1 :src1_r 1 :dst 4
                                             :src1 (ir3-encode "#mulitsrc-immed" :immed 0)
                                             :src2 (ir3-encode "#multisrc-gpr" :src 0))
        (aref isel::*ad-code* 1) (ir3-encode "end")
        isel::*ad-footprint* 2
        isel::*ad-stack* 0
        isel::*ad-full-quad* 0
        isel::*ad-cb-n* 0)
  2)

(defun present::present-a8-varying (slot)
  (declare (type u32 slot))
  (if (= slot 0) 0 255))

(defun put-test-tri (idx x0 y0 x1 y1 x2 y2)
  "populate *sw-v* and triangle IDX with a single clip-space triangle + colour varying 0"
  (let ((v0 (* idx 3)))
    (dotimes (c 3)
      (let ((vi (+ v0 c))
            (vx (case c (0 x0) (1 x1) (t x2)))
            (vy (case c (0 y0) (1 y1) (t y2))))
        (setf (present::sw-v vi 0) vx
              (present::sw-v vi 1) vy
              (present::sw-v vi 2) 0.5
              (present::sw-v vi 3) 1.0
              (present::sw-v vi 4) 1.0
              (present::sw-v vi 5) 0.5
              (present::sw-v vi 6) 0.25
              (present::sw-v vi 7) 1.0)))
    (setf (aref present::*sw-ta* idx) v0
          (aref present::*sw-tb* idx) (+ v0 1)
          (aref present::*sw-tc* idx) (+ v0 2)
          (aref present::*sw-tkind* idx) 0)))

(defun setup-test-surface (gfx w h)
  "configure a single 64x64 RGBA8 colour target + D24S8 depth buffer in swraster state"
  (setf (aref present::*sw-sf-used* 0) 1
        (aref present::*sw-sf-depth* 0) 0
        (aref present::*sw-sf-address* 0) #xC0000000
        (aref present::*sw-sf-width* 0) w
        (aref present::*sw-sf-height* 0) h
        (aref present::*sw-sf-pitch* 0) (* 4 w)
        (aref present::*sw-sf-format* 0) #x85
        (aref present::*sw-sf-base* 0) 0
        (aref present::*sw-sf-dirty* 0) 0
        (aref present::*sw-sf-used* 1) 1
        (aref present::*sw-sf-depth* 1) 1
        (aref present::*sw-sf-address* 1) #xC0010000
        (aref present::*sw-sf-width* 1) w
        (aref present::*sw-sf-height* 1) h
        (aref present::*sw-sf-pitch* 1) (* 4 w)
        (aref present::*sw-sf-base* 1) 0
        (aref present::*sw-cslot* 0) 0
        (aref present::*sw-cchan* 0) 8
        (aref present::*sw-cchan* 1) 8
        (aref present::*sw-cchan* 2) 8
        (aref present::*sw-cchan* 3) 8
        (aref present::*sw-wmask* 0) 15
        (aref present::*sw-blend-on* 0) 0
        present::*sw-ncolor* 1
        present::*sw-dslot* 1
        present::*sw-dbits* 24
        present::*sw-dfloat* 0
        present::*sw-dwidth* w
        present::*sw-vx* 0.0 present::*sw-vy* 0.0
        present::*sw-vw* (float w 1.0) present::*sw-vh* (float h 1.0)
        present::*sw-vn* 0.0 present::*sw-vf* 1.0
        present::*sw-z-neg* 0
        present::*sw-rx0* 0 present::*sw-ry0* 0
        present::*sw-rx1* w present::*sw-ry1* h
        present::*sw-depth-test* 1 present::*sw-depth-write* 1 present::*sw-depth-cmp* 1
        present::*sw-stencil-test* 0 present::*sw-alpha-test* 0 present::*sw-logic* 0)
  (dotimes (u 8) (setf (aref present::*sw-tx-on* u) 0))
  (setf (gs pass y) 0 (gs pass height) h
        (gs clear aspects) 3 (gs clear attachment) 0
        (gs clear write-mask) 15 (gs clear stencil-mask) 0
        (gs clear x) 0 (gs clear y) 0 (gs clear width) w (gs clear height) h
        (gs clear r) 0.125 (gs clear g) 0.25 (gs clear b) 0.5 (gs clear a) 1.0
        (gs clear depth) 1.0))

(defun validate-pm4-ib (map-id ndw)
  "walk every PM4 TYPE4/TYPE7 packet in MAP-ID up to NDW dwords; return (values pkts draws)"
  (let ((pos 0) (pkts 0) (draws 0) (draw-op (adreno-op "CP_DRAW_INDX_OFFSET")))
    (loop while (< pos ndw)
          do (let* ((hdr (isa.adreno::host-adreno-map-read32 map-id (* 4 pos)))
                    (typ (adreno-pkt-type hdr))
                    (cnt (if (= typ 4) (adreno-pkt4-count hdr) (adreno-pkt7-count hdr))))
               (unless (and (or (= typ 4) (= typ 7)) (adreno-pkt-valid hdr))
                 (error "present_a8_gpustate: invalid PM4 packet at dword ~D: ~8,'0X" pos hdr))
               (when (and (= typ 7) (= (adreno-pkt7-op hdr) draw-op))
                 (incf draws))
               (incf pkts)
               (incf pos (+ 1 cnt))))
    (unless (= pos ndw)
      (error "present_a8_gpustate: PM4 stream overrun pos=~D ndw=~D" pos ndw))
    (values pkts draws)))

(setq isa.adreno::*kmd-kernel* :kgsl
      isa.adreno::*kmd-trace* nil
      isa.adreno::*kmd-maps* nil
      present::*a8r-dispatch-mode* 1)

;; Register a standard A8R8G8B8 colour format (#x85) so a8r-colour-ok accepts slot 0
(unless (= (present::a8r-format-ok #x85) 1)
  (setf (symbol-function 'present::a8r-format-ok)
        (lambda (code) (if (= code #x85) 1 0))))

(let ((gfx (make-gfx))
      (last-end 0))
  (setup-test-surface gfx 64 64)
  ;; Two identical consecutive full colour+depth clears: second elided by gpumeta
  (unless (and (= (present::present-sw-gpu-clear gfx) 1)
               (= (present::present-sw-gpu-clear gfx) 1))
    (error "present_a8_gpustate: clears failed"))
  ;; Draw 1..8 with identical render state: draw 1 fuses clear + full adreno-draw; draws 2..8 hit 9-dw fast path
  (dotimes (i 8)
    (setq present::*sw-ntri* 1)
    (put-test-tri 0 (- -0.9 (* i 0.01)) -0.8 0.2 -0.8 -0.3 0.6)
    (unless (= (present::present-sw-gpu-draw gfx) 1)
      (error "present_a8_gpustate: draw ~D failed" i)))
  ;; Draw 9 toggles alpha blending (state dirty -> full adreno-draw, still in SAME IB)
  (setf (aref present::*sw-blend-on* 0) 1
        (aref present::*sw-blend* 0) 6 (aref present::*sw-blend* 1) 7 (aref present::*sw-blend* 2) 0
        (aref present::*sw-blend* 3) 6 (aref present::*sw-blend* 4) 7 (aref present::*sw-blend* 5) 0)
  (setq present::*sw-ntri* 1)
  (put-test-tri 0 -0.4 -0.4 0.5 -0.4 0.0 0.5)
  (unless (= (present::present-sw-gpu-draw gfx) 1)
    (error "present_a8_gpustate: draw 9 failed"))
  ;; Draw 10 repeats Draw 9's blended state -> 9-dw fast path again
  (setq present::*sw-ntri* 1)
  (put-test-tri 0 -0.3 -0.3 0.6 -0.3 0.1 0.6)
  (unless (= (present::present-sw-gpu-draw gfx) 1)
    (error "present_a8_gpustate: draw 10 failed"))
  ;; Capture IB dword count right before sync flushes it
  (let ((pre-flush-batches present::*a8r-gs-batches-flushed*)
        (pre-flush-pending present::*a8r-pending*)
        (ib-before-caches present::*a8r-cmd-at*)
        (sh present::*a8r-gs-sh*)
        (gm present::*a8r-gm-tbl*))
    (present::present-sw-gpu-sync)
    (setq last-end isa.adreno::*apr-at*)
    (multiple-value-bind (pkts draws)
        (validate-pm4-ib (aref (isa.adreno::kmd-map present::*a8r-k*) 0) last-end)
      (format t "model ~(~A~): draws ~D clears ~D pre_flush_batches ~D pending ~D batches_flushed ~D~%"
              (adreno-model) present::*a8r-draws* present::*a8r-clears*
              pre-flush-batches pre-flush-pending present::*a8r-gs-batches-flushed*)
      (format t "batching: draws_batched ~D fast_draws ~D pm4_dw_saved ~D ib_dw ~D (pre_cache ~D) pkts ~D cp_draws ~D~%"
              present::*a8r-gs-draws-batched* present::*a8r-gs-fast-draws*
              present::*a8r-gs-pm4-dw-saved* last-end ib-before-caches pkts draws)
      (format t "gpustate: writes_saved ~D writes_emitted ~D rolls_saved ~D rolls_emitted ~D~%"
              (gss-writes-saved sh) (gss-writes-emitted sh)
              (gss-rolls-saved sh) (gss-rolls-emitted sh))
      (format t "gpumeta: clears_elided ~D dead_clears ~D fused_clears ~D fast_clears ~D elided_resolves ~D~%"
              present::*a8r-gm-clears-elided* present::*a8r-pp-dead-clears*
              present::*a8r-pp-fused-clears* (gmt-fast-clears gm) (gmt-elided-resolves gm))
      (unless (and (= pre-flush-batches 0)
                   (= pre-flush-pending 10)
                   (= present::*a8r-gs-batches-flushed* 1)
                   (= present::*a8r-gs-draws-batched* 9)
                   (= present::*a8r-gs-fast-draws* 8)
                   (> present::*a8r-gs-pm4-dw-saved* 2000)
                   (= draws 11)
                   (> (gss-writes-saved sh) 0)
                   (> (gss-rolls-saved sh) 0)
                   (>= present::*a8r-gm-clears-elided* 2)
                   (= present::*a8r-pp-fused-clears* 1))
        (error "present_a8_gpustate: assertions failed")))))
