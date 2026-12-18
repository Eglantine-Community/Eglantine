;; clearmask.lisp against the reference device and Vulkan (the DEFVK model):
;; the full clear is vkCmdClearAttachments, the masked one a draw of six
;; vertices through a pipeline whose attachment 0 writes only green and alpha

(in-package :sys.ps3.present)

(defvar *model* (isa.vk:make-vk-model))
(setq *present-arena* (isa.vk:vkm-arena *model*)
      isa.vk:*vk-reference-model* *model*)
(main)
(let ((g (isa.vk:vkm-gfx *model*)))
  (format t "model: clears ~D draws ~D, last draw count ~D, attachment 0 write mask #x~X~%"
          (gfx-clear-serial g) (gfx-draw-serial g) (gfx-draw-count g) (gfx-ref g blend 0 write-mask)))
