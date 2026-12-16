;;;; lavapipe.lisp - the CPU prices of the Vulkan present's commands on lavapipe (Mesa's llvmpipe Vulkan), measured.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; docs/hostisa.md. Only the swapchain's and the fences' commands that the frame's schedule calls
;;;; (src/isa/vk/wait.lisp), their CPU time on the calling thread (lavapipe's "GPU" is the host's CPU, so a copy's
;;;; work is in vkQueueSubmit's or its worker threads'). Measured by a kit's KIT_FRAME_STATS=2 (each call timed
;;;; with CLOCK_MONOTONIC around it, tools/ctil/resolute/vulkan/present.c) on fbsd-srv (i5-9400, FreeBSD 15,
;;;; Mesa 26.2.2, llvmpipe LLVM 19.1.7, 256 bits) through Xvfb 21.1 (640 x 480 x 24): a term (:a median-ns
;;;; stderr-ns). Loaded by the frame's solver alone (cmake/hostisa.cmake), never into a kit: it is not the build's
;;;; GPU model.

(in-package :core)

(defcostmodel lavapipe :isa :spirv :role :gpu :unit :fadd
  :doc "Mesa lavapipe (llvmpipe, LLVM 19, 256-bit) on fbsd-srv's i5-9400: the present's commands' CPU only"
  ;; the device it was measured on (VkPhysicalDeviceProperties' vendorID, deviceID: VK_VENDOR_ID_MESA, 0): a
  ;; present's paths are priced by it for this device alone (src/isel/hostisa.lisp, HOSTISA-PATHS-UNPRICED)
  :props (:vk-device (#x10005 0)))

;; tests/hostisa/kitrun.sh, the NES kit (256 x 240 into a 256 x 240 swapchain, FIFO), 600 frames with the frame's
;; table, 2026-12-09: medians (stderr not taken: 0). vkQueuePresentKHR does the WSI's copy on the calling thread
;; (Mesa's X11 software path: no Present, no present_id / present_wait), and in FIFO blocks for the server now and
;; then: p99 68 ms (src/isa/vk/wait.lisp :p99)
(defvkcost lavapipe "vkAcquireNextImageKHR" "timeout 0, a fence" :cpu (:points 600 :resid 0 :terms ((:a 1812 0))))
(defvkcost lavapipe "vkGetFenceStatus" "signalled" :cpu (:points 600 :resid 0 :terms ((:a 221 0))))
(defvkcost lavapipe "vkQueueSubmit" "one copy, 256 x 240" :cpu (:points 600 :resid 0 :terms ((:a 569 0))))
(defvkcost lavapipe "vkQueuePresentKHR" "FIFO, X11 software WSI" :cpu (:points 600 :resid 0 :terms ((:a 189009 0))))
;; the direct path (MAILBOX: the frame acquires with timeout 0, blits into the image and presents on its own thread;
;; src/hostisa/gpu/vk.lisp :paths), docs/todo/gpu.md "Windows and present" item 1, Xvfb: the frame's end to the
;; present's return, KIT_PRESENT_TIMING's average 21 ms (its most 46 ms), against 6-23 ms copied. One average, not a
;; fit of each call: the whole of the direct path's issue is put on its present, where the X11 software WSI's copy
;; and its wait for the server are. Its sample count was not kept (:points 0)
(defvkcost lavapipe "vkQueuePresentKHR" "direct, MAILBOX" :cpu (:points 0 :resid 0 :terms ((:a 21000000 0))))
