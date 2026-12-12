;;;; bidir.lisp - bidirectional RSX guest/host ISA groundwork tests (rsx_bidir).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Verifies RSX acting cleanly in both guest and host directions:
;;;;   1. Bidirectional enumerant round-trip (RSX->GFX <-> GFX->RSX) across all 10 enums;
;;;;   2. Explicit memory spaces (:gddr3 256 MiB local VRAM vs :xdr IO-mapped main RAM vs :label/:report)
;;;;      and reverse EA -> IO translation;
;;;;   3. Bidirectional FIFO command buffer assemble -> disassemble -> assemble word-exact round-trip;
;;;;   4. Runtime host pushbuffer emission (RSX-EMIT-*) executed by the guest FIFO (RSX-RUN);
;;;;   5. Bidirectional VP & FP 128-bit <-> 4x32-bit shader word encode/decode & interpreter round-trip;
;;;;   6. Bidirectional RSX state-change & op planning (RSX-STATE-CHANGE-PLAN, RSX-OP-PLAN) and
;;;;      core PASSPLAN over the declarative :rsx IMR pass-host.

(in-package :isa.rsx)

(defun check (what ok)
  (unless ok (error "FAILED: ~A" what)))

;; 1. Bidirectional enumerant round-trip for every RSX enumeration
(let ((total 0))
  (dolist (entry *rsx-enum-maps*)
    (let ((kind (car entry))
          (pairs (cdr entry)))
      (dolist (p pairs)
        (let* ((rsx-v (car p))
               (gfx-c (cdr p))
               (to-g (rsx-enum-to-gfx kind rsx-v))
               (back (rsx-enum-from-gfx kind to-g)))
          (check (format nil "~A #x~X -> gfx" kind rsx-v) (= to-g gfx-c))
          (check (format nil "~A gfx ~D -> rsx" kind gfx-c) (= back rsx-v))
          (incf total)))))
  ;; Macro-level GFX->RSX / RSX->GFX spot checks
  (check "macro compare-op less" (= (gfx->rsx compare-op (rsx->gfx compare-op #x201)) #x201))
  (check "macro cull-mode back" (= (gfx->rsx cull-mode (rsx->gfx cull-mode #x405)) #x405))
  (check "macro topology tri-strip" (= (gfx->rsx topology (rsx->gfx topology 6)) 6))
  (check "macro blend-op add" (= (gfx->rsx blend-op (rsx->gfx blend-op #x8006)) #x8006))
  (format t "enums: ~D bidirectional mappings verified across ~D kinds~%" total (length *rsx-enum-maps*)))

;; 2. Explicit memory spaces (:gddr3 vs :xdr via IO map vs :label vs :report)
(let ((r (new-rsx)))
  (check "gddr3 location 0" (= (rsx-location-for-space :gddr3) 0))
  (check "xdr location 1" (= (rsx-location-for-space :xdr) 1))
  (check "gddr3 dma" (= (rsx-dma-for-space :gddr3) #xFEED0000))
  (check "xdr dma" (= (rsx-dma-for-space :xdr) #xFEED0001))
  (check "space of #xFEED0000" (eq (rsx-space-of-location #xFEED0000) :gddr3))
  (check "space of #xFEED0001" (eq (rsx-space-of-location #xFEED0001) :xdr))
  (check "space of #x66606660" (eq (rsx-space-of-location #x66606660) :label))
  (check "space of #x66626660" (eq (rsx-space-of-location #x66626660) :report))
  ;; Linear IO mode before mapping
  (check "local addr -> :gddr3" (eq (rsx-address-space r #xC0123400) :gddr3))
  (check "label addr -> :label" (eq (rsx-address-space r (+ +labels+ #x40)) :label))
  (check "report addr -> :report" (eq (rsx-address-space r (+ +labels+ #x1440)) :report))
  (check "linear IO -> :xdr" (eq (rsx-address-space r (+ +io-base+ #x2000)) :xdr))
  (check "linear ea->io" (= (rsx-ea-to-io r (+ +io-base+ #x2000)) #x2000))
  ;; Explicit 1 MiB page-mapped IO table
  (rsx-map-io r #x30000000 #x00200000 #x00200000)
  (check "mapped io->ea" (= (rsx-io r #x00245678) #x30045678))
  (check "mapped ea->io round-trip" (= (rsx-ea-to-io r #x30045678) #x00245678))
  (check "mapped addr -> :xdr" (eq (rsx-address-space r #x30045678) :xdr))
  (check "unmapped addr -> nil" (null (rsx-address-space r #x40000000)))
  (format t "memory spaces: :gddr3 #xC0123400, :xdr mapped #x30045678 <-> IO #x~X, :label, :report ok~%"
          (rsx-ea-to-io r #x30045678)))

;; 3. Bidirectional FIFO command buffer assemble -> disassemble -> re-assemble round-trip
(let* ((origin #x1000)
       (program `((NV4097_SET_CONTEXT_DMA_COLOR_A #xFEED0000 #xFEED0000)
                  (NV4097_SET_SURFACE_CLIP_HORIZONTAL ,(ash 1280 16) ,(ash 720 16) #x148 5120 0 #x00400000)
                  (NV4097_SET_DEPTH_FUNC #x201 1 1)
                  ((NV4097_SET_VERTEX_DATA_ARRAY_FORMAT 2) #x1832)
                  (NV4097_SET_BEGIN_END 5)
                  (:ni NV4097_DRAW_ARRAYS ,(ash 3 24) ,(logior 4 (ash 5 24)))
                  (NV4097_SET_BEGIN_END 0)
                  (:call sub)
                  (:nop)
                  (:jump done)
                  sub
                  (NV4097_SET_CULL_FACE_ENABLE 1)
                  (:return)
                  done
                  (:jump done)))
       (words1 (rsx-assemble origin program))
       (disasm (rsx-disassemble-fifo origin words1))
       (words2 (rsx-assemble origin disasm)))
  (check "FIFO round-trip identical words" (equal words1 words2))
  (format t "fifo round-trip: ~D words -> ~D decoded items -> ~D words (exact match)~%"
          (length words1) (length disasm) (length words2)))

;; 4. Runtime host pushbuffer emitter (RSX-EMIT-*) -> guest FIFO execution (RSX-RUN)
(let* ((r (new-rsx))
       (io #x1000))
  ;; Seed 8 bytes in XDR source buffer for NV0039 copy test
  (mem-write 32 (+ +io-base+ #x8000) #xDEADBEEF)
  (mem-write 32 (+ +io-base+ #x8004) #xCAFEBABE)
  ;; Emit commands using static-subset runtime emitters
  (setq io (rsx-emit-method1 r io (rmi-base (rsx-find-method 'NV4097_SET_DEPTH_FUNC)) #x203))
  (setq io (rsx-emit-method1 r io (rmi-base (rsx-find-method 'NV4097_SET_DEPTH_TEST_ENABLE)) 1))
  (setq io (rsx-emit-method1 r io (rmi-base (rsx-find-method 'NV4097_SET_CULL_FACE)) #x405))
  (setq io (rsx-emit-method1 r io (rmi-base (rsx-find-method 'NV4097_SET_CULL_FACE_ENABLE)) 1))
  (setq io (rsx-emit-method1 r io (rmi-base (rsx-find-method 'NV4097_SET_BEGIN_END)) 5))
  (setq io (rsx-emit-ni-header r io (rmi-base (rsx-find-method 'NV4097_DRAW_ARRAYS)) 2))
  (setq io (rsx-emit-word r io (ash 2 24)))
  (setq io (rsx-emit-word r io (logior 3 (ash 2 24))))
  (setq io (rsx-emit-method1 r io (rmi-base (rsx-find-method 'NV4097_SET_BEGIN_END)) 0))
  ;; NV0039 DMA copy 8 bytes within XDR
  (setq io (rsx-emit-header r io (rmi-base (rsx-find-method 'NV0039_SET_CONTEXT_DMA_BUFFER_IN)) 2))
  (setq io (rsx-emit-word r io #xFEED0001))
  (setq io (rsx-emit-word r io #xFEED0001))
  (setq io (rsx-emit-header r io (rmi-base (rsx-find-method 'NV0039_OFFSET_IN)) 8))
  (setq io (rsx-emit-word r io #x8000))
  (setq io (rsx-emit-word r io #x9000))
  (setq io (rsx-emit-word r io 8))
  (setq io (rsx-emit-word r io 8))
  (setq io (rsx-emit-word r io 8))
  (setq io (rsx-emit-word r io 1))
  (setq io (rsx-emit-word r io #x101))
  (setq io (rsx-emit-word r io 0))
  (setq io (rsx-emit-nop r io))
  ;; Execute emitted pushbuffer through the guest command processor
  (mem-write 32 (+ +control+ 4) #x1000)
  (set-put io)
  (rsx-run r 100)
  (let ((g (rsx-gfx r)))
    (check "emitted FIFO reached idle" (= (rsx-status r) +rsx-idle+))
    (check "depth compare LEQUAL" (= (gfx-depth-compare g) (gfx-enum-code 'compare-op 'less-or-equal)))
    (check "depth test on" (= (gfx-depth-test g) 1))
    (check "cull mode back" (= (gfx-raster-cull-mode g) (gfx-enum-code 'cull-mode 'back)))
    (check "merged draw count 6" (and (= (rsx-draws r) 1) (= (gfx-draw-count g) 6)))
    (check "NV0039 copied 8 bytes"
           (and (= (rsx-transfers r) 1)
                (= (mem-read 32 (+ +io-base+ #x9000)) #xDEADBEEF)
                (= (mem-read 32 (+ +io-base+ #x9004)) #xCAFEBABE)))
    (format t "runtime emit -> guest run: ~D cmds, draws ~D (count ~D), transfers ~D, dst #x~8,'0X~%"
            (rsx-commands r) (rsx-draws r) (gfx-draw-count g) (rsx-transfers r)
            (mem-read 32 (+ +io-base+ #x9000)))))

;; 5. Bidirectional VP & FP 128-bit <-> 4x32-bit shader word encode/decode & execute round-trip
(let* ((vp0 (vp-assemble :vec 'vmad :vres t :dst 0
                         :src0 (vp-src-bits :input 0) :isrc 0
                         :src1 (vp-src-bits :const 0) :csrc 0
                         :src2 (vp-src-bits :const 0) :csrc 0 :end t))
       (vwords (vp-encode-words vp0))
       (vp1 (apply #'vp-decode-words vwords))
       (fp0 (fp-assemble 'mad :dst 0 :mask "xyzw"
                         :src0 (fp-src-bits :input 0) :attr 1
                         :src1 (fp-src-bits :const 0)
                         :src2 (fp-src-bits :input 0) :end t))
       (fwords (fp-encode-words fp0))
       (fp1 (apply #'fp-decode-words fwords)))
  (check "VP 128-bit <-> 4x32-bit exact round-trip" (= vp0 vp1))
  (check "VP decodes to vmad" (= (vp-decode-vec vp1) (insn-index (find-insn 'rsx-vpv 'vmad))))
  (check "FP 128-bit <-> 4x32-bit halfword-swapped round-trip" (= fp0 fp1))
  (check "FP decodes to mad" (= (fp-decode fp1) (insn-index (find-insn 'rsx-fp 'mad))))
  ;; Run decoded VP on shading machine: o[0] = v[0]*c[0] + c[0] = (2,3,4,1)*(3,2,1,1) + (3,2,1,1) = (9,8,5,2)
  (let ((sh (make-shade))
        (prog (make-array 2176 :element-type '(unsigned-byte 32) :initial-element 0)))
    (loop for w in vwords for k from 0 do (setf (aref prog k) w))
    (shade-reset sh)
    (shade-set-in sh 0 (vec4 2.0 3.0 4.0 1.0))
    (shade-set-const sh 0 (vec4 3.0 2.0 1.0 1.0))
    (vp-run sh prog 0 16)
    (check "VP executed o[0].x == 9.0" (= (vec4-float (shade-out sh 0) 0) 9.0))
    (format t "shader round-trip: VP=~A -> o[0].x=~,1F; FP=~A~%"
            (vp-disassemble vp1) (vec4-float (shade-out sh 0) 0) (fp-disassemble fp1))))

;; 6. Bidirectional RSX state-change planner, op planner, and core PASSPLAN on :rsx pass-host
(let* ((sc (rsx-state-change-plan '((depth compare) (raster cull-mode) (blend enable))))
       (op-clr (rsx-op-plan 'clear))
       (ops (list (gfx->pass-op :clear :targets '(100) :depth 101 :label :clr)
                  (gfx->pass-op :draw :targets '(100) :depth 101 :vertex-buffers '(200) :label :geom)
                  (gfx->pass-op :draw :targets '(102) :textures '(100) :vertex-buffers '(201) :label :post)
                  (gfx->pass-op :copy :src '(102) :dst '(300) :label :readback)
                  (gfx->pass-op :flip :src '(102) :label :present)))
       (plan (passplan-solve :rsx ops))
       (ver (passplan-verify ops plan :host :rsx)))
  (check "state-change plan finds 3 RSX methods" (= (length (getf sc :methods)) 3))
  (check "state-change has no unmapped fields" (null (getf sc :unmapped)))
  (check "op-plan clear -> NV4097_CLEAR_SURFACE" (eq (getf op-clr :method) 'NV4097_CLEAR_SURFACE))
  (check "passplan :rsx verifies cleanly" (eq (car ver) :ok))
  (check "passplan uses surgical barriers (not full wait-for-idle)"
         (not (some (lambda (s) (member :rsx-wait-for-idle (getf s :barriers-before)))
                    (getf plan :steps))))
  (format t "rsx host planning: state-plan ~S (cost ~D), clear->~A, passplan steps=~D engines=~S verified=~S~%"
          (getf sc :methods) (getf sc :cost) (getf op-clr :method)
          (length (getf plan :steps))
          (mapcar (lambda (s) (getf s :engine)) (getf plan :steps))
          (car ver)))

(format t "rsx_bidir: ok~%")
