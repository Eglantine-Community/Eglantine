;;;; a8_gfx3d.lisp - GPU-free test (present_a8_gfx3d_{a610,a830}): verifies hardware Adreno 3D pipeline
;;;; feature parity (colour write mask, blend constants, hardware logic ops, hardware alpha test, hardware
;;;; stencil + separate 8-bit stencil buffer, lines & points, MRT 3-target), partial-state gpustate delta
;;;; PM4 emission, and 3-slot asynchronous KGSL command/vertex ring rotation on BOTH A610 and A830.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :present-a8-gfx3d-test
  (:use :cl :core :isa.adreno :present))

(in-package :present-a8-gfx3d-test)

(defparameter *test-fs-hash* #x2233445566778899)

(defun present::present-a8-fragment-hash (gfx)
  (declare (type gfx gfx) (ignorable gfx))
  *test-fs-hash*)

(defun present::present-a8-fragment-compile (gfx)
  (declare (type gfx gfx) (ignorable gfx))
  (setf (aref isel::*ad-code* 0) (ir3-encode "bary.f" :full 1 :repeat 3 :ei 1 :src1_r 1 :dst 4
                                             :src1 (ir3-encode "#mulitsrc-immed" :immed 0)
                                             :src2 (ir3-encode "#multisrc-gpr" :src 0))
        (aref isel::*ad-code* 1) (ir3-encode "end")
        isel::*ad-footprint* 4
        isel::*ad-stack* 0
        isel::*ad-full-quad* 0
        isel::*ad-cb-n* 0)
  2)

(defun present::present-a8-varying (slot)
  (declare (type u32 slot))
  (if (= slot 0) 0 255))

(defun reg-offset (name)
  (let ((lb (position #\[ name)))
    (if lb
        (let* ((rb (position #\] name)) (a (adreno-array-spec (subseq name 0 lb)))
               (idx (parse-integer (subseq name (1+ lb) rb)))
               (mem (adreno-member-spec (subseq name 0 lb) (subseq name (+ rb 2)))))
          (+ (third a) (* idx (fourth a)) (third mem)))
        (third (adreno-reg-spec name)))))

(defun walk-pm4-range (map-id start-dw end-dw)
  "validate PM4 packets in [START-DW, END-DW); return (values last-regs draw-prims draw-verts)"
  (let ((pos start-dw) (regs (make-hash-table)) (prims nil) (verts nil)
        (draw-op (adreno-op "CP_DRAW_INDX_OFFSET")))
    (loop while (< pos end-dw)
          do (let* ((hdr (isa.adreno::host-adreno-map-read32 map-id (* 4 pos)))
                    (typ (adreno-pkt-type hdr))
                    (cnt (if (= typ 4) (adreno-pkt4-count hdr) (adreno-pkt7-count hdr))))
               (unless (and (or (= typ 4) (= typ 7)) (adreno-pkt-valid hdr))
                 (error "a8_gfx3d: invalid PM4 packet at dword ~D: ~8,'0X" pos hdr))
               (cond
                 ((= typ 4)
                  (let ((base (ldb (byte 19 8) hdr)))
                    (dotimes (j cnt)
                      (setf (gethash (+ base j) regs)
                            (isa.adreno::host-adreno-map-read32 map-id (* 4 (+ pos 1 j)))))))
                 ((and (= typ 7) (= (adreno-pkt7-op hdr) draw-op))
                  (push (ldb (byte 5 0) (isa.adreno::host-adreno-map-read32 map-id (* 4 (+ pos 1)))) prims)
                  (push (isa.adreno::host-adreno-map-read32 map-id (* 4 (+ pos 3))) verts)))
               (incf pos (+ 1 cnt))))
    (unless (= pos end-dw)
      (error "a8_gfx3d: PM4 overrun pos=~D end=~D" pos end-dw))
    (values regs (nreverse prims) (nreverse verts))))

(defun put-prim (idx kind)
  (let ((v0 (* idx 3)))
    (dotimes (c 3)
      (let ((vi (+ v0 c)))
        (setf (present::sw-v vi 0) (* 0.25 (float (- c 1) 1.0))
              (present::sw-v vi 1) (* 0.25 (float c 1.0))
              (present::sw-v vi 2) 0.5
              (present::sw-v vi 3) 1.0
              (present::sw-v vi 4) 1.0 (present::sw-v vi 5) 0.5
              (present::sw-v vi 6) 0.25 (present::sw-v vi 7) 1.0)))
    (setf (aref present::*sw-ta* idx) v0
          (aref present::*sw-tb* idx) (+ v0 1)
          (aref present::*sw-tc* idx) (+ v0 2)
          (aref present::*sw-tkind* idx) kind)))

(defun setup-surfaces (w h)
  ;; 3 colour targets (slots 0, 1, 2) + 1 depth/stencil target (slot 3)
  (dotimes (s 3)
    (setf (aref present::*sw-sf-used* s) 1
          (aref present::*sw-sf-depth* s) 0
          (aref present::*sw-sf-address* s) (+ #xC0000000 (* s #x20000))
          (aref present::*sw-sf-width* s) w
          (aref present::*sw-sf-height* s) h
          (aref present::*sw-sf-pitch* s) (* 4 w)
          (aref present::*sw-sf-format* s) #x85
          (aref present::*sw-sf-base* s) (* s (* w h 4))
          (aref present::*sw-sf-dirty* s) 0
          (aref present::*sw-cslot* s) s
          (aref present::*sw-wmask* s) 15
          (aref present::*sw-blend-on* s) 0))
  (setf (aref present::*sw-sf-used* 3) 1
        (aref present::*sw-sf-depth* 3) 1
        (aref present::*sw-sf-address* 3) #xC0100000
        (aref present::*sw-sf-width* 3) w
        (aref present::*sw-sf-height* 3) h
        (aref present::*sw-sf-pitch* 3) (* 4 w)
        (aref present::*sw-sf-base* 3) 0
        present::*sw-ncolor* 1
        present::*sw-dslot* 3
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
        present::*sw-stencil-test* 0 present::*sw-alpha-test* 0 present::*sw-logic* 0
        present::*sw-point-size* 4.0)
  (dotimes (u 8) (setf (aref present::*sw-tx-on* u) 0)))

(defun check-reg (regs name want)
  (let ((got (gethash (reg-offset name) regs)))
    (unless (eql got want)
      (error "a8_gfx3d (~(~A~)): ~A got ~:[unwritten~;~:*~8,'0X~], want ~8,'0X"
             (adreno-model) name got want))))

(setq isa.adreno::*kmd-kernel* :kgsl
      isa.adreno::*kmd-trace* nil
      isa.adreno::*kmd-maps* nil
      isa.adreno::*kmd-ref-ts* 5
      isa.adreno::*kmd-ref-submits* 0
      isa.adreno::*kmd-ref-waits* 0
      present::*a8r-dispatch-mode* 1)

(unless (= (present::a8r-format-ok #x85) 1)
  (setf (symbol-function 'present::a8r-format-ok)
        (lambda (code) (if (= code #x85) 1 0))))

(let ((gfx (make-gfx)))
  (setup-surfaces 64 64)

  ;; Batch 0 (ring slot 0): write mask (#x5) + blend constants + alpha test + hardware stencil
  (setf (aref present::*sw-wmask* 0) #x5
        (aref present::*sw-blend-on* 0) 1
        (aref present::*sw-blend* 0) 10 ; CONSTANT_COLOR -> 12
        (aref present::*sw-blend* 1) 13 ; ONE_MINUS_CONSTANT_ALPHA -> 15
        (aref present::*sw-blend* 2) 0
        (aref present::*sw-blend* 3) 12 ; CONSTANT_ALPHA -> 14
        (aref present::*sw-blend* 4) 11 ; ONE_MINUS_CONSTANT_COLOR -> 13
        (aref present::*sw-blend* 5) 0
        (aref present::*sw-bconst* 0) 0.25
        (aref present::*sw-bconst* 1) 0.5
        (aref present::*sw-bconst* 2) 0.75
        (aref present::*sw-bconst* 3) 1.0
        present::*sw-alpha-test* 1 present::*sw-alpha-cmp* 4 present::*sw-alpha-ref* 0.5
        present::*sw-stencil-test* 1
        (aref present::*sw-scmp* 0) 2 (aref present::*sw-sfail* 0) 0
        (aref present::*sw-spass* 0) 2 (aref present::*sw-szfail* 0) 1
        (aref present::*sw-scmp* 1) 7 (aref present::*sw-sfail* 1) 0
        (aref present::*sw-spass* 1) 6 (aref present::*sw-szfail* 1) 0
        (aref present::*sw-sface* 0) #xAA (aref present::*sw-sface* 1) #x55 (aref present::*sw-sface* 2) #x12
        (aref present::*sw-sface* 3) #xFF (aref present::*sw-sface* 4) #x33 (aref present::*sw-sface* 5) #x34
        present::*sw-ntri* 1)
  (put-prim 0 0)
  (unless (= (present::present-sw-gpu-draw gfx) 1) (error "a8_gfx3d: draw 0 failed"))
  ;; Delta draw in SAME batch toggling only logic-op XOR (ROP_XOR = 6)
  (setf present::*sw-logic* 1 present::*sw-logic-op* 6
        (aref present::*sw-blend-on* 0) 0
        present::*sw-ntri* 1)
  (put-prim 0 0)
  (unless (= (present::present-sw-gpu-draw gfx) 1) (error "a8_gfx3d: draw 1 failed"))
  (let* ((s0-start present::*a8r-cmd-base*)
         (s0-end present::*a8r-cmd-at*)
         (map0 (aref (isa.adreno::kmd-map present::*a8r-k*) 0)))
    (unless (= (present::a8r-flush-batch) 1) (error "a8_gfx3d: flush 0 failed"))
    (multiple-value-bind (regs prims verts) (walk-pm4-range map0 s0-start s0-end)
      (check-reg regs "RB_PS_OUTPUT_MASK" #x5)
      (check-reg regs "SP_PS_OUTPUT_MASK" #x5)
      (check-reg regs "RB_BLEND_CONSTANT_RED_FP32" (f32-bits 0.25))
      (check-reg regs "RB_BLEND_CONSTANT_GREEN_FP32" (f32-bits 0.5))
      (check-reg regs "RB_BLEND_CONSTANT_BLUE_FP32" (f32-bits 0.75))
      (check-reg regs "RB_BLEND_CONSTANT_ALPHA_FP32" (f32-bits 1.0))
      (check-reg regs "RB_ALPHA_TEST_CNTL"
                 (adreno-reg-value "RB_ALPHA_TEST_CNTL" :alpha_test 1 :alpha_test_func 4 :alpha_ref 128))
      (when (= (adreno-chip) 8)
        (check-reg regs "SP_ALPHA_TEST_CNTL" (adreno-reg-value "SP_ALPHA_TEST_CNTL" :alpha_test 1)))
      (check-reg regs "GRAS_SU_STENCIL_CNTL" (adreno-reg-value "GRAS_SU_STENCIL_CNTL" :stencil_enable 1))
      (check-reg regs "RB_STENCIL_REF_CNTL" #x3412)
      (check-reg regs "RB_STENCIL_MASK" #xFFAA)
      (check-reg regs "RB_STENCIL_WRITE_MASK" #x3355)
      (check-reg regs "RB_MRT[0].CONTROL"
                 (adreno-reg-value ("RB_MRT" "CONTROL") :rop_enable 1 :rop_code 6 :component_enable #x5))
      ;; Deferred depth-clear quad (6 verts) + Draw 0 (3 verts) + Delta Draw 1 (3 verts)
      (unless (and (equal prims '(4 4 4)) (equal verts '(6 3 3)))
        (error "a8_gfx3d: batch 0 prims=~S verts=~S" prims verts))))

  ;; Batch 1 (ring slot 1, 0 waits so far!): MRT 3 targets + lines & points!
  (unless (and (= present::*a8r-ring-cur* 1) (= present::*a8r-ring-waits* 0))
    (error "a8_gfx3d: expected async slot 1 with 0 waits, got slot=~D waits=~D"
           present::*a8r-ring-cur* present::*a8r-ring-waits*))
  (setf present::*sw-ncolor* 3
        (aref present::*sw-wmask* 0) #xf
        (aref present::*sw-wmask* 1) #x7
        (aref present::*sw-wmask* 2) #x3
        present::*sw-logic* 0 present::*sw-alpha-test* 0 present::*sw-stencil-test* 0
        present::*sw-ntri* 2)
  ;; 2 lines (DI_PT_LINELIST = 2, 4 vertices)
  (put-prim 0 1) (put-prim 1 1)
  (unless (= (present::present-sw-gpu-draw gfx) 1) (error "a8_gfx3d: MRT line draw failed"))
  ;; 3 points (DI_PT_POINTLIST = 9, 3 vertices, point-size 4.0 -> #x40)
  (setq present::*sw-ntri* 3)
  (put-prim 0 2) (put-prim 1 2) (put-prim 2 2)
  (unless (= (present::present-sw-gpu-draw gfx) 1) (error "a8_gfx3d: MRT point draw failed"))
  (let* ((s1-start present::*a8r-cmd-base*)
         (s1-end present::*a8r-cmd-at*)
         (map0 (aref (isa.adreno::kmd-map present::*a8r-k*) 0)))
    (unless (= (present::a8r-flush-batch) 1) (error "a8_gfx3d: flush 1 failed"))
    (multiple-value-bind (regs prims verts) (walk-pm4-range map0 s1-start s1-end)
      (check-reg regs "RB_PS_MRT_CNTL" 3)
      (check-reg regs "SP_PS_MRT_CNTL" 3)
      (check-reg regs "RB_PS_OUTPUT_MASK" #x37F)
      (check-reg regs "SP_PS_OUTPUT_MASK" #x37F)
      (check-reg regs "SP_PS_OUTPUT[0].REG" 4)
      (check-reg regs "SP_PS_OUTPUT[1].REG" 8)
      (check-reg regs "SP_PS_OUTPUT[2].REG" 12)
      (check-reg regs "GRAS_SU_POINT_SIZE" #x40)
      (unless (and (equal prims '(2 9)) (equal verts '(4 3)))
        (error "a8_gfx3d: batch 1 prims=~S verts=~S" prims verts))))

  ;; Async ring wrap test: flush 3 more batches (slots 2 -> 0 -> 1), verify wrap wait triggers ONLY on 3rd submit!
  (let ((w-before-wrap present::*a8r-ring-waits*))
    (dotimes (b 3)
      (setq present::*sw-ntri* 1)
      (put-prim 0 0)
      (unless (= (present::present-sw-gpu-draw gfx) 1) (error "a8_gfx3d: ring draw ~D failed" b))
      (unless (= (present::a8r-flush-batch) 1) (error "a8_gfx3d: ring flush ~D failed" b)))
    (let ((w-after-5-submits present::*a8r-ring-waits*))
      ;; Submits 1 & 2: 0 waits; Submit 3 wraps to slot 0 (1 wait); Submit 4 wraps to slot 1 (2 waits); Submit 5 wraps to slot 2 (3 waits)
      (unless (and (= w-before-wrap 0) (= w-after-5-submits 3) (= present::*a8r-ring-submits* 5))
        (error "a8_gfx3d: async ring mismatch before=~D after=~D submits=~D"
               w-before-wrap w-after-5-submits present::*a8r-ring-submits*))
      ;; Sync drains remaining 2 in-flight slots (total waits = 5)
      (present::present-sw-gpu-sync)
      (unless (= present::*a8r-ring-waits* 5)
        (error "a8_gfx3d: sync drain waits=~D want 5" present::*a8r-ring-waits*))
      (format t "a8_gfx3d (~(~A~)): draws ~D delta_draws ~D ring_submits ~D ring_waits ~D (async_overlap ~D) PASS~%"
              (adreno-model) present::*a8r-draws* present::*a8r-gs-delta-draws*
              present::*a8r-ring-submits* present::*a8r-ring-waits* (- present::*a8r-ring-submits* w-after-5-submits)))))
