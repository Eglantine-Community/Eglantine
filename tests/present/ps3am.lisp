;;;; ps3am.lisp - GPU-free test (present_ps3am): PS3 RSX 3D draws on XSPE_GPU=amdgpu
;;;; (presentsw.lisp + rsxgrv.lisp + presentam.lisp + grvrdna.lisp + am3d.lisp), executing every
;;;; submitted PM4 compute IB on rdnaexec.lisp with strict binding/VA checks, then re-running the
;;;; exact same RSX command buffer on the CPU software rasterizer and verifying 0 pixels apart across
;;;; clears, smooth/depth-intersecting triangles, perspective W, depth-off with bound depth buffer,
;;;; additive & alpha blending, scissor clipping, flat shading, and 2D nearest & bilinear texturing.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :present-ps3am-test
  (:use :cl :core :isa.rsx :isa.rdna :present))

(in-package :present-ps3am-test)

(defconstant +w+ 32)
(defconstant +h+ 24)
(defconstant +io+ #x10000000)
(defconstant +control+ #x0FFFF000)
(defconstant +labels+ #x0FF00000)

(defparameter *ib-runs* 0)
(defparameter *ib-dispatches* 0)
(defparameter *sim-vram* nil)

(defun sim-vram-buf (handle va sz)
  (let* ((key (cons handle va))
         (e (assoc key *sim-vram* :test #'equal)))
    (if e
        (cdr e)
        (let ((a (make-array (ash sz -2) :element-type 'u32 :initial-element 0)))
          (push (cons key a) *sim-vram*)
          a))))

(defun copy-bo-to-rdna (map-id handle base-va nbytes)
  (let ((n (ash nbytes -2)))
    (if (= map-id 0)
        (let ((v (sim-vram-buf handle base-va nbytes)))
          (dotimes (i n)
            (rdna-exec-mem-write32 (+ base-va (* i 4)) (aref v i))))
        (dotimes (i n)
          (rdna-exec-mem-write32 (+ base-va (* i 4)) (host-amdgpu-map-read32 map-id (* i 4)))))))

(defun copy-rdna-to-bo (map-id handle base-va nbytes)
  (let ((n (ash nbytes -2)))
    (if (= map-id 0)
        (let ((v (sim-vram-buf handle base-va nbytes)))
          (dotimes (i n)
            (setf (aref v i) (rdna-exec-mem-read32 (+ base-va (* i 4))))))
        (dotimes (i n)
          (host-amdgpu-map-write32 map-id (* i 4) (rdna-exec-mem-read32 (+ base-va (* i 4))))))))

(defun copy-map-to-rdna (map-id base-va byte-off nbytes)
  (let ((n (ash nbytes -2)))
    (dotimes (i n)
      (rdna-exec-mem-write32 (+ base-va byte-off (* i 4))
                             (host-amdgpu-map-read32 map-id (+ byte-off (* i 4)))))))

(defun copy-rdna-to-map (map-id base-va byte-off nbytes)
  (let ((n (ash nbytes -2)))
    (dotimes (i n)
      (host-amdgpu-map-write32 map-id (+ byte-off (* i 4))
                               (rdna-exec-mem-read32 (+ base-va byte-off (* i 4)))))))

(defun present::am3d-on-submit (ib-dwords)
  "validate bindings/bounds and execute every PKT3_DISPATCH_DIRECT in the 3D PM4 IB on rdnaexec.lisp"
  (declare (type u32 ib-dwords))
  (let* ((g present::*am*)
         (ib-m (aref (amdgpu-bo-map g) present::*am3d-bo-ib*))
         (sh-m (aref (amdgpu-bo-map g) present::*am3d-bo-sh*))
         (sh-base (aref (amdgpu-bo-va g) present::*am3d-bo-sh*))
         (ka-m (aref (amdgpu-bo-map g) present::*am3d-bo-ka*))
         (ka-va (aref (amdgpu-bo-va g) present::*am3d-bo-ka*))
         (ka-sz (aref (amdgpu-bo-bytes g) present::*am3d-bo-ka*))
         (up-m (aref (amdgpu-bo-map g) present::*am3d-bo-up*))
         (up-va (aref (amdgpu-bo-va g) present::*am3d-bo-up*))
         (up-sz (aref (amdgpu-bo-bytes g) present::*am3d-bo-up*))
         (c-m (aref (amdgpu-bo-map g) present::*am3d-bo-color*))
         (c-h (aref (amdgpu-bo-handle g) present::*am3d-bo-color*))
         (c-va (aref (amdgpu-bo-va g) present::*am3d-bo-color*))
         (c-sz (aref (amdgpu-bo-bytes g) present::*am3d-bo-color*))
         (z-m (aref (amdgpu-bo-map g) present::*am3d-bo-depth*))
         (z-h (aref (amdgpu-bo-handle g) present::*am3d-bo-depth*))
         (z-va (aref (amdgpu-bo-va g) present::*am3d-bo-depth*))
         (z-sz (aref (amdgpu-bo-bytes g) present::*am3d-bo-depth*))
         (t-m (aref (amdgpu-bo-map g) present::*am3d-bo-tex*))
         (t-va (aref (amdgpu-bo-va g) present::*am3d-bo-tex*))
         (t-sz (aref (amdgpu-bo-bytes g) present::*am3d-bo-tex*))
         (rb-m (aref (amdgpu-bo-map g) present::*am3d-bo-rb*))
         (rb-va (aref (amdgpu-bo-va g) present::*am3d-bo-rb*))
         (rb-sz (aref (amdgpu-bo-bytes g) present::*am3d-bo-rb*))
         (pgm-lo 0) (pgm-hi 0) (local-x 32) (ka-lo 0) (ka-hi 0) (pos 0))
    (rdna-exec-reset-mem)
    (rdna-exec-map-va c-va c-sz)
    (rdna-exec-map-va z-va z-sz)
    (rdna-exec-map-va ka-va ka-sz)
    (rdna-exec-map-va up-va up-sz)
    (rdna-exec-map-va t-va t-sz)
    (rdna-exec-map-va rb-va rb-sz)
    (copy-bo-to-rdna c-m c-h c-va c-sz)
    (copy-bo-to-rdna z-m z-h z-va z-sz)
    (copy-map-to-rdna ka-m ka-va 0 ka-sz)
    (copy-map-to-rdna up-m up-va 0 up-sz)
    (copy-map-to-rdna t-m t-va 0 t-sz)
    (copy-map-to-rdna rb-m rb-va 0 rb-sz)
    (incf *ib-runs*)
    (loop while (< pos ib-dwords)
          do (let ((hdr (host-amdgpu-map-read32 ib-m (* pos 4))))
               (if (= hdr #xFFFF1000)
                   (incf pos)
                   (let ((op (ldb (byte 8 8) hdr))
                         (cnt (+ 1 (ldb (byte 14 16) hdr))))
                     (cond
                       ((= op #x76) ; PKT3_SET_SH_REG
                        (let ((reg (host-amdgpu-map-read32 ib-m (* (+ pos 1) 4))))
                          (dotimes (k (- cnt 1))
                            (let ((r (+ reg k))
                                  (v (host-amdgpu-map-read32 ib-m (* (+ pos 2 k) 4))))
                              (case r
                                (#x20C (setq pgm-lo v))
                                (#x20D (setq pgm-hi v))
                                (#x207 (setq local-x v))
                                (#x240 (setq ka-lo v))
                                (#x241 (setq ka-hi v)))))))
                       ((= op #x15) ; PKT3_DISPATCH_DIRECT
                        (let* ((gx (host-amdgpu-map-read32 ib-m (* (+ pos 1) 4)))
                               (gy (host-amdgpu-map-read32 ib-m (* (+ pos 2) 4)))
                               (sh-va (logior (ash pgm-lo 8) (ash pgm-hi 40)))
                               (sh-off (- sh-va sh-base))
                               (d-ka-va (logior ka-lo (ash ka-hi 32)))
                               (b0 (logior (rdna-exec-mem-read32 d-ka-va) (ash (rdna-exec-mem-read32 (+ d-ka-va 4)) 32)))
                               (b1 (logior (rdna-exec-mem-read32 (+ d-ka-va 8)) (ash (rdna-exec-mem-read32 (+ d-ka-va 12)) 32)))
                               (b2 (logior (rdna-exec-mem-read32 (+ d-ka-va 16)) (ash (rdna-exec-mem-read32 (+ d-ka-va 20)) 32)))
                               (p0 (rdna-exec-mem-read32 (+ d-ka-va 64)))
                               (wave (make-rdna)))
                          ;; Strict hardware VM-fault guard: never dispatch draw with active colour/depth and NULL VA
                          (when (and (/= sh-va present::*am3d-clear-va*) (/= sh-va present::*am3d-copy-va*))
                            (let ((st-bits (rdna-exec-mem-read32 (+ b2 p0 28))))
                              (when (and (= (ldb (byte 1 14) st-bits) 1) (= b0 0))
                                (error "present_ps3am: has-color=1 with NULL b0 VA"))
                              (when (and (= (ldb (byte 1 15) st-bits) 1) (= b1 0))
                                (error "present_ps3am: has-depth=1 with NULL b1 VA"))))
                          (let ((ndw 0))
                            (loop while (< ndw 32768)
                                  do (let ((w (host-amdgpu-map-read32 sh-m (+ sh-off (* ndw 4)))))
                                       (rdna-exec-prog-put ndw w)
                                       (incf ndw)
                                       (when (= w #xBF810000) (return))))
                            (rdna-exec-set-nprog ndw))
                          (dotimes (y gy)
                            (dotimes (x gx)
                              (rdna-exec-init wave #xFFFFFFFF 0)
                              (rdna-sgpr-set64 wave 0 d-ka-va)
                              (rdna-sgpr-set32 wave 2 x)
                              (rdna-sgpr-set32 wave 3 y)
                              (dotimes (l local-x) (rdna-vgpr-set32 wave 0 l l))
                              (let ((st (rdna-exec-run wave 2000000)))
                                (unless (= st +rdna-exec-ended+)
                                  (error "present_ps3am: dispatch stopped status ~D bad-op ~D"
                                         st *rdna-exec-bad-op*)))))
                          (incf *ib-dispatches*))))
                     (incf pos (+ 1 cnt))))))
    (copy-rdna-to-bo c-m c-h c-va c-sz)
    (copy-rdna-to-bo z-m z-h z-va z-sz)
    (copy-rdna-to-map rb-m rb-va 0 rb-sz))
  nil)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun vp-pos-col ()
    (loop for i in (list (isa.rsx::vp-assemble :vec 'isa.rsx::vmov :vres t :dst 0 :isrc 0
                                               :src0 (isa.rsx::vp-src-bits :input 0))
                         (isa.rsx::vp-assemble :vec 'isa.rsx::vmov :vres t :dst 1 :isrc 3
                                               :src0 (isa.rsx::vp-src-bits :input 0) :end t))
          append (loop for k below 4 collect (ldb (byte 32 (* 32 (- 3 k))) i))))

  (defun vp-pos-uv ()
    (loop for i in (list (isa.rsx::vp-assemble :vec 'isa.rsx::vmov :vres t :dst 0 :isrc 0
                                               :src0 (isa.rsx::vp-src-bits :input 0))
                         (isa.rsx::vp-assemble :vec 'isa.rsx::vmov :vres t :dst 7 :isrc 8
                                               :src0 (isa.rsx::vp-src-bits :input 0) :end t))
          append (loop for k below 4 collect (ldb (byte 32 (* 32 (- 3 k))) i))))

  (defun fp-col0 ()
    (isa.rsx::fp-memory-words (list (isa.rsx::fp-assemble 'isa.rsx::mov :dst 0 :attr 1
                                                          :src0 (isa.rsx::fp-src-bits :input 0) :end t))))

  (defun fp-tex0 ()
    (isa.rsx::fp-memory-words (list (isa.rsx::fp-assemble 'isa.rsx::tex :dst 0 :attr 4 :tex 0
                                                          :src0 (isa.rsx::fp-src-bits :input 0) :end t))))

  (defun draw (first count)
    `((NV4097_SET_BEGIN_END 5) (NV4097_DRAW_ARRAYS ,(logior first (ash (- count 1) 24))) (NV4097_SET_BEGIN_END 0))))

(defparameter *verts*
  '(;; 0..5: two smooth intersecting triangles (depth LESS)
    (-0.92 -0.90 0.5 1.0 #xFF0000FF) (0.60 -0.82 0.5 1.0 #x00FF00FF) (-0.70 0.86 0.5 1.0 #x0000FFFF)
    (-0.18 -0.96 0.2 1.0 #xFFFF00FF) (0.96  0.14 0.8 1.0 #x00FFFFFF) (-0.42 0.70 0.8 1.0 #xFF00FFFF)
    ;; 6..8: perspective-correct W = 1, 3, 2
    (0.15 0.15 0.3 1.0 #xFFFFFFFF) (2.85 0.90 0.9 3.0 #xFF0000FF) (1.20 1.90 0.6 2.0 #x000000FF)
    ;; 9..11: additive blend (ONE ONE), depth off + write off (bound depth buffer regression!)
    (-0.80 -0.20 0.5 1.0 #x403020FF) (0.20 -0.20 0.5 1.0 #x403020FF) (-0.30 0.70 0.5 1.0 #x403020FF)
    ;; 12..14: alpha blend (SRC_ALPHA, ONE_MINUS_SRC_ALPHA)
    (-0.20 0.20 0.5 1.0 #xFF800080) (0.70 0.20 0.5 1.0 #xFF800080) (0.25 0.95 0.5 1.0 #xFF800080)
    ;; 15..17: scissored triangle
    (-1.0 -1.0 0.5 1.0 #x20C060FF) (3.0 -1.0 0.5 1.0 #x20C060FF) (-1.0 3.0 0.5 1.0 #x20C060FF)
    ;; 18..20: flat shaded triangle
    (0.50 0.40 0.5 1.0 #xFF0000FF) (0.98 0.45 0.5 1.0 #x00FF00FF) (0.72 0.96 0.5 1.0 #x0000FFFF)
    ;; 21..26: textured quad (nearest & bilinear) in upper-right quadrant
    (0.05 -0.95 0.5 1.0 #xFFFFFFFF) (0.95 -0.95 0.5 1.0 #xFFFFFFFF) (0.95 -0.05 0.5 1.0 #xFFFFFFFF)
    (0.05 -0.95 0.5 1.0 #xFFFFFFFF) (0.95 -0.05 0.5 1.0 #xFFFFFFFF) (0.05 -0.05 0.5 1.0 #xFFFFFFFF)))

(defparameter *uvs*
  '(0.0 0.0 0.0 1.0  1.0 0.0 0.0 1.0  1.0 1.0 0.0 1.0
    0.0 0.0 0.0 1.0  1.0 1.0 0.0 1.0  0.0 1.0 0.0 1.0))

(defparameter *scene-src*
  `((NV4097_SET_CONTEXT_DMA_COLOR_A #xFEED0000 #xFEED0000)
    (NV4097_SET_SURFACE_CLIP_HORIZONTAL ,(ash +w+ 16) ,(ash +h+ 16) #x148 ,(* 4 +w+) 0 #x10000)
    (NV4097_SET_SURFACE_PITCH_Z ,(* 4 +w+))
    (NV4097_SET_SURFACE_COLOR_TARGET 1)
    (NV4097_SET_VIEWPORT_HORIZONTAL ,(ash +w+ 16) ,(ash +h+ 16))
    (NV4097_SET_VIEWPORT_OFFSET 16.0 12.0 0.5 0.0 16.0 12.0 0.5 0.0)
    (NV4097_SET_SCISSOR_HORIZONTAL ,(ash +w+ 16) ,(ash +h+ 16))
    (NV4097_SET_COLOR_CLEAR_VALUE #xFF204080)
    (NV4097_SET_ZSTENCIL_CLEAR_VALUE #xFFFFFF00)
    (NV4097_SET_CLEAR_RECT_HORIZONTAL ,(ash +w+ 16) ,(ash +h+ 16))
    (NV4097_CLEAR_SURFACE #xF3)
    ;; Programme 0: smooth colour (COL0)
    (NV4097_SET_TRANSFORM_PROGRAM_LOAD 0)
    (NV4097_SET_TRANSFORM_PROGRAM ,@(vp-pos-col))
    (NV4097_SET_TRANSFORM_PROGRAM_START 0)
    (NV4097_SET_VERTEX_ATTRIB_OUTPUT_MASK 3)
    (NV4097_SET_SHADER_CONTROL #x40)
    (NV4097_SET_SHADER_PROGRAM #x20001)
    (NV4097_SET_VERTEX_DATA_ARRAY_OFFSET #x80100000 0 0 #x80101000)
    (NV4097_SET_VERTEX_DATA_ARRAY_FORMAT #x1042 0 0 #x0444)
    ;; 1, 2: depth-tested smooth + perspective
    (NV4097_SET_DEPTH_TEST_ENABLE 1) (NV4097_SET_DEPTH_MASK 1) (NV4097_SET_DEPTH_FUNC #x201)
    ,@(draw 0 6) ,@(draw 6 3)
    ;; 3: additive blend with depth test OFF and depth write OFF (depth surface still bound!)
    (NV4097_SET_DEPTH_TEST_ENABLE 0) (NV4097_SET_DEPTH_MASK 0)
    (NV4097_SET_BLEND_ENABLE 1) (NV4097_SET_BLEND_FUNC_SFACTOR #x00010001) (NV4097_SET_BLEND_FUNC_DFACTOR #x00010001)
    (NV4097_SET_BLEND_EQUATION #x80068006)
    ,@(draw 9 3)
    ;; 4: alpha blend
    (NV4097_SET_BLEND_FUNC_SFACTOR #x03020302) (NV4097_SET_BLEND_FUNC_DFACTOR #x03030303)
    ,@(draw 12 3)
    ;; 5: scissored triangle
    (NV4097_SET_BLEND_ENABLE 0)
    (NV4097_SET_SCISSOR_HORIZONTAL ,(logior 24 (ash 6 16)) ,(logior 12 (ash 6 16)))
    ,@(draw 15 3)
    (NV4097_SET_SCISSOR_HORIZONTAL ,(ash +w+ 16) ,(ash +h+ 16))
    ;; 6: flat shaded triangle
    (NV4097_SET_SHADE_MODE #x1D00)
    ,@(draw 18 3)
    (NV4097_SET_SHADE_MODE #x1D01)
    ;; Programme 1: 2D textured quad (nearest on left half, bilinear on right half)
    (NV4097_SET_TEXTURE_OFFSET #x30000
      ,(logior 1 (ash 1 3) (ash 2 4) (ash #xA5 8) (ash 1 16))
      ,(logior 3 (ash 3 8))
      #x80000000
      #x0000AAE4
      ,(logior (ash 1 16) (ash 1 24))
      ,(logior (ash 2 16) 2))
    (NV4097_SET_TEXTURE_CONTROL3 8)
    (NV4097_SET_TRANSFORM_PROGRAM_LOAD 0)
    (NV4097_SET_TRANSFORM_PROGRAM ,@(vp-pos-uv))
    (NV4097_SET_TRANSFORM_PROGRAM_START 0)
    (NV4097_SET_VERTEX_ATTRIB_OUTPUT_MASK ,(logior 1 (ash 1 14)))
    (NV4097_SET_SHADER_CONTROL #x40)
    (NV4097_SET_SHADER_PROGRAM #x21001)
    (NV4097_SET_VERTEX_DATA_ARRAY_OFFSET #x80100000 0 0 0 0 0 0 0 #x80102000)
    (NV4097_SET_VERTEX_DATA_ARRAY_FORMAT #x1042 0 0 0 0 0 0 0 #x1042)
    (NV4097_SET_SCISSOR_HORIZONTAL ,(logior 16 (ash 8 16)) ,(logior 0 (ash 12 16)))
    ,@(draw 21 6)
    ;; Switch to bilinear filter on right half of textured quad
    (NV4097_SET_TEXTURE_FILTER ,(logior (ash 2 16) (ash 2 24)))
    (NV4097_SET_SCISSOR_HORIZONTAL ,(logior 24 (ash 8 16)) ,(logior 0 (ash 12 16)))
    ,@(draw 21 6)
    (NV4097_SET_SCISSOR_HORIZONTAL ,(ash +w+ 16) ,(ash +h+ 16))
    (GCM_FLIP_COMMAND 0)
    done
    (:jump done)))

(defun run-scene ()
  (let ((r (make-rsx))
        (cmds (rsx-assemble #x1000 *scene-src*))
        (end (cdr (assoc 'done (rsx-assemble-labels #x1000 *scene-src*))))
        (fp0 (fp-col0))
        (fp1 (fp-tex0)))
    (setf (rsx-io-base r) +io+ (rsx-io-size r) #x1000000
          (rsx-control r) +control+ (rsx-label-base r) +labels+
          (aref (rsx-display-width r) 0) +w+ (aref (rsx-display-height r) 0) +h+
          (aref (rsx-display-pitch r) 0) (* 4 +w+) (rsx-display-count r) 1)
    ;; 2x2 A8R8G8B8 linear texture at local #xC0030000: Red, Green / Blue, White
    (mem-write 32 #xC0030000 #xFFFF0000)
    (mem-write 32 #xC0030004 #xFF00FF00)
    (mem-write 32 #xC0030008 #xFF0000FF)
    (mem-write 32 #xC003000C #xFFFFFFFF)
    ;; Vertex arrays: positions at +io+#x100000, colours at +io+#x101000, UVs at +io+#x102000 (for verts 21..26)
    (loop for (x y z w col) in *verts* for i from 0
          do (mem-write 32 (+ +io+ #x100000 (* 16 i) 0) (f32-bits x))
             (mem-write 32 (+ +io+ #x100000 (* 16 i) 4) (f32-bits y))
             (mem-write 32 (+ +io+ #x100000 (* 16 i) 8) (f32-bits z))
             (mem-write 32 (+ +io+ #x100000 (* 16 i) 12) (f32-bits w))
             (mem-write 32 (+ +io+ #x101000 (* 4 i)) col))
    (loop for u in *uvs* for k from 0
          do (mem-write 32 (+ +io+ #x102000 (* 16 21) (* 4 k)) (f32-bits u)))
    (loop for w in fp0 for i from 0 do (mem-write 32 (+ #xC0020000 (* 4 i)) w))
    (loop for w in fp1 for i from 0 do (mem-write 32 (+ #xC0021000 (* 4 i)) w))
    (loop for w in cmds for i from 0 do (mem-write 32 (+ +io+ #x1000 (* 4 i)) w))
    (mem-write 32 (+ +control+ 4) #x1000)
    (mem-write 32 +control+ end)
    (rsx-run r 1000)))

(defun snap-pixels ()
  (let ((buf (make-array (* +w+ +h+) :element-type 'u32 :initial-element 0)))
    (dotimes (y +h+)
      (dotimes (x +w+)
        (setf (aref buf (+ (* y +w+) x)) (present-sw-surface-pixel #xC0000000 x y))))
    buf))

(defun hash-pixels (buf)
  (let ((h #x811C9DC5))
    (dotimes (i (length buf))
      (let ((v (aref buf i)))
        (dotimes (k 4)
          (setq h (wrap 32 (* (logxor h (ldb (byte 8 (* 8 k)) v)) #x01000193))))))
    h))

(setq isa.rdna::*amdgpu-ref-mode* :amdgpu
      isa.rdna::*amdgpu-ref-nodes* '((152 #x7590) (149 #x13C0))
      isa.rdna::*amdgpu-ref-trace* nil
      present::*am3d-ib-bytes*    65536
      present::*am3d-sh-bytes*    524288
      present::*am3d-ka-bytes*    16384
      present::*am3d-up-bytes*    65536
      present::*am3d-color-bytes* 65536
      present::*am3d-depth-bytes* 65536
      present::*am3d-tex-bytes*   16384
      present::*am3d-rb-bytes*    65536)

;; 1. Run on AMD RDNA wave32 compute rasterizer (am3d + grvrdna + rdnaexec);
;;    pin dispatch mode = 1 (GPU) so this 32x24 ISA test exercises the GPU rasterizer path.
(setq present::*am3d-dispatch-mode* 1)
(present-open +w+ +h+ 2)
(let ((cmds (run-scene))
      (gpu-px (snap-pixels))
      (gpu-frags present::*sw-frag-total*))
  (format t "commands ~D~%" cmds)
  (format t "gpu hash ~8,'0X, cpu fallback fragments ~D~%" (hash-pixels gpu-px) gpu-frags)
  (format t "rdnaexec submits ~D, dispatches ~D~%" *ib-runs* *ib-dispatches*)
  (present-close)
  ;; 2. Re-run the exact same RSX scene on the CPU software rasterizer and compare every pixel!
  (setq present::*am3d-state* 2)
  (present-open +w+ +h+ 2)
  (run-scene)
  (let ((cpu-px (snap-pixels))
        (diff 0))
    (dotimes (i (* +w+ +h+))
      (unless (= (aref gpu-px i) (aref cpu-px i))
        (when (< diff 8)
          (format t "DIFF at (~D,~D): gpu=~8,'0X cpu=~8,'0X~%"
                  (mod i +w+) (floor i +w+) (aref gpu-px i) (aref cpu-px i)))
        (incf diff)))
    (format t "cpu hash ~8,'0X, pixels apart ~D of ~D~%" (hash-pixels cpu-px) diff (* +w+ +h+))
    (unless (and (= diff 0) (= gpu-frags 0))
      (error "present_ps3am: mismatch (diff=~D, gpu-frags=~D)" diff gpu-frags)))
  (present-close))
