;; the frame of frame.lisp against the reference device and the reference
;; Vulkan (the DEFVK model): every device call and Vulkan command with its
;; structs, and what the model saw; ctil --eval and ECL must print the same

(in-package :sys.ps3.present)

(setq *print-pretty* nil)
(defvar *model* (isa.vk:make-vk-model))
(setq *present-arena* (isa.vk:vkm-arena *model*)
      isa.vk:*vk-reference-model* *model*
      isa.vk:*vk-trace* *present-arena*
      *present-trace* t)
(main)
(let ((g (isa.vk:vkm-gfx *model*)))
  (format t "model: clears ~D draws ~D, last draw count ~D first ~D, topology ~D, pipeline ~D, depth format ~D~%"
          (gfx-clear-serial g) (gfx-draw-serial g) (gfx-draw-count g) (gfx-draw-first g)
          (gfx-primitive-topology g) (gfx-pipeline-handle g) (gfx-depth-target-format g)))
