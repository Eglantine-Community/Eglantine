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
  (why-count (make-array 9 :element-type 'u32 :initial-element 0) :type (simple-array u32 (9)))
  (made 0 :type u32)
  (failed 0 :type u32)
  (failed-op 0 :type u32)
  (dispatches 0 :type u32)
  (dispatch-skips 0 :type u32)
  (dispatch-why 0 :type u32)
  (dispatch-aux 0 :type u32)
  (loads 0 :type u32)
  (writebacks 0 :type u32)
  (depth-loads 0 :type u32)
  (depth-writebacks 0 :type u32)
  (tex-decoded 0 :type u32)
  (aux1 0 :type u32)
  (aux2 0 :type u32)
  (pending 0 :type u32)
  (vs-slot 0 :type u32)
  (detile-pipe 0 :type u64)
  (wb-refused 0 :type u32)
  (wb-said 0 :type u32)
  (depth-form 0 :type u32)
  (depth-said 0 :type u32)
  (tex-dispatches 0 :type u32)
  (tex-yuv 0 :type u32)
  (dirty (make-array 2048 :element-type 'u8 :initial-element 0) :type (simple-array u8 (2048)))
  (stale (make-array 2048 :element-type 'u8 :initial-element 0) :type (simple-array u8 (2048)))
  (known (make-array 2048 :element-type 'u8 :initial-element 0) :type (simple-array u8 (2048)))
  (fmt (make-array 2048 :element-type 'u32 :initial-element 0) :type (simple-array u32 (2048)))
  (cs-img (make-array 192 :element-type 'u32 :initial-element 0) :type (simple-array u32 (192))))

(declaim (type vkgfx *vkgfx*))
(defparameter *vkgfx* (make-vkgfx))

(defun present-gpu-open (p)
  "reset the shared guest-agnostic Vulkan graphics/compute cache on presenter open"
  (declare (type present p) (ignorable p))
  (let ((c *vkgfx*))
    (pair-cache-open (vgx-pc c))
    (progs-reset)
    (rtcache-reset)
    (setf (vgx-vs-slot c) 0 (vgx-pending c) 0 (vgx-detile-pipe c) 0 (vgx-wb-said c) 0
          (vgx-tex-dispatches c) 0 (vgx-tex-yuv c) 0)
    (dotimes (i 2048) (setf (aref (vgx-dirty c) i) 0 (aref (vgx-stale c) i) 0 (aref (vgx-known c) i) 0)))
  nil)

(defun present-gpu-close (p)
  "destroy cached Vulkan resources in the shared guest-agnostic cache on presenter close"
  (declare (type present p))
  (let ((c *vkgfx*))
    (pair-cache-close (vgx-pc c) p)
    (present-vk-close-progs p)
    (rtcache-reset)
    (unless (= (vgx-detile-pipe c) 0)
      (host-vk-destroy-pipeline (pr-device p) (vgx-detile-pipe c) 0)
      (setf (vgx-detile-pipe c) 0))
    (setf (vgx-vs-slot c) 0 (vgx-tex-dispatches c) 0 (vgx-tex-yuv c) 0))
  nil)

(defun present-vkgfx-skip (ctx p why)
  "record a skipped draw in CTX and inform the presenter P -> nil"
  (declare (type vkgfx ctx) (type present p) (type u32 why))
  (setf (vgx-skips ctx) (+ (vgx-skips ctx) 1) (vgx-why ctx) why)
  (when (< why 9) (setf (aref (vgx-why-count ctx) why) (+ (aref (vgx-why-count ctx) why) 1)))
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

;;; ---- guest-agnostic envshade, progs-cache, vertex-buffer, surface-coherence & detile helpers -------

(defun present-env-vertex-input (pg stride-words)
  "configure the 7-attribute envshade vertex input layout (STRIDE-WORDS u32s per vertex) into PG"
  (declare (type gfx pg) (type u32 stride-words))
  (present-reset-vertex-input pg)
  (dotimes (loc 7)
    (pair-vertex-binding-set pg loc 0
                             (case loc (3 (vk-value VK_FORMAT_R32G32_SFLOAT)) (5 (vk-value VK_FORMAT_R32G32B32_SFLOAT))
                                   (6 (vk-value VK_FORMAT_R32_SFLOAT)) (otherwise (vk-value VK_FORMAT_R32G32B32A32_SFLOAT)))
                             (* 4 stride-words)
                             (case loc (0 0) (1 32) (2 48) (3 88) (4 16) (5 72) (otherwise 64))))
  (setf (gfx-ref pg vertex-binding count) 1)
  nil)

(defun present-vkgfx-env-module (ctx p g kind)
  "cached envshade vertex (KIND 0) or fragment (KIND 1) module in CTX's pair-cache -> slot+1 or 0"
  (declare (type vkgfx ctx) (type present p) (type gfx g) (type u8 kind))
  (let* ((c (vgx-pc ctx)) (key (if (= kind 0) 1 (logior (present-env-key g) 2)))
         (found (pair-module-find c key)))
    (declare (type pair-cache c) (type u64 key) (type u32 found))
    (unless (= found 0) (return-from present-vkgfx-env-module found))
    (let ((a *present-arena*))
      (vka-reset a)
      (let ((h (present-env-module a (pr-device p) g kind)))
        (declare (type u64 h))
        (vka-reset a)
        (if (= h 0) 0 (pair-module-store c p key h))))))

(defmacro present-vkgfx-progs-module
    ((ctx p addr size stage key &key (sb-set 1) (sb-base 0) (sb-readonly 1) (nunits 0)
                                     translate on-fail unit-var unit-words-form))
  "Look up or compile a core:grv -> grvspv shader module in the progs cache -> slot+1 or 0."
  (let ((cv (gensym "CTX")) (pv (gensym "P")) (av (gensym "ADDR")) (sv (gensym "SZ")) (stv (gensym "ST"))
        (kv (gensym "KEY")) (bytes (gensym "BYTES")) (hash (gensym "HASH")) (found (gensym "FOUND"))
        (sc (gensym "SC")) (ok (gensym "OK")) (n (gensym "N")) (h (gensym "H")) (f (gensym "F")) (slot (gensym "SLOT")))
    `(block vkgfx-pmod
       (let* ((,cv ,ctx) (,pv ,p) (,av ,addr) (,sv ,size) (,stv ,stage) (,kv ,key)
              (,bytes (min 65536 (max 16 ,sv))) (,hash (present-mix (host-mem-hash ,av ,bytes) ,sv))
              (,found (progs-find ,av 0 ,stv ,kv)))
         (declare (type vkgfx ,cv) (type present ,pv) (type u32 ,av ,sv ,bytes ,found) (type u8 ,stv) (type u64 ,kv ,hash))
         (when (and (< ,found (+progs-entries+)) (= (progs-check ,found ,hash) 1))
           (return-from vkgfx-pmod (if (= (progs-handle ,found) 0) 0 (+ ,found 1))))
         (let* ((,sc (if (= ,stv 0) (gfx-code shade-stage vertex) (gfx-code shade-stage fragment)))
                (,ok ,translate)
                (,n (if (= ,ok 1)
                        (isel:grvspv-compile-iface ,sc :sb-set ,sb-set :sb-base ,sb-base :sb-readonly ,sb-readonly
                                                   :nan-preserve (present-nan-preserve))
                        0))
                (,h (if (= ,n 0) 0 (present-vk-module (pr-device ,pv) isel:*gs-words* ,n))))
           (declare (type u32 ,sc ,ok ,n) (type u64 ,h))
           (if (= ,h 0)
               (progn (setf (vgx-failed ,cv) (+ (vgx-failed ,cv) 1)) ,@(when on-fail `(,on-fail)))
               (setf (vgx-made ,cv) (+ (vgx-made ,cv) 1)))
           (let* ((,f isel:*gs-iface*)
                  (,slot (progs-store ,av 0 ,stv ,kv ,hash ,av (max 16 ,sv) ,h (sif-in-used ,f)
                                      (logior (sif-sampler-used ,f) (ash (sif-reads-color ,f) 32)))))
             (declare (type u32 ,slot))
             (unless (= *progs-evicted* 0) (present-retire-shader ,pv *progs-evicted*))
             ,@(when (> nunits 0)
                 `((dotimes (,unit-var ,nunits) (progs-set-unit ,slot ,unit-var ,unit-words-form))))
             (if (= ,h 0) 0 (+ ,slot 1))))))))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun vkgfx-depth-form-costs ()
    "-> (form-0 form-1): SPIR-V cost units of shader depth transform vs viewport depth range"
    (flet ((u (op type) (or (isa.spirv::spv-op-cost-units op type) 0)))
      (list (+ (* 2 (u "OpAccessChain" 'isa.spirv::u32)) (* 2 (u "OpLoad" 'isa.spirv::u32))
               (* 2 (u "OpBitcast" 'isa.spirv::f32)) (* 2 (u "OpFMul" 'isa.spirv::f32)) (u "OpFAdd" 'isa.spirv::f32))
            0))))

(defmacro vkgfx-depth-form-pick ()
  (let* ((costs (vkgfx-depth-form-costs))
         (forms (stable-sort (list '(0) '(1 "VK_EXT_depth_clip_control" "VK_EXT_depth_range_unrestricted"))
                             #'< :key (lambda (f) (nth (car f) costs)))))
    `(cond ,@(mapcar (lambda (f) `((and ,@(mapcar (lambda (e) `(= (vk-on ,e) 1)) (cdr f))) ,(car f))) forms)
           (t 0))))

(defun present-vkgfx-depth-form (ctx prefix verbose)
  "pick cheapest Vulkan depth transform (0 shader, 1 viewport) supported by the device, logging once"
  (declare (type vkgfx ctx) (type u32 verbose))
  (let* ((want #.(destructuring-bind (c0 c1) (vkgfx-depth-form-costs) (if (< c1 c0) 1 0)))
         (form (vkgfx-depth-form-pick)))
    (declare (type u32 want form))
    (setf (vgx-depth-form ctx) form)
    (when (= (vgx-depth-said ctx) 0)
      (setf (vgx-depth-said ctx) 1)
      (when (>= verbose 1)
        (host-write-string prefix)
        (host-write-string (if (= form 1) ": the depth transform in the viewport (form 1"
                               ": the depth transform in the vertex program (form 0"))
        (host-write-string (if (= want 1) "; the build's 1: costs " "; the build's 0: costs "))
        (host-write-udec #.(first (vkgfx-depth-form-costs)))
        (host-write-string " and ")
        (host-write-udec #.(second (vkgfx-depth-form-costs)))
        (host-write-string ")") (host-newline)))
    form))

(defun present-vkgfx-local-read-p ()
  "1 when VK_KHR_dynamic_rendering_local_read is enabled on this device"
  (if (= (vk-on "VK_KHR_dynamic_rendering_local_read") 1) 1 0))

(defmacro present-vkgfx-uniform-data
    ((p vs fs s-var c-var w0 w1 w2 w3 w4) addr-form)
  "Stage 2 stages x 16 uniform buffers from PROGS-UNIT plus 5 trailer u32 words into P's GCN data block -> 1 or 0."
  (let ((pv (gensym "P")) (vsv (gensym "VS")) (fsv (gensym "FS")) (at (gensym "AT")) (next (gensym "NEXT"))
        (slot (gensym "SLOT")) (words (gensym "WORDS")) (addr (gensym "ADDR")))
    `(block vkgfx-udata
       (let* ((,pv ,p) (,vsv ,vs) (,fsv ,fs) (,at (present-reserve-gcn-data ,pv)) (,next 64))
         (declare (type present ,pv) (type u32 ,vsv ,fsv ,at ,next))
         (when (= ,at #xFFFFFFFF) (return-from vkgfx-udata 0))
         (dotimes (,s-var 2)
           (let ((,slot (- (if (= ,s-var 0) ,vsv ,fsv) 1)))
             (declare (type u32 ,slot))
             (dotimes (,c-var 16)
               (let ((,words (if (< ,c-var 15) (progs-unit ,slot ,c-var) 0)) (,addr ,addr-form))
                 (declare (type u32 ,words ,addr))
                 (if (or (= ,words 0) (= ,addr 0))
                     (host-vkp-put32 (+ ,at (* 4 (+ ,c-var (* 16 ,s-var)))) 0)
                     (progn
                       (when (> (+ ,at (* 4 (+ ,next ,words))) (pr-upload-size ,pv)) (return-from vkgfx-udata 0))
                       (host-vkp-put-guest (+ ,at (* 4 ,next)) ,addr (* 4 ,words) 0)
                       (host-vkp-put32 (+ ,at (* 4 (+ ,c-var (* 16 ,s-var)))) ,next)
                       (setq ,next (+ ,next ,words))))))))
         (host-vkp-put32 (+ ,at 128) ,w0) (host-vkp-put32 (+ ,at 132) ,w1) (host-vkp-put32 (+ ,at 136) ,w2)
         (host-vkp-put32 (+ ,at 140) ,w3) (host-vkp-put32 (+ ,at 144) ,w4)
         (setf (pr-upload ,pv) (+ ,at (* 4 ,next)))
         (host-vkp-bind-gcn ,at)
         1))))

(defmacro present-vkgfx-upload-vertices
    ((ctx p pg nattr used k-var loc-form code-form count-form stride-form gbytes-form base-form instanced-form))
  "Upload NATTR vertex attributes into CTX's pair-cache and configure PG's vertex bindings -> 0 ok, 1 fail."
  (let ((cv (gensym "CTX")) (pv (gensym "P")) (pgv (gensym "PG")) (pc (gensym "PC")) (fed (gensym "FED"))
        (i (gensym "I")) (loc (gensym "LOC")) (code (gensym "CODE")) (vk (gensym "VK")) (cnt (gensym "CNT"))
        (st (gensym "ST")) (hb (gensym "HB")) (gb (gensym "GB")) (base (gensym "BASE")) (inst (gensym "INST"))
        (at (gensym "AT")) (v (gensym "V")) (dst (gensym "DST")))
    `(block vkgfx-vtx
       (let* ((,cv ,ctx) (,pv ,p) (,pgv ,pg) (,pc (vgx-pc ,cv)) (,fed 0))
         (declare (type vkgfx ,cv) (type present ,pv) (type gfx ,pgv) (type pair-cache ,pc) (type u32 ,fed))
         (present-reset-vertex-input ,pgv)
         (dotimes (,i 16) (setf (aref (pc-vb-offsets ,pc) ,i) 0))
         (dotimes (,k-var ,nattr)
           (let* ((,loc ,loc-form) (,code ,code-form) (,vk (vk-format-of ,code :vertex)) (,inst ,instanced-form)
                  (,cnt ,count-form) (,st ,stride-form) (,hb (vk-format-host-bytes ,code :vertex))
                  (,gb ,gbytes-form) (,base ,base-form))
             (declare (type u32 ,loc ,code ,vk ,cnt ,st ,hb ,gb ,base))
             (when (< ,loc 16)
               (when (= ,vk 0) (return-from vkgfx-vtx 1))
               (let ((,at (pair-upload-vertex-stream (,pc ,pv ,code ,base ,cnt ,st ,gb ,hb :v-var ,v :at-var ,dst)
                            :packed-form (host-vkp-put-guest ,dst ,base (* ,cnt ,gb) (vk-format-transform ,code :vertex))
                            :element-form (present-vk-convert-le :vertex ,code (wrap 32 (+ ,base (* ,v ,st)))
                                                                 (+ ,dst (* ,v ,hb)) 1 ,gb ,hb))))
                 (declare (type u32 ,at))
                 (when (= ,at #xFFFFFFFF) (return-from vkgfx-vtx 1))
                 (setf (aref (pc-vb-offsets ,pc) ,loc) ,at ,fed (logior ,fed (ash 1 ,loc)))
                 (pair-vertex-binding-set ,pgv ,loc ,loc ,vk (if (= ,st 0) 0 ,hb) 0
                                          (if ,inst (gfx-code input-rate instance) (gfx-code input-rate vertex)))))))
         (setf (gfx-ref ,pgv vertex-binding count) 16 (pc-vb-count ,pc) 16)
         (if (= (logand ,used (lognot ,fed)) 0) 0 1)))))

(defun present-vkgfx-note-target (ctx image format)
  "record IMAGE as known with FORMAT in CTX; a first-seen image starts stale"
  (declare (type vkgfx ctx) (type u32 image format))
  (when (and (/= image 0) (< image 2048))
    (when (= (aref (vgx-known ctx) image) 0)
      (setf (aref (vgx-known ctx) image) 1 (aref (vgx-stale ctx) image) 1))
    (setf (aref (vgx-fmt ctx) image) format))
  nil)

(defmacro present-vkgfx-load-color-pixels ((ctx p image w h x-var y-var) pixel-rgba-form)
  "Upload W x H RGBA8 pixels from PIXEL-RGBA-FORM into IMAGE -> 1 or 0."
  (let ((cv (gensym "CTX")) (pv (gensym "P")) (im (gensym "IMG")) (wv (gensym "W")) (hv (gensym "H")) (at (gensym "AT")))
    `(let ((,cv ,ctx) (,pv ,p) (,im ,image) (,wv ,w) (,hv ,h))
       (declare (type vkgfx ,cv) (type present ,pv) (type u32 ,im ,wv ,hv))
       (if (present-with-image-upload (,pv ,at ,im 0 0 ,wv ,hv (* 4 ,wv ,hv))
             (dotimes (,y-var ,hv)
               (dotimes (,x-var ,wv)
                 (host-vkp-put32 (+ ,at (* 4 (+ ,x-var (* ,y-var ,wv)))) ,pixel-rgba-form))))
           (progn (setf (vgx-loads ,cv) (wrap 32 (+ (vgx-loads ,cv) 1))) 1)
           0))))

(defmacro present-vkgfx-load-depth-pixels ((ctx p image fmt-code w h bits x-var y-var) depth-val-form)
  "Upload W x H depth values (BITS bits) from DEPTH-VAL-FORM into IMAGE -> 1 or 0."
  (let ((cv (gensym "CTX")) (pv (gensym "P")) (im (gensym "IMG")) (wv (gensym "W")) (hv (gensym "H"))
        (bv (gensym "BITS")) (vkf (gensym "VKF")) (tb (gensym "TB")) (at (gensym "AT")))
    `(let* ((,cv ,ctx) (,pv ,p) (,im ,image) (,wv ,w) (,hv ,h) (,bv ,bits)
            (,vkf (present-surface-vk-format ,fmt-code)) (,tb (pair-depth-texel ,vkf)))
       (declare (type vkgfx ,cv) (type present ,pv) (type u32 ,im ,wv ,hv ,bv ,vkf ,tb))
       (if (present-with-image-upload (,pv ,at ,im 0 0 ,wv ,hv (* ,tb ,wv ,hv))
             (dotimes (,y-var ,hv)
               (dotimes (,x-var ,wv)
                 (pair-put-depth-texel ,at (+ ,x-var (* ,y-var ,wv)) ,tb ,vkf ,depth-val-form ,bv))))
           (progn (setf (vgx-depth-loads ,cv) (wrap 32 (+ (vgx-depth-loads ,cv) 1))) 1)
           0))))

(defmacro present-vkgfx-writeback-color-pixels ((ctx p i x-var y-var rgba-var) write-pixel-form)
  "Read back RGBA8 colour target slot I and run WRITE-PIXEL-FORM for each (X, Y, RGBA) -> nil."
  (let ((cv (gensym "CTX")) (pv (gensym "P")) (iv (gensym "I")) (im (gensym "IMG")) (wv (gensym "W")) (hv (gensym "H")))
    `(block vkgfx-wbc
       (let* ((,cv ,ctx) (,pv ,p) (,iv ,i) (,im (aref (pr-target-image ,pv) ,iv))
              (,wv (aref (pr-target-width ,pv) ,iv)) (,hv (aref (pr-target-height ,pv) ,iv)))
         (declare (type vkgfx ,cv) (type present ,pv) (type u32 ,iv ,im ,wv ,hv))
         (when (> (* 4 ,wv ,hv) (* 16 1024 1024)) (return-from vkgfx-wbc nil))
         (unless (= (present-read-image-wait ,pv ,im ,wv ,hv 4) 0) (return-from vkgfx-wbc nil))
         (setf (vgx-pending ,cv) 0 (vgx-writebacks ,cv) (wrap 32 (+ (vgx-writebacks ,cv) 1)))
         (dotimes (,y-var ,hv)
           (dotimes (,x-var ,wv)
             (let ((,rgba-var (host-vkp-get (* 4 (+ ,x-var (* ,y-var ,wv))) 4)))
               (declare (type u32 ,rgba-var))
               ,write-pixel-form))))
       nil)))

(defmacro present-vkgfx-writeback-depth-pixels ((ctx p i fmt-code bits x-var y-var val-var) write-depth-form)
  "Read back depth target slot I and run WRITE-DEPTH-FORM for each (X, Y, VAL) -> nil."
  (let ((cv (gensym "CTX")) (pv (gensym "P")) (iv (gensym "I")) (im (gensym "IMG")) (wv (gensym "W")) (hv (gensym "H"))
        (vkf (gensym "VKF")) (tb (gensym "TB")) (bv (gensym "BITS")))
    `(block vkgfx-wbd
       (let* ((,cv ,ctx) (,pv ,p) (,iv ,i) (,im (aref (pr-target-image ,pv) ,iv))
              (,wv (aref (pr-target-width ,pv) ,iv)) (,hv (aref (pr-target-height ,pv) ,iv))
              (,vkf (present-surface-vk-format ,fmt-code)) (,tb (pair-depth-texel ,vkf)) (,bv ,bits))
         (declare (type vkgfx ,cv) (type present ,pv) (type u32 ,iv ,im ,wv ,hv ,vkf ,tb ,bv))
         (when (> (* ,tb ,wv ,hv) (* 16 1024 1024)) (return-from vkgfx-wbd nil))
         (unless (= (present-read-image-wait ,pv ,im ,wv ,hv ,tb) 0) (return-from vkgfx-wbd nil))
         (setf (vgx-pending ,cv) 0 (vgx-depth-writebacks ,cv) (wrap 32 (+ (vgx-depth-writebacks ,cv) 1)))
         (dotimes (,y-var ,hv)
           (dotimes (,x-var ,wv)
             (let ((,val-var (pair-get-depth-texel (+ ,x-var (* ,y-var ,wv)) ,tb ,vkf ,bv)))
               (declare (type u32 ,val-var))
               ,write-depth-form))))
       nil)))

(defmacro present-vkgfx-sync-targets ((ctx pa bytes p-var i-var image-var target-bytes-form) writeback-form)
  "Write back dirty targets overlapping [PA, PA+BYTES) (or all when BYTES=0), mark stale, and flush pending draws."
  (let ((cv (gensym "CTX")) (pav (gensym "PA")) (bv (gensym "BYTES")) (st (gensym "ST")) (en (gensym "END")))
    `(block vkgfx-sync
       (let ((,cv ,ctx) (,pav ,pa) (,bv ,bytes) (,p-var *present*))
         (declare (type vkgfx ,cv) (type u32 ,pav ,bv) (type present ,p-var))
         (when (= (pr-open ,p-var) 0) (return-from vkgfx-sync nil))
         (dotimes (,i-var (pr-target-count ,p-var))
           (let* ((,image-var (aref (pr-target-image ,p-var) ,i-var))
                  (,st (wrap 32 (aref (pr-target-address ,p-var) ,i-var)))
                  (,en (+ ,st ,target-bytes-form)))
             (declare (type u32 ,image-var ,st) (type u64 ,en))
             (when (and (< ,image-var 2048) (/= ,image-var 0)
                        (or (= ,bv 0) (and (< ,pav ,en) (< ,st (+ ,pav ,bv)))))
               (when (= (aref (vgx-dirty ,cv) ,image-var) 1)
                 ,writeback-form
                 (setf (aref (vgx-dirty ,cv) ,image-var) 0))
               (unless (= ,bv 0) (setf (aref (vgx-stale ,cv) ,image-var) 1)))))
         (when (= (vgx-pending ,cv) 1)
           (present-flush ,p-var)
           (setf (vgx-pending ,cv) 0)))
       nil)))

(defmacro present-vkgfx-transfer-surface ((address code w h bytes stride layout at load-p x-var y-var) pixel-addr-form)
  "Copy a linear or tiled colour surface between guest memory and upload offset AT."
  (let ((av (gensym "ADDR")) (cv (gensym "CODE")) (wv (gensym "W")) (hv (gensym "H")) (bv (gensym "BYTES"))
        (sv (gensym "STRIDE")) (lv (gensym "LAY")) (atv (gensym "AT")) (sw (gensym "SWAP")) (ga (gensym "GA"))
        (ua (gensym "UA")) (n (gensym "N")))
    `(let* ((,av ,address) (,cv ,code) (,wv ,w) (,hv ,h) (,bv ,bytes) (,sv ,stride) (,lv ,layout) (,atv ,at)
            (,sw (vk-format-transform ,cv :color)))
       (declare (type u32 ,av ,cv ,wv ,hv ,bv ,sv ,lv ,atv ,sw))
       (dotimes (,y-var ,hv)
         (if (= ,lv 0)
             (let ((,ga (wrap 32 (+ ,av (* ,y-var ,sv)))) (,ua (+ ,atv (* ,y-var ,wv ,bv))) (,n (* ,wv ,bv)))
               (declare (type u32 ,ga ,ua ,n))
               ,(if load-p `(host-vkp-put-guest ,ua ,ga ,n ,sw) `(host-vkp-get-guest ,ga ,ua ,n ,sw)))
             (dotimes (,x-var ,wv)
               (let ((,ga ,pixel-addr-form) (,ua (+ ,atv (* 4 (+ ,x-var (* ,y-var ,wv))))))
                 (declare (type u32 ,ga ,ua))
                 ,(if load-p `(host-vkp-put-guest ,ua ,ga 4 ,sw) `(host-vkp-get-guest ,ga ,ua 4 ,sw)))))))))

(defun present-vkgfx-color-format-ok-p (code)
  "true when colour format CODE has a direct Vulkan host format matching guest byte size"
  (declare (type u32 code))
  (and (/= (vk-format-of code :color) 0) (/= (vk-format-transform code :color) 1)))

(defmacro present-vkgfx-decode-tex-levels
    ((ctx p image w h levels layers f-var k-var x-var y-var lw-var lh-var) texel-form)
  "Decode LEVELS x LAYERS RGBA8 texels into IMAGE (flipping rows when LAYERS=6) and transition to sampled -> 1 or 0."
  (let ((cv (gensym "CTX")) (pv (gensym "P")) (im (gensym "IMG")) (wv (gensym "W")) (hv (gensym "H"))
        (lv (gensym "LEVS")) (ly (gensym "LAYS")) (ok (gensym "OK")) (at (gensym "AT")) (flip (gensym "FLIP")))
    `(let ((,cv ,ctx) (,pv ,p) (,im ,image) (,wv ,w) (,hv ,h) (,lv ,levels) (,ly ,layers) (,ok 1))
       (declare (type vkgfx ,cv) (type present ,pv) (type u32 ,im ,wv ,hv ,lv ,ly ,ok))
       (let ((,flip (if (= ,ly 6) 1 0)))
         (declare (type u32 ,flip))
         (dotimes (,f-var ,ly)
           (dotimes (,k-var ,lv)
             (let ((,lw-var (ash ,wv (- ,k-var))) (,lh-var (ash ,hv (- ,k-var))))
               (declare (type u32 ,lw-var ,lh-var))
               (if (present-with-image-upload (,pv ,at ,im ,k-var ,f-var ,lw-var ,lh-var (* 4 ,lw-var ,lh-var))
                     (dotimes (,y-var ,lh-var)
                       (dotimes (,x-var ,lw-var)
                         (host-vkp-put32 (+ ,at (* 4 (+ ,x-var (* (if (= ,flip 1) (- ,lh-var 1 ,y-var) ,y-var) ,lw-var))))
                                         ,texel-form))))
                   (setf (vgx-tex-decoded ,cv) (wrap 32 (+ (vgx-tex-decoded ,cv) 1)))
                   (setq ,ok 0))))))
       (host-vkp-image-use ,im 1)
       ,ok)))

(defmacro present-vkgfx-prepare-env-textures ((ctx p g nunits u-var) levels-form tex-image-form)
  "Prepare NUNITS sampled texture units (RTT or decoded 2D/cube RGBA8) into CTX's pair-cache -> ready mask."
  (let ((cv (gensym "CTX")) (pv (gensym "P")) (gv (gensym "G")) (pc (gensym "PC")) (tgt (gensym "TGT")) (im (gensym "IMG")))
    `(let* ((,cv ,ctx) (,pv ,p) (,gv ,g) (,pc (vgx-pc ,cv)))
       (declare (type vkgfx ,cv) (type present ,pv) (type gfx ,gv) (type pair-cache ,pc))
       (dotimes (,u-var ,nunits)
         (setf (aref (pc-layouts ,pc) ,u-var) (vk-value VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL))
         (if (= (gfx-ref ,gv texture ,u-var enable) 0)
             (setf (aref (pc-views ,pc) ,u-var) (pair-dummy ,pc ,pv 0))
             (let ((,tgt (present-color-target-image ,pv (gfx-ref ,gv texture ,u-var address))))
               (declare (type u32 ,tgt))
               (if (/= ,tgt 0)
                   (progn (present-sample-image ,pv ,tgt)
                          (setf (aref (pc-views ,pc) ,u-var) (pair-view ,pc ,pv ,tgt 1 0)))
                   (let ((,im ,tex-image-form))
                     (declare (type u32 ,im))
                     (setf (aref (pc-views ,pc) ,u-var)
                           (if (= ,im 0) (pair-dummy ,pc ,pv 0)
                               (pair-view ,pc ,pv ,im ,levels-form
                                          (if (and (= ,u-var 0) (= (gfx-ref ,gv texture ,u-var kind) (gfx-code texture-kind cube))) 1 0))))))))
         (setf (aref (pc-samplers ,pc) ,u-var) (pair-sampler ,pc ,pv ,gv ,u-var)))
       (pair-ready-mask ,pc ,nunits))))

(defmacro present-vkgfx-draw-vb
    ((ctx g p-var pg-var
      &key (vp-limit 32768.0) (vp-flip nil)
           pre-pass-form vs-handle fs-handle (mod-skip 1) (vp-skip 6)
           prepare-textures stage-data (data-skip 2)
           vertex-offset-form (vertex-skip 3)
           index-bytes-form index-addr-form index-u32-p (index-skip 7) (pass-skip 4) (pipe-skip 5) (desc-skip 8)
           (want-read-form 0) clear-form
           vertex-input-form patch-pipeline
           (color-view-form 0) (read-barrier-p nil)
           vp-x vp-y vp-w vp-h vp-min-d vp-max-d sc-x sc-y sc-w sc-h
           (blend-r 0.0) (blend-g 0.0) (blend-b 0.0) (blend-a 0.0)
           (use-pair-vbs nil) count-form (instances-form 1) on-drawn))
  "Execute one guest-agnostic vertex-buffer/indexed core:gfx draw on Vulkan through CTX -> nil."
  (let* ((cv (gensym "CTX")) (gv (gensym "G")) (a (gensym "A")) (cb (gensym "CB")) (pc (gensym "PC"))
         (vs (gensym "VS")) (fs (gensym "FS")) (tex (gensym "TEX")) (voff (gensym "VOFF"))
         (ibytes (gensym "IB")) (iat (gensym "IAT")) (open (gensym "OPEN")) (rd (gensym "RD"))
         (skip (lambda (code) `(return-from vkgfx-dvb (present-vkgfx-skip ,cv ,p-var ,code)))))
    `(block vkgfx-dvb
       (let ((,cv ,ctx) (,p-var *present*))
         (declare (type vkgfx ,cv) (type present ,p-var))
         (when (= (pr-open ,p-var) 0) (return-from vkgfx-dvb nil))
         (present-frame ,p-var)
         (let* ((,gv ,g) (,pg-var *present-gfx*) (,a *present-arena*) (,cb (pr-cb ,p-var)) (,pc (vgx-pc ,cv)))
           (declare (type gfx ,gv ,pg-var) (type pair-cache ,pc))
           ,@(when pre-pass-form `(,pre-pass-form))
           (unless (present-valid-viewport-p ,gv ,vp-limit ,(if vp-flip 1 0)) ,(funcall skip vp-skip))
           (let ((,vs ,vs-handle) (,fs ,fs-handle))
             (declare (type u64 ,vs ,fs))
             (when (or (= ,vs 0) (= ,fs 0)) ,(funcall skip mod-skip))
             (let ((,tex ,(or prepare-textures 0)) (,voff 0)
                   ,@(when index-bytes-form `((,ibytes 0) (,iat 0))))
               (declare (type u32 ,tex ,voff ,@(when index-bytes-form `(,ibytes ,iat))))
               ,@(when stage-data `((when (= ,stage-data 0) ,(funcall skip data-skip))))
               ,@(when vertex-offset-form
                   `((setq ,voff ,vertex-offset-form)
                     (when (= ,voff #xFFFFFFFF) ,(funcall skip vertex-skip))))
               ,@(when index-bytes-form
                   `((setq ,ibytes ,index-bytes-form ,iat (present-upload-block ,p-var ,ibytes))
                     (when (= ,iat #xFFFFFFFF) ,(funcall skip index-skip))
                     (host-vkp-put-guest ,iat ,index-addr-form ,ibytes 0)))
               (let ((,rd ,want-read-form))
                 (declare (type u32 ,rd))
                 (setf (pr-want-read ,p-var) ,rd)
                 (let ((,open (present-pass ,p-var ,gv)))
                   (declare (type u32 ,open))
                   (setf (pr-want-read ,p-var) 0)
                   (when (= ,open 0) ,(funcall skip pass-skip)))
                 ,@(when clear-form `(,clear-form))
                 (present-prepare-pipeline-gfx ,p-var ,pg-var ,gv ,vs ,fs)
                 ,@(when vertex-input-form `((when (= ,vertex-input-form 1) ,(funcall skip vertex-skip))))
                 ,@(when patch-pipeline `(,patch-pipeline))
                 (when (= (present-use-pipeline ,p-var ,a ,cb ,pg-var) 0) ,(funcall skip pipe-skip))
                 (when (= (pair-bind-textures ,pc ,p-var ,tex ,color-view-form) 0) ,(funcall skip desc-skip))
                 ,@(when read-barrier-p `((when (= ,rd 1) (host-vkp-read-barrier ,cb))))
                 (present-emit-dynamic-state
                  ,p-var ,a ,cb ,vp-x ,vp-y ,vp-w ,vp-h ,vp-min-d ,vp-max-d ,sc-x ,sc-y ,sc-w ,sc-h
                  (gfx-ref ,pg-var depth test) (gfx-ref ,pg-var depth write) (gfx-ref ,gv depth compare)
                  (gfx-ref ,gv raster cull-mode) (gfx-ref ,gv raster front-face)
                  (gfx-ref ,gv stencil-face 0 reference) (gfx-ref ,gv stencil-face 1 reference) 0
                  ,blend-r ,blend-g ,blend-b ,blend-a)
                 ,@(if use-pair-vbs
                       `((pair-bind-upload-vbs ,pc ,p-var))
                       `((present-emit-upload-vb ,p-var 0 ,voff)))
                 ,@(if index-bytes-form
                       `((vk-emit-index-buffer ,a ,cb (present-upload-buffer-of ,p-var ,iat) (present-upload-local ,p-var ,iat)
                                               (if ,index-u32-p (gfx-code index-type uint32) (gfx-code index-type uint16)))
                         (vk-emit-draw-indexed ,a ,cb ,count-form ,instances-form 0 0 0))
                       `((vk-emit-draw ,a ,cb ,count-form ,instances-form 0 0)))
                 (vka-reset ,a)
                 (setf (vgx-draws ,cv) (+ (vgx-draws ,cv) 1) (pr-draws ,p-var) (+ (pr-draws ,p-var) 1))
                 ,@(when on-drawn `(,on-drawn)))))))
       nil)))

(defun present-vkgfx-upload-tex-linear (p code base pitch cols rows gbytes image level layer w h)
  "upload a linear texture level (CODE, COLS x ROWS blocks, PITCH bytes/row) into IMAGE -> 0 ok, 1 full"
  (declare (type present p) (type u32 code base pitch cols rows gbytes image level layer w h))
  (let* ((hbytes (vk-format-host-bytes code :texture))
         (at (logand (+ (pr-upload p) 255) (lognot 255)))
         (out-bytes (* cols rows hbytes)))
    (declare (type u32 hbytes at out-bytes))
    (when (> (+ at out-bytes) (pr-upload-size p)) (return-from present-vkgfx-upload-tex-linear 1))
    (if (and (= pitch (* cols gbytes)) (= (vk-format-transform code :texture) 0))
        (host-vkp-put-guest at base (* pitch rows) 0)
        (dotimes (y rows)
          (present-vk-convert-le :texture code (wrap 32 (+ base (* y pitch))) (+ at (* y cols hbytes)) cols gbytes hbytes)))
    (setf (pr-upload p) (+ at out-bytes))
    (host-vkp-texture-copy image level layer w h 1 at)
    0))

(defun present-vkgfx-upload-tex-paletted (p ctx pipe base pal-addr entries pcols prows mode pitch w h image level layer min-log2)
  "upload and detile a 4/8-bit paletted texture level via PIPE into IMAGE -> 0 ok, 1 full, 2 fail"
  (declare (type present p) (type vkgfx ctx) (type u64 pipe)
           (type u32 base pal-addr entries pcols prows mode pitch w h image level layer min-log2))
  (let* ((at (logand (+ (pr-upload p) 255) (lognot 255)))
         (p4 (= entries 16))
         (src-bytes (if (= mode 2) (* pitch h) (if p4 (floor (+ (* pcols prows) 1) 2) (* pcols prows))))
         (src 16) (pal (+ src (* 4 (floor (+ src-bytes 15) 16)))) (dst (+ pal entries)) (end (+ dst (* w h))))
    (declare (type u32 at src-bytes src pal dst end))
    (unless (detile-block-room-p p at (* 4 end)) (return-from present-vkgfx-upload-tex-paletted 1))
    (host-vkp-put-guest (+ at (* 4 src)) base src-bytes 0)
    (host-vkp-put-guest (+ at (* 4 pal)) pal-addr (* 4 entries) 0)
    (let ((r (detile-dispatch-to-image p pipe at (* w h) src dst w h mode 0 pal (if p4 2 1)
                                       (if (= mode 2) (if p4 (* 2 pitch) pitch) w) min-log2 (floor (+ w 31) 32)
                                       end image level layer w h)))
      (when (= r 0) (setf (vgx-tex-dispatches ctx) (+ (vgx-tex-dispatches ctx) 1)))
      r)))

(defun present-vkgfx-upload-tex-detile (p ctx pipe code base gbytes pcols prows cols rows mode w h image level layer min-log2)
  "convert and detile a tiled/swizzled texture level via PIPE into IMAGE -> 0 ok, 1 full, 2 fail"
  (declare (type present p) (type vkgfx ctx) (type u64 pipe)
           (type u32 code base gbytes pcols prows cols rows mode w h image level layer min-log2))
  (let* ((hbytes (vk-format-host-bytes code :texture)) (eshift 0)
         (at (logand (+ (pr-upload p) 255) (lognot 255)))
         (out-bytes (* cols rows hbytes)))
    (declare (type u32 hbytes eshift at out-bytes))
    (loop while (> (ash 1 eshift) 0) do (when (= (ash 1 eshift) hbytes) (return)) (setq eshift (+ eshift 1)) (when (>= eshift 8) (return-from present-vkgfx-upload-tex-detile 2)))
    (let* ((src 16) (src-words (floor (+ (* pcols prows hbytes) 15) 16)) (dst (+ src (* 4 src-words)))
           (out-words (floor (+ out-bytes 3) 4)) (end (+ dst (* 4 (floor (+ out-words 3) 4)))))
      (declare (type u32 src src-words dst out-words end))
      (unless (detile-block-room-p p at (* 4 end)) (return-from present-vkgfx-upload-tex-detile 1))
      (present-vk-convert-le :texture code base (+ at (* 4 src)) (* pcols prows) gbytes hbytes)
      (let ((r (detile-dispatch-to-image p pipe at out-words src dst cols rows mode eshift 0 0 cols min-log2
                                         (floor (+ cols 31) 32) end image level layer w h)))
        (when (= r 0) (setf (vgx-tex-dispatches ctx) (+ (vgx-tex-dispatches ctx) 1)))
        r))))

(defun present-vkgfx-pass-color-view (p)
  "Vulkan VkImageView of P's current render pass colour target 0"
  (declare (type present p))
  (host-vkp-image-view (aref (pr-pass-color p) 0)))

(defun present-vkgfx-tex-finish-upload (ctx image)
  "transition IMAGE to sampled layout and increment CTX's pair-cache upload counter"
  (declare (type vkgfx ctx) (type u32 image))
  (host-vkp-image-use image 1)
  (let ((c (vgx-pc ctx))) (setf (pc-tex-uploads c) (+ (pc-tex-uploads c) 1)))
  nil)

(defmacro present-vkgfx-ensure-cube-tex
    ((ctx p g u addr key hash-bytes image-var &key (clut-addr 0) (clut-bytes 0)) upload-form)
  "Ensure 2D or cube texture unit U in CTX's pair-cache using UPLOAD-FORM (returns 0 ok, 1 full, 2 unsupported) -> slot+1 or 0."
  (let ((cv (gensym "CTX")) (pv (gensym "P")) (gv (gensym "G")) (uv (gensym "U")) (pc (gensym "PC"))
        (av (gensym "ADDR")) (kv (gensym "KEY")) (hb (gensym "HB")) (ca (gensym "CA"))
        (vk (gensym "VK")) (cube (gensym "CUBE")) (fl (gensym "FL")) (sl (gensym "SLOT"))
        (h (gensym "H")) (r (gensym "R")))
    `(block vkgfx-ctex
       (let* ((,cv ,ctx) (,pv ,p) (,gv ,g) (,uv ,u) (,pc (vgx-pc ,cv)) (,av ,addr) (,kv ,key)
              (,hb ,hash-bytes) (,ca ,clut-addr) (,vk 0) (,cube nil) (,fl 0))
         (declare (type vkgfx ,cv) (type present ,pv) (type gfx ,gv) (type u8 ,uv) (type pair-cache ,pc)
                  (type u32 ,av ,hb ,ca ,vk ,fl) (type u64 ,kv))
         (pair-texture-ensure
           (,pc ,pv ,av ,kv (+ (pr-frames ,pv) 1) ,image-var ,sl
            :return-slot t :vkfmt ,vk :w (gfx-ref ,gv texture ,uv width) :h (gfx-ref ,gv texture ,uv height)
            :layers (if ,cube 6 1) :levels (gfx-ref ,gv texture ,uv levels) :flags ,fl
            :hash-form (let ((,h (present-vk-mem-hash ,av ,hb)))
                         (declare (type u64 ,h))
                         (if (= ,ca 0) ,h (present-mix ,h (host-mem-hash ,ca ,clut-bytes))))
            :on-hit (setf (pc-tex-hits ,pc) (+ (pc-tex-hits ,pc) 1))
            :on-upload-hit (progn (present-end-pass ,pv)
                                  (unless (= ,upload-form 0)
                                    (setf (aref (pc-tex-hash ,pc) ,sl) 0 (pc-tex-full ,pc) (+ (pc-tex-full ,pc) 1))))
            :on-upload-new (progn (present-end-pass ,pv)
                                  (let ((,r ,upload-form))
                                    (declare (type u32 ,r))
                                    (cond ((= ,r 1) (setf (aref (pc-tex-hash ,pc) ,sl) 0 (pc-tex-full ,pc) (+ (pc-tex-full ,pc) 1)))
                                          ((= ,r 2) (setf (aref (pc-tex-address ,pc) ,sl) 0 (aref (pc-tex-key ,pc) ,sl) 0)
                                           (return-from vkgfx-ctex 0))))))
           (setq ,vk (vk-format-of (gfx-ref ,gv texture ,uv format) :texture)
                 ,cube (= (gfx-ref ,gv texture ,uv kind) (gfx-code texture-kind cube))
                 ,fl (logior (if ,cube 1 0) (if (= (vk-srgb-format ,vk) 0) 0 4)))
           (when (= ,vk 0) (return-from vkgfx-ctex 0)))))))

(defmacro present-vkgfx-prepare-masked-textures ((ctx p g mask nunits u-var &key (color-only-rtt nil) (allow-cube nil))
                                                 derive-form tex-image-form)
  "Prepare every unit U in MASK (< NUNITS) into CTX's pair-cache -> MASK."
  (let ((cv (gensym "CTX")) (pv (gensym "P")) (gv (gensym "G")) (mv (gensym "MASK")))
    `(let ((,cv ,ctx) (,pv ,p) (,gv ,g) (,mv ,mask))
       (declare (type vkgfx ,cv) (type present ,pv) (type gfx ,gv) (type u32 ,mv))
       (dotimes (,u-var ,nunits ,mv)
         (when (logbitp ,u-var ,mv)
           ,derive-form
           (pair-prepare-sampled-unit ((vgx-pc ,cv) ,pv ,gv ,u-var nil (= (gfx-ref ,gv texture ,u-var enable) 1)
                                       :color-only-rtt ,color-only-rtt :allow-cube ,allow-cube)
             ,tex-image-form))))))
