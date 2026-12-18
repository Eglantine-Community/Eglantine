;;;; vkgfx.lisp - guest-agnostic core:gfx + core:grv Vulkan draw and compute replay layer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Shared Vulkan presenter execution engine over abstract core:gfx state, core:grv -> grvspv
;;;; shaders, and paircache/texup/frame subsystems. Parameterized by guest callbacks so any
;;;; machine whose command processor derives core:gfx state and lifts shaders to core:grv
;;;; executes draws and compute dispatches on Vulkan with zero per-pair Vulkan glue.

(in-package :present)

(defstruct (vkgfx (:conc-name vgx-))
  (pc (make-pair-cache) :type pair-cache)
  (draws 0 :type u32)
  (skips 0 :type u32)
  (why 0 :type u32)
  (made 0 :type u32)
  (failed-op 0 :type u32)
  (dispatches 0 :type u32)
  (dispatch-skips 0 :type u32)
  (dispatch-why 0 :type u32)
  (dispatch-aux 0 :type u32)
  (cs-img (make-array 192 :element-type 'u32 :initial-element 0) :type (simple-array u32 (192))))

(declaim (type vkgfx *vkgfx*))
(defparameter *vkgfx* (make-vkgfx))

(defun present-gpu-open (p)
  "reset the shared guest-agnostic Vulkan graphics/compute cache on presenter open"
  (declare (type present p) (ignorable p))
  (pair-cache-open (vgx-pc *vkgfx*))
  nil)

(defun present-gpu-close (p)
  "destroy cached Vulkan resources in the shared guest-agnostic cache on presenter close"
  (declare (type present p))
  (pair-cache-close (vgx-pc *vkgfx*) p)
  nil)

(defun present-vkgfx-skip (ctx p why)
  "record a skipped draw in CTX and inform the presenter P -> nil"
  (declare (type vkgfx ctx) (type present p) (type u32 why))
  (setf (vgx-skips ctx) (+ (vgx-skips ctx) 1) (vgx-why ctx) why)
  (present-skip p 0)
  nil)

(defun present-vkgfx-cs-skip (ctx why)
  "record a skipped compute dispatch in CTX -> nil"
  (declare (type vkgfx ctx) (type u32 why))
  (setf (vgx-dispatch-skips ctx) (+ (vgx-dispatch-skips ctx) 1) (vgx-dispatch-why ctx) why)
  nil)

(defmacro present-vkgfx-module
    ((ctx p key stage &key (sb-set 1) (sb-base 2) (sb-readonly 1) (img-set 0) (img-base 20)
                           (lds-dwords 0) (local-x 0) (local-y 0) (local-z 0)
                           translate copy-iface failed-code on-fail spv-key-var spv-n-var on-spv))
  "Look up or compile a core:grv -> grvspv shader module into CTX's pair-cache -> VkShaderModule handle or 0."
  (let ((cv (gensym "CTX")) (pv (gensym "P")) (kv (or spv-key-var (gensym "KEY"))) (stv (gensym "ST"))
        (pc (gensym "PC")) (found (gensym "FOUND")) (ok (gensym "OK")) (n (or spv-n-var (gensym "N")))
        (fc (gensym "FC")) (h (gensym "H")))
    `(block vkgfx-mod
       (let* ((,cv ,ctx) (,pv ,p) (,kv ,key) (,stv ,stage) (,pc (vgx-pc ,cv))
              (,found (pair-module-find ,pc ,kv)))
         (declare (type vkgfx ,cv) (type present ,pv) (type u64 ,kv) (type u32 ,stv ,found) (type pair-cache ,pc))
         (unless (= ,found 0) (return-from vkgfx-mod (pair-module-at ,pc (- ,found 1))))
         (let ((,ok ,translate) (,n 0))
           (declare (type u32 ,ok ,n))
           (when (= ,ok 1)
             ,copy-iface
             (setq ,n (isel:grvspv-compile-iface ,stv :sb-set ,sb-set :sb-base ,sb-base :sb-readonly ,sb-readonly
                                                 :img-set ,img-set :img-base ,img-base :lds-dwords ,lds-dwords
                                                 :local-x ,local-x :local-y ,local-y :local-z ,local-z)))
           (when (= ,n 0)
             (let ((,fc ,failed-code))
               (declare (type u32 ,fc))
               (setf (vgx-failed-op ,cv) (if (= ,fc 0) #x20000 ,fc)))
             ,@(when on-fail `(,on-fail))
             (return-from vkgfx-mod 0))
           ,@(when on-spv `(,on-spv))
           (let ((,h (present-vk-module (pr-device ,pv) isel:*gs-words* ,n)))
             (declare (type u64 ,h))
             (if (= ,h 0)
                 (setf (vgx-failed-op ,cv) #x20002)
                 (progn
                   (pair-module-store ,pc ,pv ,kv ,h 0)
                   (setf (vgx-made ,cv) (+ (vgx-made ,cv) 1))))
             ,h))))))

(defmacro present-vkgfx-texture-image
    ((ctx p g u w h d wb hb gbytes tiled-p shape-key hash-bytes x-var y-var z-var
      &key (allow-3d nil) (check-once t) (max-texels nil) (track-stats nil))
     lin-addr-form tile-addr-form)
  "Ensure unit U's cached Vulkan image in CTX's pair-cache, detiling and uploading via PAIR-UPLOAD-BLOCKS-LE -> slot+1 or 0."
  (let* ((cv (gensym "CTX")) (pv (gensym "P")) (gv (gensym "G")) (uv (gensym "U")) (pc (gensym "PC"))
         (code (gensym "CODE")) (vk (gensym "VK")) (hbytes (gensym "HB")) (wv (gensym "W")) (hv (gensym "H"))
         (dv (gensym "D")) (wbv (gensym "WB")) (hbv (gensym "HBL")) (gbv (gensym "GB")) (srgb (gensym "SRGB"))
         (flags (gensym "FL")) (addr (gensym "ADDR")) (img (gensym "IMG")) (slot (gensym "SLOT"))
         (up `(when (= (pair-upload-blocks-le (,pv ,img ,code ,wv ,hv ,dv ,wbv ,hbv ,gbv ,hbytes ,tiled-p
                                               ,x-var ,y-var ,z-var ,@(when track-stats `(,pc)))
                         ,lin-addr-form ,tile-addr-form)
                       0)
                (setf (aref (pc-tex-hash ,pc) ,slot) 0)
                ,@(if track-stats
                      `((setf (pc-tex-full ,pc) (+ (pc-tex-full ,pc) 1)))
                      `((return-from vkgfx-tex 0))))))
    `(block vkgfx-tex
       (let* ((,cv ,ctx) (,pv ,p) (,gv ,g) (,uv ,u) (,pc (vgx-pc ,cv))
              (,code (gfx-ref ,gv texture ,uv format)) (,vk (vk-format-of ,code :texture))
              (,hbytes (vk-format-host-bytes ,code :texture))
              (,wv ,w) (,hv ,h) (,dv ,d) (,wbv ,wb) (,hbv ,hb) (,gbv ,gbytes)
              (,addr (gfx-ref ,gv texture ,uv address))
              (,srgb (if (and (= (gfx-ref ,gv texture ,uv srgb) 7) (/= (vk-srgb-format ,vk) 0)) 1 0))
              (,flags (logior ,@(when allow-3d `((if (= (gfx-ref ,gv texture ,uv kind) (gfx-code texture-kind d3)) 2 0)))
                              (if ,(if allow-3d `(/= (vk-srgb-format ,vk) 0) `(= ,srgb 1)) 4 0))))
         (declare (type vkgfx ,cv) (type present ,pv) (type gfx ,gv) (type u8 ,uv) (type pair-cache ,pc)
                  (type u32 ,code ,vk ,hbytes ,wv ,hv ,dv ,wbv ,hbv ,gbv ,srgb ,flags) (type u64 ,addr))
         (when (or (= ,vk 0) ,@(when max-texels `((> (* ,wv ,hv) ,max-texels))))
           (return-from vkgfx-tex 0))
         (pair-texture-ensure
           (,pc ,pv ,addr ,shape-key (+ (pr-frames ,pv) 1) ,img ,slot
            :check-once ,check-once :return-slot t :vkfmt ,vk :w ,wv :h ,hv :d ,dv :flags ,flags
            :hash-form (present-vk-mem-hash (wrap 32 ,addr) ,hash-bytes)
            ,@(when track-stats `(:on-hit (setf (pc-tex-hits ,pc) (+ (pc-tex-hits ,pc) 1))))
            :on-upload-hit ,up :on-upload-new ,up))))))

(defmacro present-vkgfx-prepare-textures
    ((ctx p g first count k-var u-var key-var &key (depth-rtt nil) (allow-3d nil))
     derive-enabled-form sampler-key-form tex-image-form)
  "Prepare COUNT sampled texture units starting at FIRST into CTX's pair-cache -> unit bitmask."
  (let ((cv (gensym "CTX")) (pv (gensym "P")) (gv (gensym "G")) (fv (gensym "FIRST"))
        (mask (gensym "MASK")) (en (gensym "EN")))
    `(let ((,cv ,ctx) (,pv ,p) (,gv ,g) (,fv ,first) (,mask 0))
       (declare (type vkgfx ,cv) (type present ,pv) (type gfx ,gv) (type u8 ,fv) (type u32 ,mask))
       (dotimes (,k-var ,count ,mask)
         (let ((,u-var (+ ,fv ,k-var)) (,key-var #xCBF29CE484222325))
           (declare (type u8 ,u-var) (type u64 ,key-var))
           (let ((,en ,derive-enabled-form))
             (declare (type u32 ,en))
             ,sampler-key-form
             (pair-prepare-sampled-unit ((vgx-pc ,cv) ,pv ,gv ,u-var ,key-var (/= ,en 0)
                                         :depth-rtt ,depth-rtt :allow-3d ,allow-3d)
               ,tex-image-form))
           (setq ,mask (logior ,mask (ash 1 ,u-var))))))))

(defmacro present-vkgfx-stage-draw-data
    ((p base-words table-dwords w0 w1 nbuf-fn addr-fn bytes-fn slot-fn table-fn tn-fn
      &key rect-p indexed-p count rect-slot index-var index-form))
  "Stage two draw stages' tables and buffers into P's upload buffer (with optional rect-list u32 index staging) -> 1 or 0."
  (let ((at (gensym "AT")) (next (gensym "NEXT")) (cnt (gensym "CNT")))
    (if rect-slot
        `(pair-stage-draw-data
           (,p ,base-words ,table-dwords ,w0 ,w1 ,nbuf-fn ,addr-fn ,bytes-fn ,slot-fn ,table-fn ,tn-fn ,at ,next)
           (setf (aref (,table-fn ,w0) ,rect-slot) 0)
           (when (and ,rect-p ,indexed-p)
             (let ((,cnt ,count))
               (declare (type u32 ,cnt))
               (when (or (> (+ ,next (* 4 ,cnt)) (* 16 1024 1024)) (> (+ ,at ,next (* 4 ,cnt)) (pr-upload-size ,p)))
                 (return-from pair-stage-draw 0))
               (dotimes (,index-var ,cnt) (host-vkp-put32 (+ ,at ,next (* 4 ,index-var)) ,index-form))
               (setf (aref (,table-fn ,w0) ,rect-slot) (floor ,next 4))
               (setq ,next (logand (+ ,next (* 4 ,cnt) 15) (lognot 15)))))
           (when (> (+ ,at ,next) (pr-upload-size ,p)) (return-from pair-stage-draw 0))
           (host-vkp-put32 (+ ,at (* 4 ,rect-slot)) (aref (,table-fn ,w0) ,rect-slot)))
        `(pair-stage-draw-data
           (,p ,base-words ,table-dwords ,w0 ,w1 ,nbuf-fn ,addr-fn ,bytes-fn ,slot-fn ,table-fn ,tn-fn ,at ,next)))))

(defmacro present-vkgfx-draw
    ((ctx g count indexed-p p-var pg-var
      &key (rect-p nil) (depth-mask nil) pre-derive walk-form compile-vs compile-fs stage-data
           prepare-textures clear-form patch-pipeline tex-mask
           blend-r blend-g blend-b blend-a index-var index-form on-skip on-drawn))
  "Execute one guest-agnostic core:gfx draw on Vulkan through CTX -> nil."
  (let* ((cv (gensym "CTX")) (gv (gensym "G")) (cnt (gensym "CNT")) (a (gensym "A")) (cb (gensym "CB"))
        (vs (gensym "VS")) (fs (gensym "FS")) (tex (gensym "TEX")) (sx (gensym "SX")) (sy (gensym "SY"))
        (rec (gensym "RECT"))
        (skip (lambda (code)
                (if on-skip
                    `(progn (present-vkgfx-skip ,cv ,p-var ,code) (,on-skip ,code) (return-from vkgfx-draw nil))
                    `(return-from vkgfx-draw (present-vkgfx-skip ,cv ,p-var ,code))))))
    `(block vkgfx-draw
       (let ((,cv ,ctx) (,p-var *present*))
         (declare (type vkgfx ,cv) (type present ,p-var))
         (when (= (pr-open ,p-var) 0) (return-from vkgfx-draw nil))
         (present-frame ,p-var)
         (let* ((,gv ,g) (,pg-var *present-gfx*) (,a *present-arena*) (,cb (pr-cb ,p-var)) (,cnt ,count)
                (,rec ,(if rect-p `(if ,rect-p 1 0) 0)))
           (declare (type gfx ,gv ,pg-var) (type u32 ,cnt ,rec))
           (when (= ,cnt 0) (return-from vkgfx-draw nil))
           ,@(when pre-derive `(,pre-derive))
           (unless (present-valid-viewport-p ,gv 32768.0) ,(funcall skip 6))
           (when (= ,walk-form 0) ,(funcall skip 1))
           (let ((,vs ,compile-vs) (,fs ,compile-fs))
             (declare (type u64 ,vs ,fs))
             (when (or (= ,vs 0) (= ,fs 0)) ,(funcall skip 2))
             (when (= ,stage-data 0) ,(funcall skip 3))
             (let ((,tex ,prepare-textures))
               (declare (type u32 ,tex))
               (when (= (present-pass ,p-var ,gv) 0) ,(funcall skip 4))
               ,@(when clear-form `(,clear-form))
               (present-prepare-pipeline-gfx ,p-var ,pg-var ,gv ,vs ,fs)
               (setf (gfx-ref ,pg-var primitive topology) (gfx-rewrite-topology (gfx-ref ,gv primitive topology)))
               ,@(when patch-pipeline `(,patch-pipeline))
               (when (= (present-use-pipeline ,p-var ,a ,cb ,pg-var) 0) ,(funcall skip 5))
               (pair-bind-textures (vgx-pc ,cv) ,p-var ,(if tex-mask `(logand ,tex ,tex-mask) tex))
               (let* ((,sx (min (gfx-ref ,gv scissor 0 x) (pr-pass-width ,p-var)))
                      (,sy (min (gfx-ref ,gv scissor 0 y) (pr-pass-height ,p-var))))
                 (declare (type u32 ,sx ,sy))
                 (present-emit-dynamic-state
                  ,p-var ,a ,cb (gfx-ref ,gv viewport 0 x) (gfx-ref ,gv viewport 0 y)
                  (gfx-ref ,gv viewport 0 width) (gfx-ref ,gv viewport 0 height)
                  (min 1.0 (max 0.0 (gfx-ref ,gv viewport 0 min-depth)))
                  (min 1.0 (max 0.0 (gfx-ref ,gv viewport 0 max-depth)))
                  ,sx ,sy (min (gfx-ref ,gv scissor 0 width) (- (pr-pass-width ,p-var) ,sx))
                  (min (gfx-ref ,gv scissor 0 height) (- (pr-pass-height ,p-var) ,sy))
                  ,(if depth-mask 0 `(gfx-ref ,pg-var depth test))
                  ,(if depth-mask 0 `(gfx-ref ,pg-var depth write))
                  (gfx-ref ,gv depth compare)
                  (if (= ,rec 1) 0 (gfx-ref ,gv raster cull-mode))
                  (gfx-ref ,gv raster front-face)
                  ,(if depth-mask 0 `(gfx-ref ,gv stencil-face 0 reference))
                  ,(if depth-mask 0 `(gfx-ref ,gv stencil-face 1 reference))
                  0 ,blend-r ,blend-g ,blend-b ,blend-a))
               (if (= ,rec 1)
                   (vk-emit-draw ,a ,cb (* 6 (floor ,cnt 3)) 1 0 0)
                   (present-emit-rewritten-draw
                    (,p-var ,a ,cb (gfx-ref ,gv primitive topology) ,cnt ,indexed-p ,index-var
                     ,(funcall skip 6) ,(funcall skip 3))
                    ,index-form))
               (vka-reset ,a)
               (setf (vgx-draws ,cv) (+ (vgx-draws ,cv) 1) (pr-draws ,p-var) (+ (pr-draws ,p-var) 1))
               ,@(when on-drawn `(,on-drawn))))))
       nil)))

(defmacro present-vkgfx-dispatch
    ((ctx p-var nunits nsto sto-fmt base-hash rsrc2 tx ty tz lds gx gy gz extra-var
      &key walk-form prepare-storage prepare-textures compile-module stage-data
           nbuf buf-wr buf-addr buf-bytes addr-var on-writeback (aux-inc 0) on-skip on-dispatched))
  "Execute one guest-agnostic core:grv compute dispatch on Vulkan through CTX -> nil."
  (let ((cv (gensym "CTX")) (pc (gensym "PC")) (data (gensym "DATA")) (why (gensym "WHY"))
        (gxv (gensym "GX")) (gyv (gensym "GY")) (gzv (gensym "GZ")))
    `(block vkgfx-cs
       (let ((,cv ,ctx) (,p-var *present*))
         (declare (type vkgfx ,cv) (type present ,p-var))
         (when (= (pr-open ,p-var) 0) (return-from vkgfx-cs nil))
         (present-frame ,p-var)
         (let ((,gxv ,gx) (,gyv ,gy) (,gzv ,gz) (,pc (vgx-pc ,cv)))
           (declare (type u32 ,gxv ,gyv ,gzv) (type pair-cache ,pc))
           (when (or (= ,gxv 0) (= ,gyv 0) (= ,gzv 0)) (return-from vkgfx-cs nil))
           (macrolet ((cs-skip (,why)
                        (list 'progn (list 'present-vkgfx-cs-skip ',cv ,why)
                              ,@(when on-skip `((list ',on-skip ,why)))
                              nil)))
             (when (= ,walk-form 0) (return-from vkgfx-cs (cs-skip 1)))
             (let ((,data (pair-run-compute-dispatch
                            (,pc ,p-var ,nunits ,nsto ,sto-fmt ,base-hash ,rsrc2 ,tx ,ty ,tz ,lds ,gxv ,gyv ,gzv ,extra-var)
                            :prepare-storage ,prepare-storage
                            :prepare-textures ,prepare-textures
                            :compile-module ,compile-module
                            :stage-data ,stage-data
                            :on-skip cs-skip)))
               (declare (type u32 ,data))
               (unless (= ,data 0)
                 (setf (vgx-dispatches ,cv) (+ (vgx-dispatches ,cv) 1)
                       (vgx-dispatch-aux ,cv) (+ (vgx-dispatch-aux ,cv) ,aux-inc))
                 (present-readback-compute-buffers
                  (,p-var ,nbuf ,buf-wr ,buf-addr ,buf-bytes (pc-cs-buf-off ,pc) (- ,data 1) ,addr-var)
                  ,on-writeback)
                 ,@(when on-dispatched `(,on-dispatched)))))))
       nil)))
