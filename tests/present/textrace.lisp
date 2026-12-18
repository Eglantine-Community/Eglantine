;; the textures of texgpu.lisp's frames against the reference device and
;; Vulkan, with VK_KHR_push_descriptor off (*VK-REFERENCE-OFF*): the planner
;; writes each draw's units to a set of the frame's pool and binds it
;; (VK-EMIT-DESCRIPTORS), with the views and samplers the model makes

(in-package :sys.ps3.present)

(defvar *model* (isa.vk:make-vk-model))
(setq *present-arena* (isa.vk:vkm-arena *model*)
      isa.vk:*vk-reference-model* *model*
      isa.vk:*vk-reference-off* (list (isa.vk:vk-key-hash "VK_KHR_push_descriptor")))
(main)
(let ((g (isa.vk:vkm-gfx *model*)))
  (format t "push descriptors ~:[no~;yes~]: texture sets made ~D; model: draws ~D~%"
          (= (isa.vk:vk-on "VK_KHR_push_descriptor") 1) (isa.vk::vkm-set-count *model*) (gfx-draw-serial g)))
