;;;; vulkan.lisp - Guest Vulkan 1.3 (libvulkan.so) HLE forwarding to the host presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Exposes Vulkan 1.3 core + Android WSI entry points (vkGetInstanceProcAddr,
;;;; vkGetDeviceProcAddr, instance/physical-device/device/queue/surface/swapchain/memory/
;;;; buffer/image/view/shader-module/renderpass/framebuffer/pipeline/sync/command-buffer/
;;;; submit/present) via guest AArch64 trap stubs at +vk-thunk-base+ (hook IDs 128..207).
;;;; Submitted render passes (clears and vertex-buffer / procedural draws) rasterize into
;;;; tracked swapchain/framebuffer RGBA8888 backing buffers and forward vkQueuePresentKHR
;;;; straight to ANDROID-FRAME -> xspe's host presenter (present:present-picture on vk/sw).

(in-package :os.android)

(defconstant +vk-api-version-1-3+ #x00403000) ; VK_MAKE_API_VERSION(0, 1, 3, 0)
(defconstant +vk-success+         0)
(defconstant +vk-error-oom+       #xFFFFFFFFFFFFFFFE) ; -2
(defconstant +vk-error-init+      #xFFFFFFFFFFFFFFFD) ; -3
(defconstant +vk-error-format+    #xFFFFFFFFFFFFFFF5) ; -11

(defconstant +vk-hook-base+       128)
(defconstant +vk-thunk-count+     80) ; hook IDs 128..207

;; Vulkan 1.3 hook IDs (128..194)
(defconstant +vk-enum-inst-ver+          128)
(defconstant +vk-get-inst-proc+          129)
(defconstant +vk-get-dev-proc+           130)
(defconstant +vk-create-instance+        131)
(defconstant +vk-destroy-instance+       132)
(defconstant +vk-enum-phys-devs+         133)
(defconstant +vk-get-phys-props+         134)
(defconstant +vk-get-phys-mem-props+     135)
(defconstant +vk-get-phys-qf-props+      136)
(defconstant +vk-create-device+          137)
(defconstant +vk-destroy-device+         138)
(defconstant +vk-get-device-queue+       139)
(defconstant +vk-device-wait-idle+       140)
(defconstant +vk-queue-wait-idle+        141)
(defconstant +vk-create-android-surface+ 142)
(defconstant +vk-destroy-surface+        143)
(defconstant +vk-create-swapchain+       144)
(defconstant +vk-destroy-swapchain+      145)
(defconstant +vk-get-swapchain-images+   146)
(defconstant +vk-acquire-next-image+     147)
(defconstant +vk-create-buffer+          148)
(defconstant +vk-destroy-buffer+         149)
(defconstant +vk-get-buf-mem-req+        150)
(defconstant +vk-bind-buf-mem+           151)
(defconstant +vk-create-image+           152)
(defconstant +vk-destroy-image+          153)
(defconstant +vk-get-img-mem-req+        154)
(defconstant +vk-bind-img-mem+           155)
(defconstant +vk-alloc-memory+           156)
(defconstant +vk-free-memory+            157)
(defconstant +vk-map-memory+             158)
(defconstant +vk-unmap-memory+           159)
(defconstant +vk-create-image-view+      160)
(defconstant +vk-destroy-image-view+     161)
(defconstant +vk-create-shader-mod+      162)
(defconstant +vk-destroy-shader-mod+     163)
(defconstant +vk-create-render-pass+     164)
(defconstant +vk-destroy-render-pass+    165)
(defconstant +vk-create-framebuffer+     166)
(defconstant +vk-destroy-framebuffer+    167)
(defconstant +vk-create-pipe-layout+     168)
(defconstant +vk-destroy-pipe-layout+    169)
(defconstant +vk-create-gfx-pipes+       170)
(defconstant +vk-destroy-pipeline+       171)
(defconstant +vk-create-fence+           172)
(defconstant +vk-destroy-fence+          173)
(defconstant +vk-wait-for-fences+        174)
(defconstant +vk-reset-fences+           175)
(defconstant +vk-create-semaphore+       176)
(defconstant +vk-destroy-semaphore+      177)
(defconstant +vk-create-cmd-pool+        178)
(defconstant +vk-destroy-cmd-pool+       179)
(defconstant +vk-alloc-cmd-bufs+         180)
(defconstant +vk-free-cmd-bufs+          181)
(defconstant +vk-begin-cmd-buf+          182)
(defconstant +vk-end-cmd-buf+            183)
(defconstant +vk-reset-cmd-buf+          184)
(defconstant +vk-cmd-begin-rp+           185)
(defconstant +vk-cmd-end-rp+             186)
(defconstant +vk-cmd-clear-color+        187)
(defconstant +vk-cmd-bind-pipe+          188)
(defconstant +vk-cmd-set-viewport+       189)
(defconstant +vk-cmd-set-scissor+        190)
(defconstant +vk-cmd-bind-vb+            191)
(defconstant +vk-cmd-draw+               192)
(defconstant +vk-queue-submit+           193)
(defconstant +vk-queue-present+          194)
(defconstant +vk-hook-max+               195)

;; Object pool bounds (0 = invalid/unused; 1-based handles)
(defconstant +vk-max-objs+   64)
(defconstant +vk-max-cbs+    16)
(defconstant +vk-max-cmds+   512) ; 32 commands per CB * 16 CBs

;; Recorded command opcodes
(defconstant +vcmd-none+     0)
(defconstant +vcmd-begin-rp+ 1)
(defconstant +vcmd-clear+    2)
(defconstant +vcmd-bind-vb+  3)
(defconstant +vcmd-draw+     4)
(defconstant +vcmd-end-rp+   5)

(declaim (type u32 *vk-next-handle* *vk-shader-count* *vk-submit-count* *vk-draw-count*)
         (type u64 *vk-calls*)
         ;; Swapchains (1..16)
         (type (simple-array (unsigned-byte 8) (16)) *vk-sc-used* *vk-sc-nimgs* *vk-sc-next*)
         (type (simple-array (unsigned-byte 32) (16)) *vk-sc-w* *vk-sc-h* *vk-sc-fmt* *vk-sc-img0* *vk-sc-img1*)
         ;; Images (1..64)
         (type (simple-array (unsigned-byte 8) (64)) *vk-img-used*)
         (type (simple-array (unsigned-byte 32) (64)) *vk-img-w* *vk-img-h* *vk-img-fmt*)
         (type (simple-array (unsigned-byte 64) (64)) *vk-img-va*)
         ;; ImageViews (1..64) -> image handle
         (type (simple-array (unsigned-byte 32) (64)) *vk-view-img*)
         ;; Framebuffers (1..64) -> image handle + w/h
         (type (simple-array (unsigned-byte 32) (64)) *vk-fb-img* *vk-fb-w* *vk-fb-h*)
         ;; DeviceMemory (1..64) -> guest VA + size
         (type (simple-array (unsigned-byte 64) (64)) *vk-mem-va* *vk-mem-sz*)
         ;; Buffers (1..64) -> size + bound VA
         (type (simple-array (unsigned-byte 64) (64)) *vk-buf-sz* *vk-buf-va*)
         ;; Command buffers (1..16) -> command count + tape (32 ops per CB)
         (type (simple-array (unsigned-byte 32) (16)) *vk-cb-count*)
         (type (simple-array (unsigned-byte 8) (512)) *vk-cmd-op*)
         (type (simple-array (unsigned-byte 64) (512)) *vk-cmd-a0* *vk-cmd-a1* *vk-cmd-a2* *vk-cmd-a3*))

(defparameter *vk-next-handle* 100)
(defparameter *vk-shader-count* 0)
(defparameter *vk-submit-count* 0)
(defparameter *vk-draw-count* 0)
(defparameter *vk-calls* 0)

(defparameter *vk-sc-used* (make-array 16 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *vk-sc-nimgs* (make-array 16 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *vk-sc-next* (make-array 16 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *vk-sc-w* (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *vk-sc-h* (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *vk-sc-fmt* (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *vk-sc-img0* (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *vk-sc-img1* (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0))

(defparameter *vk-img-used* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *vk-img-w* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *vk-img-h* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *vk-img-fmt* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *vk-img-va* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))

(defparameter *vk-view-img* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *vk-fb-img* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *vk-fb-w* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *vk-fb-h* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))

(defparameter *vk-mem-va* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *vk-mem-sz* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *vk-buf-sz* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *vk-buf-va* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))

(defparameter *vk-cb-count* (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *vk-cmd-op* (make-array 512 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *vk-cmd-a0* (make-array 512 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *vk-cmd-a1* (make-array 512 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *vk-cmd-a2* (make-array 512 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *vk-cmd-a3* (make-array 512 :element-type '(unsigned-byte 64) :initial-element 0))

(defun vk-thunk-addr (hook-id)
  "Guest VA of the 8-byte trap+return thunk stub for Vulkan HOOK-ID (128..207)."
  (declare (type u32 hook-id))
  (+ +vk-thunk-base+ (* (- hook-id +vk-hook-base+) 8)))

(defun vk-reset ()
  "Reset all guest Vulkan 1.3 object pools, command buffers and telemetry counters."
  (setq *vk-next-handle* 100
        *vk-shader-count* 0
        *vk-submit-count* 0
        *vk-draw-count* 0
        *vk-calls* 0)
  (dotimes (i 16)
    (setf (aref *vk-sc-used* i) 0 (aref *vk-sc-nimgs* i) 0 (aref *vk-sc-next* i) 0
          (aref *vk-sc-w* i) 0 (aref *vk-sc-h* i) 0 (aref *vk-sc-fmt* i) 0
          (aref *vk-sc-img0* i) 0 (aref *vk-sc-img1* i) 0
          (aref *vk-cb-count* i) 0))
  (dotimes (i 64)
    (setf (aref *vk-img-used* i) 0 (aref *vk-img-w* i) 0 (aref *vk-img-h* i) 0
          (aref *vk-img-fmt* i) 0 (aref *vk-img-va* i) 0
          (aref *vk-view-img* i) 0 (aref *vk-fb-img* i) 0 (aref *vk-fb-w* i) 0 (aref *vk-fb-h* i) 0
          (aref *vk-mem-va* i) 0 (aref *vk-mem-sz* i) 0
          (aref *vk-buf-sz* i) 0 (aref *vk-buf-va* i) 0))
  (dotimes (i +vk-max-cmds+)
    (setf (aref *vk-cmd-op* i) 0 (aref *vk-cmd-a0* i) 0 (aref *vk-cmd-a1* i) 0
          (aref *vk-cmd-a2* i) 0 (aref *vk-cmd-a3* i) 0))
  nil)

(defmacro define-vk-lookup ()
  `(defun vk-lookup-name (va)
     "Map a NUL-terminated Vulkan symbol name at guest VA to its hook ID (128..194), or 0."
     (declare (type u64 va))
     (when (= va 0) (return-from vk-lookup-name 0))
     (case (wmem-fnv32-cstr va)
       (,(bionic-fnv32-string "vkEnumerateInstanceVersion") +vk-enum-inst-ver+)
       (,(bionic-fnv32-string "vkGetInstanceProcAddr") +vk-get-inst-proc+)
       (,(bionic-fnv32-string "vkGetDeviceProcAddr") +vk-get-dev-proc+)
       (,(bionic-fnv32-string "vkCreateInstance") +vk-create-instance+)
       (,(bionic-fnv32-string "vkDestroyInstance") +vk-destroy-instance+)
       (,(bionic-fnv32-string "vkEnumeratePhysicalDevices") +vk-enum-phys-devs+)
       (,(bionic-fnv32-string "vkGetPhysicalDeviceProperties") +vk-get-phys-props+)
       (,(bionic-fnv32-string "vkGetPhysicalDeviceMemoryProperties") +vk-get-phys-mem-props+)
       (,(bionic-fnv32-string "vkGetPhysicalDeviceQueueFamilyProperties") +vk-get-phys-qf-props+)
       (,(bionic-fnv32-string "vkCreateDevice") +vk-create-device+)
       (,(bionic-fnv32-string "vkDestroyDevice") +vk-destroy-device+)
       (,(bionic-fnv32-string "vkGetDeviceQueue") +vk-get-device-queue+)
       (,(bionic-fnv32-string "vkDeviceWaitIdle") +vk-device-wait-idle+)
       (,(bionic-fnv32-string "vkQueueWaitIdle") +vk-queue-wait-idle+)
       (,(bionic-fnv32-string "vkCreateAndroidSurfaceKHR") +vk-create-android-surface+)
       (,(bionic-fnv32-string "vkDestroySurfaceKHR") +vk-destroy-surface+)
       (,(bionic-fnv32-string "vkCreateSwapchainKHR") +vk-create-swapchain+)
       (,(bionic-fnv32-string "vkDestroySwapchainKHR") +vk-destroy-swapchain+)
       (,(bionic-fnv32-string "vkGetSwapchainImagesKHR") +vk-get-swapchain-images+)
       (,(bionic-fnv32-string "vkAcquireNextImageKHR") +vk-acquire-next-image+)
       (,(bionic-fnv32-string "vkCreateBuffer") +vk-create-buffer+)
       (,(bionic-fnv32-string "vkDestroyBuffer") +vk-destroy-buffer+)
       (,(bionic-fnv32-string "vkGetBufferMemoryRequirements") +vk-get-buf-mem-req+)
       (,(bionic-fnv32-string "vkBindBufferMemory") +vk-bind-buf-mem+)
       (,(bionic-fnv32-string "vkCreateImage") +vk-create-image+)
       (,(bionic-fnv32-string "vkDestroyImage") +vk-destroy-image+)
       (,(bionic-fnv32-string "vkGetImageMemoryRequirements") +vk-get-img-mem-req+)
       (,(bionic-fnv32-string "vkBindImageMemory") +vk-bind-img-mem+)
       (,(bionic-fnv32-string "vkAllocateMemory") +vk-alloc-memory+)
       (,(bionic-fnv32-string "vkFreeMemory") +vk-free-memory+)
       (,(bionic-fnv32-string "vkMapMemory") +vk-map-memory+)
       (,(bionic-fnv32-string "vkUnmapMemory") +vk-unmap-memory+)
       (,(bionic-fnv32-string "vkCreateImageView") +vk-create-image-view+)
       (,(bionic-fnv32-string "vkDestroyImageView") +vk-destroy-image-view+)
       (,(bionic-fnv32-string "vkCreateShaderModule") +vk-create-shader-mod+)
       (,(bionic-fnv32-string "vkDestroyShaderModule") +vk-destroy-shader-mod+)
       (,(bionic-fnv32-string "vkCreateRenderPass") +vk-create-render-pass+)
       (,(bionic-fnv32-string "vkDestroyRenderPass") +vk-destroy-render-pass+)
       (,(bionic-fnv32-string "vkCreateFramebuffer") +vk-create-framebuffer+)
       (,(bionic-fnv32-string "vkDestroyFramebuffer") +vk-destroy-framebuffer+)
       (,(bionic-fnv32-string "vkCreatePipelineLayout") +vk-create-pipe-layout+)
       (,(bionic-fnv32-string "vkDestroyPipelineLayout") +vk-destroy-pipe-layout+)
       (,(bionic-fnv32-string "vkCreateGraphicsPipelines") +vk-create-gfx-pipes+)
       (,(bionic-fnv32-string "vkDestroyPipeline") +vk-destroy-pipeline+)
       (,(bionic-fnv32-string "vkCreateFence") +vk-create-fence+)
       (,(bionic-fnv32-string "vkDestroyFence") +vk-destroy-fence+)
       (,(bionic-fnv32-string "vkWaitForFences") +vk-wait-for-fences+)
       (,(bionic-fnv32-string "vkResetFences") +vk-reset-fences+)
       (,(bionic-fnv32-string "vkCreateSemaphore") +vk-create-semaphore+)
       (,(bionic-fnv32-string "vkDestroySemaphore") +vk-destroy-semaphore+)
       (,(bionic-fnv32-string "vkCreateCommandPool") +vk-create-cmd-pool+)
       (,(bionic-fnv32-string "vkDestroyCommandPool") +vk-destroy-cmd-pool+)
       (,(bionic-fnv32-string "vkAllocateCommandBuffers") +vk-alloc-cmd-bufs+)
       (,(bionic-fnv32-string "vkFreeCommandBuffers") +vk-free-cmd-bufs+)
       (,(bionic-fnv32-string "vkBeginCommandBuffer") +vk-begin-cmd-buf+)
       (,(bionic-fnv32-string "vkEndCommandBuffer") +vk-end-cmd-buf+)
       (,(bionic-fnv32-string "vkResetCommandBuffer") +vk-reset-cmd-buf+)
       (,(bionic-fnv32-string "vkCmdBeginRenderPass") +vk-cmd-begin-rp+)
       (,(bionic-fnv32-string "vkCmdEndRenderPass") +vk-cmd-end-rp+)
       (,(bionic-fnv32-string "vkCmdClearColorImage") +vk-cmd-clear-color+)
       (,(bionic-fnv32-string "vkCmdBindPipeline") +vk-cmd-bind-pipe+)
       (,(bionic-fnv32-string "vkCmdSetViewport") +vk-cmd-set-viewport+)
       (,(bionic-fnv32-string "vkCmdSetScissor") +vk-cmd-set-scissor+)
       (,(bionic-fnv32-string "vkCmdBindVertexBuffers") +vk-cmd-bind-vb+)
       (,(bionic-fnv32-string "vkCmdDraw") +vk-cmd-draw+)
       (,(bionic-fnv32-string "vkQueueSubmit") +vk-queue-submit+)
       (,(bionic-fnv32-string "vkQueuePresentKHR") +vk-queue-present+)
       (t 0))))
(define-vk-lookup)

;;; ---- Pure-integer IEEE-754 f32 helpers & RGBA8888 clear/triangle rasterizer --------------

(defun vk-f32-to-u8 (bits)
  "Convert IEEE-754 binary32 in [0.0, 1.0] to u8 [0..255]."
  (declare (type u32 bits))
  (let ((sign (ash bits -31))
        (exp (ldb (byte 8 23) bits))
        (frac (logand bits #x7FFFFF)))
    (declare (type u32 sign exp frac))
    (cond ((/= sign 0) 0)
          ((< exp 119) 0)
          ((>= exp 127) 255)
          (t
           (let* ((mant (logior #x800000 frac))
                  (sh (- 150 exp)))
             (declare (type u64 mant) (type u32 sh))
             (wrap 8 (min 255 (ash (+ (* mant 255) (ash 1 (- sh 1))) (- sh)))))))))

(defun vk-f32-to-fix16 (bits)
  "Convert IEEE-754 binary32 to signed 16.16 fixed-point s64."
  (declare (type u32 bits))
  (let ((sign (ash bits -31))
        (exp (ldb (byte 8 23) bits))
        (frac (logand bits #x7FFFFF)))
    (declare (type u32 sign exp frac))
    (when (< exp 103) (return-from vk-f32-to-fix16 0))
    (let* ((mant (logior #x800000 frac))
           (mag (if (>= exp 134)
                    (ash mant (min (- exp 134) 20))
                    (ash mant (- exp 134)))))
      (declare (type s64 mant mag))
      (if (/= sign 0) (- mag) mag))))

(defun vk-pack-rgba (clear-va)
  "Read 4 IEEE-754 f32 RGBA floats at CLEAR-VA -> packed little-endian RGBA8888 u32."
  (declare (type u64 clear-va))
  (let ((r (vk-f32-to-u8 (wmem-read 32 clear-va)))
        (g (vk-f32-to-u8 (wmem-read 32 (+ clear-va 4))))
        (b (vk-f32-to-u8 (wmem-read 32 (+ clear-va 8))))
        (a (vk-f32-to-u8 (wmem-read 32 (+ clear-va 12)))))
    (declare (type u8 r g b a))
    (logior r (ash g 8) (ash b 16) (ash a 24))))

(defun vk-clear-rect (va stride x0 y0 rw rh rgba)
  (declare (type u64 va) (type u32 stride x0 y0 rw rh rgba))
  (when (= va 0) (return-from vk-clear-rect nil))
  (dotimes (dy rh)
    (let ((row (+ va (* (+ y0 dy) stride 4))))
      (declare (type u64 row))
      (dotimes (dx rw)
        (wmem-write 32 (+ row (* (+ x0 dx) 4)) rgba))))
  nil)

(defun vk-edge (ax ay bx by px py)
  (declare (type s64 ax ay bx by px py))
  (- (* (- px ax) (- by ay)) (* (- py ay) (- bx ax))))

(defun vk-raster-tri (va w h x0 y0 x1 y1 x2 y2 rgba)
  "Rasterize a single 2D triangle (integer pixel coords) in RGBA8888 into VA (W x H)."
  (declare (type u64 va) (type u32 w h rgba) (type s64 x0 y0 x1 y1 x2 y2))
  (when (or (= va 0) (= w 0) (= h 0)) (return-from vk-raster-tri nil))
  (let ((area (vk-edge x0 y0 x1 y1 x2 y2)))
    (declare (type s64 area))
    (when (= area 0) (return-from vk-raster-tri nil))
    (let ((minx (max 0 (min x0 (min x1 x2))))
          (maxx (min (- w 1) (max x0 (max x1 x2))))
          (miny (max 0 (min y0 (min y1 y2))))
          (maxy (min (- h 1) (max y0 (max y1 y2)))))
      (declare (type s64 minx maxx miny maxy))
      (when (or (> minx maxx) (> miny maxy)) (return-from vk-raster-tri nil))
      (let ((py miny))
        (declare (type s64 py))
        (loop while (<= py maxy) do
          (let ((px minx))
            (declare (type s64 px))
            (loop while (<= px maxx) do
              (let ((e0 (vk-edge x0 y0 x1 y1 px py))
                    (e1 (vk-edge x1 y1 x2 y2 px py))
                    (e2 (vk-edge x2 y2 x0 y0 px py)))
                (declare (type s64 e0 e1 e2))
                (when (if (> area 0)
                          (and (>= e0 0) (>= e1 0) (>= e2 0))
                          (and (<= e0 0) (<= e1 0) (<= e2 0)))
                  (wmem-write 32 (+ va (* (+ (* (wrap 32 py) w) (wrap 32 px)) 4)) rgba)))
              (setq px (+ px 1))))
          (setq py (+ py 1))))))
  nil)

;;; ---- Handle allocators & command buffer recording/execution -------------------------------

(defun vk-alloc-img (w h fmt va)
  (declare (type u32 w h fmt) (type u64 va))
  (dotimes (i +vk-max-objs+ 0)
    (when (= (aref *vk-img-used* i) 0)
      (setf (aref *vk-img-used* i) 1
            (aref *vk-img-w* i) w
            (aref *vk-img-h* i) h
            (aref *vk-img-fmt* i) fmt
            (aref *vk-img-va* i) va)
      (return-from vk-alloc-img (+ i 1)))))

(defun vk-cb-push (cb op a0 a1 a2 a3)
  (declare (type u64 cb a0 a1 a2 a3) (type u8 op))
  (when (and (>= cb 1) (<= cb +vk-max-cbs+))
    (let* ((idx (wrap 32 (- cb 1)))
           (cnt (aref *vk-cb-count* idx)))
      (declare (type u32 idx cnt))
      (when (< cnt 32)
        (let ((slot (+ (* idx 32) cnt)))
          (declare (type u32 slot))
          (setf (aref *vk-cmd-op* slot) op
                (aref *vk-cmd-a0* slot) a0
                (aref *vk-cmd-a1* slot) a1
                (aref *vk-cmd-a2* slot) a2
                (aref *vk-cmd-a3* slot) a3
                (aref *vk-cb-count* idx) (+ cnt 1))))))
  nil)

(defun vk-exec-cb (cb)
  "Execute recorded commands in command buffer CB onto bound framebuffer/swapchain images."
  (declare (type u64 cb))
  (when (or (< cb 1) (> cb +vk-max-cbs+)) (return-from vk-exec-cb nil))
  (let* ((idx (wrap 32 (- cb 1)))
         (cnt (aref *vk-cb-count* idx))
         (cur-va 0) (cur-w 0) (cur-h 0) (cur-vb 0))
    (declare (type u32 idx cnt cur-w cur-h) (type u64 cur-va cur-vb))
    (dotimes (k cnt)
      (let* ((slot (+ (* idx 32) k))
             (op (aref *vk-cmd-op* slot))
             (a0 (aref *vk-cmd-a0* slot))
             (a1 (aref *vk-cmd-a1* slot))
             (a2 (aref *vk-cmd-a2* slot))
             (a3 (aref *vk-cmd-a3* slot)))
        (declare (type u32 slot) (type u8 op) (type u64 a0 a1 a2 a3))
        (cond
          ((= op +vcmd-begin-rp+)
           ;; a0=fb handle, a1=(x | (y<<32)), a2=(rw | (rh<<32)), a3=(has-clear<<32 | rgba)
           (when (and (>= a0 1) (<= a0 +vk-max-objs+))
             (let ((img (aref *vk-fb-img* (wrap 32 (- a0 1)))))
               (declare (type u32 img))
               (when (and (>= img 1) (<= img +vk-max-objs+))
                 (setq cur-va (aref *vk-img-va* (- img 1))
                       cur-w (aref *vk-img-w* (- img 1))
                       cur-h (aref *vk-img-h* (- img 1)))
                 (when (/= (ash a3 -32) 0)
                   (let* ((rx (wrap 32 a1))
                          (ry (wrap 32 (ash a1 -32)))
                          (rw (min (wrap 32 a2) (if (> cur-w rx) (- cur-w rx) 0)))
                          (rh (min (wrap 32 (ash a2 -32)) (if (> cur-h ry) (- cur-h ry) 0))))
                     (declare (type u32 rx ry rw rh))
                     (vk-clear-rect cur-va cur-w rx ry rw rh (wrap 32 a3))))))))
          ((= op +vcmd-clear+)
           ;; a0=image handle, a1=rgba
           (when (and (>= a0 1) (<= a0 +vk-max-objs+))
             (let ((im (wrap 32 (- a0 1))))
               (declare (type u32 im))
               (vk-clear-rect (aref *vk-img-va* im) (aref *vk-img-w* im) 0 0
                              (aref *vk-img-w* im) (aref *vk-img-h* im) (wrap 32 a1)))))
          ((= op +vcmd-bind-vb+)
           ;; a0=buffer handle, a1=offset
           (when (and (>= a0 1) (<= a0 +vk-max-objs+))
             (let ((bva (aref *vk-buf-va* (wrap 32 (- a0 1)))))
               (declare (type u64 bva))
               (setq cur-vb (if (/= bva 0) (+ bva a1) 0)))))
          ((= op +vcmd-draw+)
           ;; a0=vertexCount, a1=firstVertex
           (setq *vk-draw-count* (+ *vk-draw-count* 1))
           (when (and (/= cur-va 0) (> cur-w 0) (> cur-h 0) (>= a0 3))
             (if (/= cur-vb 0)
                 ;; Each vertex = 6 f32s (24 bytes): [ndc_x, ndc_y, r, g, b, a]
                 (let ((ntris (wrap 32 (min (floor a0 3) 256))))
                   (declare (type u32 ntris))
                   (dotimes (ti ntris)
                     (let* ((v0 (+ cur-vb (* (+ a1 (* ti 3)) 24)))
                            (v1 (+ v0 24))
                            (v2 (+ v0 48))
                            (x0 (ash (* (+ (vk-f32-to-fix16 (wmem-read 32 v0)) 65536) cur-w) -17))
                            (y0 (ash (* (+ (vk-f32-to-fix16 (wmem-read 32 (+ v0 4))) 65536) cur-h) -17))
                            (x1 (ash (* (+ (vk-f32-to-fix16 (wmem-read 32 v1)) 65536) cur-w) -17))
                            (y1 (ash (* (+ (vk-f32-to-fix16 (wmem-read 32 (+ v1 4))) 65536) cur-h) -17))
                            (x2 (ash (* (+ (vk-f32-to-fix16 (wmem-read 32 v2)) 65536) cur-w) -17))
                            (y2 (ash (* (+ (vk-f32-to-fix16 (wmem-read 32 (+ v2 4))) 65536) cur-h) -17))
                            (col (vk-pack-rgba (+ v0 8))))
                       (declare (type u64 v0 v1 v2) (type s64 x0 y0 x1 y1 x2 y2) (type u32 col))
                       (vk-raster-tri cur-va cur-w cur-h x0 y0 x1 y1 x2 y2 col))))
                 ;; Procedural draw (no VB bound): centered green triangle (#xFF00FF00)
                 (vk-raster-tri cur-va cur-w cur-h
                                (ash cur-w -1) (ash cur-h -2)
                                (ash cur-w -2) (- cur-h (ash cur-h -2))
                                (- cur-w (ash cur-w -2)) (- cur-h (ash cur-h -2))
                                #xFF00FF00))))
          ((= op +vcmd-end-rp+)
           (setq cur-va 0 cur-w 0 cur-h 0))))))
  nil)

(defun vk-next-id ()
  (let ((id *vk-next-handle*))
    (declare (type u32 id))
    (setq *vk-next-handle* (+ id 1))
    id))

(defun android-vulkan-call (hook-id a0 a1 a2 a3 a4 a5)
  "Dispatch a guest Vulkan 1.3 entry point (AAPCS64 X0..X5 -> X0)."
  (declare (type u32 hook-id) (type u64 a0 a1 a2 a3 a4 a5))
  (setq *vk-calls* (+ *vk-calls* 1))
  (case hook-id
    (#.+vk-enum-inst-ver+
     (when (/= a0 0) (wmem-write 32 a0 +vk-api-version-1-3+))
     +vk-success+)
    ((#.+vk-get-inst-proc+ #.+vk-get-dev-proc+)
     (let ((id (vk-lookup-name a1)))
       (declare (type u32 id))
       (if (/= id 0) (vk-thunk-addr id) 0)))
    (#.+vk-create-instance+
     (when (/= a2 0) (wmem-write 64 a2 (vk-next-id)))
     +vk-success+)
    (#.+vk-destroy-instance+ 0)
    (#.+vk-enum-phys-devs+
     (when (/= a1 0)
       (if (= a2 0)
           (wmem-write 32 a1 1)
           (let ((cap (wmem-read 32 a1)))
             (declare (type u32 cap))
             (when (>= cap 1)
               (wmem-write 64 a2 1)
               (wmem-write 32 a1 1)))))
     +vk-success+)
    (#.+vk-get-phys-props+
     (when (/= a1 0)
       (dotimes (i 103) (wmem-write 64 (+ a1 (* i 8)) 0))
       (wmem-write 32 (+ a1 0) +vk-api-version-1-3+) ; apiVersion
       (wmem-write 32 (+ a1 4) 1)                    ; driverVersion
       (wmem-write 32 (+ a1 8) #x13B5)               ; vendorID
       (wmem-write 32 (+ a1 12) 1)                   ; deviceID
       (wmem-write 32 (+ a1 16) 2)                   ; DISCRETE_GPU
       (write-cstr-literal (+ a1 20) "xspe Android Vulkan 1.3"))
     0)
    (#.+vk-get-phys-mem-props+
     (when (/= a1 0)
       (dotimes (i 64) (wmem-write 64 (+ a1 (* i 8)) 0))
       (wmem-write 32 (+ a1 0) 1)                    ; memoryTypeCount = 1
       (wmem-write 32 (+ a1 4) 7)                    ; DEVICE_LOCAL|HOST_VISIBLE|HOST_COHERENT
       (wmem-write 32 (+ a1 8) 0)                    ; heapIndex = 0
       (wmem-write 32 (+ a1 260) 1)                  ; memoryHeapCount = 1
       (wmem-write 64 (+ a1 264) #x10000000)         ; 256 MiB
       (wmem-write 32 (+ a1 272) 1))                 ; DEVICE_LOCAL_BIT
     0)
    (#.+vk-get-phys-qf-props+
     (when (/= a1 0)
       (if (= a2 0)
           (wmem-write 32 a1 1)
           (when (>= (wmem-read 32 a1) 1)
             (wmem-write 32 a1 1)
             (wmem-write 32 (+ a2 0) 7)              ; GRAPHICS|COMPUTE|TRANSFER
             (wmem-write 32 (+ a2 4) 1)              ; queueCount = 1
             (wmem-write 32 (+ a2 8) 64)             ; timestampValidBits
             (wmem-write 32 (+ a2 12) 1)
             (wmem-write 32 (+ a2 16) 1)
             (wmem-write 32 (+ a2 20) 1))))
     0)
    (#.+vk-create-device+
     (when (/= a3 0) (wmem-write 64 a3 (vk-next-id)))
     +vk-success+)
    (#.+vk-destroy-device+ 0)
    (#.+vk-get-device-queue+
     (when (/= a3 0) (wmem-write 64 a3 1))
     0)
    ((#.+vk-device-wait-idle+ #.+vk-queue-wait-idle+) +vk-success+)
    (#.+vk-create-android-surface+
     (when (/= a3 0) (wmem-write 64 a3 (vk-next-id)))
     +vk-success+)
    (#.+vk-destroy-surface+ 0)
    (#.+vk-create-swapchain+
     ;; VkSwapchainCreateInfoKHR: +32 minImageCount, +36 imageFormat, +44 extent.w, +48 extent.h
     (when (or (= a1 0) (= a3 0)) (return-from android-vulkan-call +vk-error-init+))
     (let* ((nimgs (max 1 (min 2 (wmem-read 32 (+ a1 32)))))
            (fmt (wmem-read 32 (+ a1 36)))
            (w (max 1 (min 2160 (wmem-read 32 (+ a1 44)))))
            (h (max 1 (min 3840 (wmem-read 32 (+ a1 48)))))
            (bytes (* w h 4))
            (sc -1))
       (declare (type u32 nimgs fmt w h bytes) (type s32 sc))
       (dotimes (i 16)
         (when (= (aref *vk-sc-used* i) 0) (setq sc i) (return)))
       (when (< sc 0) (return-from android-vulkan-call +vk-error-oom+))
       (let* ((va0 (android-malloc bytes))
              (img0 (if (/= va0 0) (vk-alloc-img w h fmt va0) 0))
              (va1 (if (= nimgs 2) (android-malloc bytes) 0))
              (img1 (if (and (= nimgs 2) (/= va1 0)) (vk-alloc-img w h fmt va1) 0)))
         (declare (type u64 va0 va1) (type u32 img0 img1))
         (when (= img0 0) (return-from android-vulkan-call +vk-error-oom+))
         (dotimes (k (* w h)) (wmem-write 32 (+ va0 (* k 4)) 0))
         (when (/= va1 0)
           (dotimes (k (* w h)) (wmem-write 32 (+ va1 (* k 4)) 0)))
         (setf (aref *vk-sc-used* sc) 1
               (aref *vk-sc-nimgs* sc) (wrap 8 (if (/= img1 0) 2 1))
               (aref *vk-sc-next* sc) 0
               (aref *vk-sc-w* sc) w
               (aref *vk-sc-h* sc) h
               (aref *vk-sc-fmt* sc) fmt
               (aref *vk-sc-img0* sc) img0
               (aref *vk-sc-img1* sc) img1)
         (wmem-write 64 a3 (+ sc 1))
         +vk-success+)))
    (#.+vk-destroy-swapchain+
     (when (and (>= a1 1) (<= a1 16))
       (setf (aref *vk-sc-used* (wrap 32 (- a1 1))) 0))
     0)
    (#.+vk-get-swapchain-images+
     (when (or (< a1 1) (> a1 16) (= a2 0)) (return-from android-vulkan-call +vk-error-init+))
     (let* ((sc (wrap 32 (- a1 1)))
            (n (aref *vk-sc-nimgs* sc)))
       (declare (type u32 sc n))
       (if (= a3 0)
           (wmem-write 32 a2 n)
           (let ((cap (min n (wmem-read 32 a2))))
             (declare (type u32 cap))
             (when (>= cap 1) (wmem-write 64 a3 (aref *vk-sc-img0* sc)))
             (when (>= cap 2) (wmem-write 64 (+ a3 8) (aref *vk-sc-img1* sc)))
             (wmem-write 32 a2 cap))))
     +vk-success+)
    (#.+vk-acquire-next-image+
     (when (or (< a1 1) (> a1 16) (= a5 0)) (return-from android-vulkan-call +vk-error-init+))
     (let* ((sc (wrap 32 (- a1 1)))
            (n (max 1 (aref *vk-sc-nimgs* sc)))
            (idx (aref *vk-sc-next* sc)))
       (declare (type u32 sc n idx))
       (wmem-write 32 a5 idx)
       (setf (aref *vk-sc-next* sc) (wrap 8 (mod (+ idx 1) n))))
     +vk-success+)
    (#.+vk-create-buffer+
     ;; VkBufferCreateInfo: +24 size
     (when (or (= a1 0) (= a3 0)) (return-from android-vulkan-call +vk-error-init+))
     (let ((sz (wmem-read 64 (+ a1 24))))
       (declare (type u64 sz))
       (dotimes (i +vk-max-objs+ +vk-error-oom+)
         (when (= (aref *vk-buf-sz* i) 0)
           (setf (aref *vk-buf-sz* i) (max sz 16)
                 (aref *vk-buf-va* i) 0)
           (wmem-write 64 a3 (+ i 1))
           (return +vk-success+)))))
    (#.+vk-destroy-buffer+
     (when (and (>= a1 1) (<= a1 +vk-max-objs+))
       (setf (aref *vk-buf-sz* (wrap 32 (- a1 1))) 0
             (aref *vk-buf-va* (wrap 32 (- a1 1))) 0))
     0)
    (#.+vk-get-buf-mem-req+
     (when (and (>= a1 1) (<= a1 +vk-max-objs+) (/= a2 0))
       (wmem-write 64 (+ a2 0) (aref *vk-buf-sz* (wrap 32 (- a1 1))))
       (wmem-write 64 (+ a2 8) 16)
       (wmem-write 32 (+ a2 16) 1))
     0)
    (#.+vk-bind-buf-mem+
     (when (and (>= a1 1) (<= a1 +vk-max-objs+) (>= a2 1) (<= a2 +vk-max-objs+))
       (setf (aref *vk-buf-va* (wrap 32 (- a1 1)))
             (+ (aref *vk-mem-va* (wrap 32 (- a2 1))) a3)))
     +vk-success+)
    (#.+vk-create-image+
     ;; VkImageCreateInfo: +24 format, +28 extent.w, +32 extent.h
     (when (or (= a1 0) (= a3 0)) (return-from android-vulkan-call +vk-error-init+))
     (let* ((fmt (wmem-read 32 (+ a1 24)))
            (w (max 1 (min 2160 (wmem-read 32 (+ a1 28)))))
            (h (max 1 (min 3840 (wmem-read 32 (+ a1 32)))))
            (hnd (vk-alloc-img w h fmt 0)))
       (declare (type u32 fmt w h hnd))
       (if (= hnd 0)
           +vk-error-oom+
           (progn (wmem-write 64 a3 hnd) +vk-success+))))
    (#.+vk-destroy-image+
     (when (and (>= a1 1) (<= a1 +vk-max-objs+))
       (setf (aref *vk-img-used* (wrap 32 (- a1 1))) 0))
     0)
    (#.+vk-get-img-mem-req+
     (when (and (>= a1 1) (<= a1 +vk-max-objs+) (/= a2 0))
       (let ((im (wrap 32 (- a1 1))))
         (declare (type u32 im))
         (wmem-write 64 (+ a2 0) (* (aref *vk-img-w* im) (aref *vk-img-h* im) 4))
         (wmem-write 64 (+ a2 8) 256)
         (wmem-write 32 (+ a2 16) 1)))
     0)
    (#.+vk-bind-img-mem+
     (when (and (>= a1 1) (<= a1 +vk-max-objs+) (>= a2 1) (<= a2 +vk-max-objs+))
       (setf (aref *vk-img-va* (wrap 32 (- a1 1)))
             (+ (aref *vk-mem-va* (wrap 32 (- a2 1))) a3)))
     +vk-success+)
    (#.+vk-alloc-memory+
     ;; VkMemoryAllocateInfo: +16 allocationSize
     (when (or (= a1 0) (= a3 0)) (return-from android-vulkan-call +vk-error-init+))
     (let ((sz (max 16 (wmem-read 64 (+ a1 16)))))
       (declare (type u64 sz))
       (dotimes (i +vk-max-objs+ +vk-error-oom+)
         (when (= (aref *vk-mem-va* i) 0)
           (let ((va (android-malloc sz)))
             (declare (type u64 va))
             (when (= va 0) (return +vk-error-oom+))
             (setf (aref *vk-mem-va* i) va
                   (aref *vk-mem-sz* i) sz)
             (wmem-write 64 a3 (+ i 1))
             (return +vk-success+))))))
    (#.+vk-free-memory+
     (when (and (>= a1 1) (<= a1 +vk-max-objs+))
       (let ((i (wrap 32 (- a1 1))))
         (declare (type u32 i))
         (when (/= (aref *vk-mem-va* i) 0) (android-free (aref *vk-mem-va* i)))
         (setf (aref *vk-mem-va* i) 0 (aref *vk-mem-sz* i) 0)))
     0)
    (#.+vk-map-memory+
     ;; vkMapMemory(dev, mem, offset, size, flags, ppData) -> a5 = ppData
     (when (or (< a1 1) (> a1 +vk-max-objs+) (= a5 0)) (return-from android-vulkan-call +vk-error-init+))
     (wmem-write 64 a5 (+ (aref *vk-mem-va* (wrap 32 (- a1 1))) a2))
     +vk-success+)
    (#.+vk-unmap-memory+ 0)
    (#.+vk-create-image-view+
     ;; VkImageViewCreateInfo: +24 image
     (when (or (= a1 0) (= a3 0)) (return-from android-vulkan-call +vk-error-init+))
     (let ((img (wrap 32 (wmem-read 64 (+ a1 24)))))
       (declare (type u32 img))
       (dotimes (i +vk-max-objs+ +vk-error-oom+)
         (when (= (aref *vk-view-img* i) 0)
           (setf (aref *vk-view-img* i) img)
           (wmem-write 64 a3 (+ i 1))
           (return +vk-success+)))))
    (#.+vk-destroy-image-view+
     (when (and (>= a1 1) (<= a1 +vk-max-objs+))
       (setf (aref *vk-view-img* (wrap 32 (- a1 1))) 0))
     0)
    (#.+vk-create-shader-mod+
     ;; VkShaderModuleCreateInfo: +24 codeSize, +32 pCode (validate SPIR-V magic 0x07230203)
     (when (or (= a1 0) (= a3 0)) (return-from android-vulkan-call +vk-error-init+))
     (let ((csz (wmem-read 64 (+ a1 24)))
           (pcode (wmem-read 64 (+ a1 32))))
       (declare (type u64 csz pcode))
       (when (or (< csz 20) (= pcode 0) (/= (wmem-read 32 pcode) #x07230203))
         (return-from android-vulkan-call +vk-error-format+))
       (setq *vk-shader-count* (+ *vk-shader-count* 1))
       (wmem-write 64 a3 (vk-next-id))
       +vk-success+))
    (#.+vk-destroy-shader-mod+ 0)
    (#.+vk-create-render-pass+
     (when (/= a3 0) (wmem-write 64 a3 (vk-next-id)))
     +vk-success+)
    (#.+vk-destroy-render-pass+ 0)
    (#.+vk-create-framebuffer+
     ;; VkFramebufferCreateInfo: +32 attachmentCount, +40 pAttachments, +48 width, +52 height
     (when (or (= a1 0) (= a3 0)) (return-from android-vulkan-call +vk-error-init+))
     (let* ((acnt (wmem-read 32 (+ a1 32)))
            (patts (wmem-read 64 (+ a1 40)))
            (w (wmem-read 32 (+ a1 48)))
            (h (wmem-read 32 (+ a1 52)))
            (view (if (and (> acnt 0) (/= patts 0)) (wrap 32 (wmem-read 64 patts)) 0))
            (img (if (and (>= view 1) (<= view +vk-max-objs+)) (aref *vk-view-img* (- view 1)) 0)))
       (declare (type u32 acnt w h view img) (type u64 patts))
       (dotimes (i +vk-max-objs+ +vk-error-oom+)
         (when (= (aref *vk-fb-img* i) 0)
           (setf (aref *vk-fb-img* i) (max img 1)
                 (aref *vk-fb-w* i) w
                 (aref *vk-fb-h* i) h)
           (wmem-write 64 a3 (+ i 1))
           (return +vk-success+)))))
    (#.+vk-destroy-framebuffer+
     (when (and (>= a1 1) (<= a1 +vk-max-objs+))
       (setf (aref *vk-fb-img* (wrap 32 (- a1 1))) 0))
     0)
    (#.+vk-create-pipe-layout+
     (when (/= a3 0) (wmem-write 64 a3 (vk-next-id)))
     +vk-success+)
    (#.+vk-destroy-pipe-layout+ 0)
    (#.+vk-create-gfx-pipes+
     ;; vkCreateGraphicsPipelines(dev, cache, createInfoCount=a2, pCreateInfos=a3, pAlloc=a4, pPipelines=a5)
     (when (/= a5 0)
       (dotimes (i (wrap 32 (min a2 16)))
         (wmem-write 64 (+ a5 (* i 8)) (vk-next-id))))
     +vk-success+)
    (#.+vk-destroy-pipeline+ 0)
    ((#.+vk-create-fence+ #.+vk-create-semaphore+ #.+vk-create-cmd-pool+)
     (when (/= a3 0) (wmem-write 64 a3 (vk-next-id)))
     +vk-success+)
    ((#.+vk-destroy-fence+ #.+vk-destroy-semaphore+ #.+vk-destroy-cmd-pool+) 0)
    ((#.+vk-wait-for-fences+ #.+vk-reset-fences+) +vk-success+)
    (#.+vk-alloc-cmd-bufs+
     ;; VkCommandBufferAllocateInfo: +28 commandBufferCount; a2 = pCommandBuffers
     (when (or (= a1 0) (= a2 0)) (return-from android-vulkan-call +vk-error-init+))
     (let ((cnt (min (wmem-read 32 (+ a1 28)) +vk-max-cbs+)))
       (declare (type u32 cnt))
       (dotimes (i cnt)
         (setf (aref *vk-cb-count* i) 0)
         (wmem-write 64 (+ a2 (* i 8)) (+ i 1))))
     +vk-success+)
    (#.+vk-free-cmd-bufs+ 0)
    ((#.+vk-begin-cmd-buf+ #.+vk-reset-cmd-buf+)
     (when (and (>= a0 1) (<= a0 +vk-max-cbs+))
       (setf (aref *vk-cb-count* (wrap 32 (- a0 1))) 0))
     +vk-success+)
    (#.+vk-end-cmd-buf+ +vk-success+)
    (#.+vk-cmd-begin-rp+
     ;; VkRenderPassBeginInfo: +24 fb, +32..+44 renderArea, +48 clearCount, +56 pClearValues
     (when (/= a1 0)
       (let* ((fb (wmem-read 64 (+ a1 24)))
              (rx (wmem-read 32 (+ a1 32)))
              (ry (wmem-read 32 (+ a1 36)))
              (rw (wmem-read 32 (+ a1 40)))
              (rh (wmem-read 32 (+ a1 44)))
              (ccnt (wmem-read 32 (+ a1 48)))
              (pclear (wmem-read 64 (+ a1 56)))
              (has-clear (if (and (> ccnt 0) (/= pclear 0)) 1 0))
              (rgba (if (= has-clear 1) (vk-pack-rgba pclear) 0)))
         (declare (type u64 fb pclear) (type u32 rx ry rw rh ccnt has-clear rgba))
         (vk-cb-push a0 +vcmd-begin-rp+ fb
                     (logior rx (ash (wrap 64 ry) 32))
                     (logior rw (ash (wrap 64 rh) 32))
                     (logior rgba (ash (wrap 64 has-clear) 32)))))
     0)
    (#.+vk-cmd-end-rp+
     (vk-cb-push a0 +vcmd-end-rp+ 0 0 0 0)
     0)
    (#.+vk-cmd-clear-color+
     ;; vkCmdClearColorImage(cb=a0, image=a1, layout=a2, pColor=a3, ...)
     (when (/= a3 0)
       (vk-cb-push a0 +vcmd-clear+ a1 (vk-pack-rgba a3) 0 0))
     0)
    ((#.+vk-cmd-bind-pipe+ #.+vk-cmd-set-viewport+ #.+vk-cmd-set-scissor+) 0)
    (#.+vk-cmd-bind-vb+
     ;; vkCmdBindVertexBuffers(cb=a0, first=a1, count=a2, pBuffers=a3, pOffsets=a4)
     (when (and (> a2 0) (/= a3 0))
       (let ((buf (wmem-read 64 a3))
             (off (if (/= a4 0) (wmem-read 64 a4) 0)))
         (declare (type u64 buf off))
         (vk-cb-push a0 +vcmd-bind-vb+ buf off 0 0)))
     0)
    (#.+vk-cmd-draw+
     ;; vkCmdDraw(cb=a0, vertexCount=a1, instanceCount=a2, firstVertex=a3, firstInstance=a4)
     (vk-cb-push a0 +vcmd-draw+ a1 a3 0 0)
     0)
    (#.+vk-queue-submit+
     ;; vkQueueSubmit(queue=a0, submitCount=a1, pSubmits=a2, fence=a3)
     ;; sizeof(VkSubmitInfo)=72; +40 commandBufferCount, +48 pCommandBuffers
     (setq *vk-submit-count* (+ *vk-submit-count* 1))
     (when (/= a2 0)
       (dotimes (si (wrap 32 (min a1 16)))
         (let* ((sub (+ a2 (* si 72)))
                (cbcnt (min (wmem-read 32 (+ sub 40)) 16))
                (pcbs (wmem-read 64 (+ sub 48))))
           (declare (type u64 sub pcbs) (type u32 cbcnt))
           (when (/= pcbs 0)
             (dotimes (ci cbcnt)
               (vk-exec-cb (wmem-read 64 (+ pcbs (* ci 8)))))))))
     +vk-success+)
    (#.+vk-queue-present+
     ;; VkPresentInfoKHR: +32 swapchainCount, +40 pSwapchains, +48 pImageIndices
     (when (/= a1 0)
       (let* ((scnt (wmem-read 32 (+ a1 32)))
              (pscs (wmem-read 64 (+ a1 40)))
              (pidx (wmem-read 64 (+ a1 48))))
         (declare (type u32 scnt) (type u64 pscs pidx))
         (when (and (> scnt 0) (/= pscs 0))
           (let ((sc (wmem-read 64 pscs))
                 (iidx (if (/= pidx 0) (wmem-read 32 pidx) 0)))
             (declare (type u64 sc) (type u32 iidx))
             (when (and (>= sc 1) (<= sc 16))
               (let* ((s (wrap 32 (- sc 1)))
                      (img (if (and (= iidx 1) (/= (aref *vk-sc-img1* s) 0))
                               (aref *vk-sc-img1* s)
                               (aref *vk-sc-img0* s))))
                 (declare (type u32 s img))
                 (when (and (>= img 1) (<= img +vk-max-objs+))
                   (let ((im (- img 1)))
                     (declare (type u32 im))
                     (setq *fb-addr* (aref *vk-img-va* im)
                           *fb-w* (aref *vk-img-w* im)
                           *fb-h* (aref *vk-img-h* im)
                           *fb-stride* (aref *vk-img-w* im)
                           *fb-fmt* +fb-fmt-rgba8888+
                           *fb-enabled* 1
                           *present-count* (+ *present-count* 1)
                           *frames* (+ *frames* 1)
                           *frame-done* 1)
                     (android-frame)))))))))
     +vk-success+)
    (t +vk-success+)))
