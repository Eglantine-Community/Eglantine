;; RSX VkSampler emission (src/isel/rsxvktx.lisp): fragment shaders divide
;; unnormalised coordinates by texture size in SPIR-V (rsxspvt.lisp, control
;; bit 12), so present-sampler must always emit a normalised VkSampler, keep
;; the sampler's filter/wrap/compare fields unclamped, preserve the abstract
;; texture unnormalized flag, and share the cached handle with normalised units.
;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :rsxvk)

(defvar *m* (make-vk-model))
(defvar *a* (vkm-arena *m*))
(vka-init *a*)
(setq *present-arena* *a*
      *vk-reference-model* *m*)

(defvar *p* (present::make-present))
(setf (pr-device *p*) 1)
(setq *texcache* (make-texcache))

(let ((g (make-gfx)))
  (setf (gfx-ref g texture 0 unnormalized) 1
        (gfx-ref g sampler 0 min-filter) (gfx-code filter nearest)
        (gfx-ref g sampler 0 mag-filter) (gfx-code filter linear)
        (gfx-ref g sampler 0 mipmap-mode) (gfx-code mipmap-mode linear)
        (gfx-ref g sampler 0 address-u) (gfx-code address-mode repeat)
        (gfx-ref g sampler 0 address-v) (gfx-code address-mode clamp-to-border)
        (gfx-ref g sampler 0 min-lod) 1.0
        (gfx-ref g sampler 0 max-lod) 4.0
        (gfx-ref g sampler 0 anisotropy) 8.0
        (gfx-ref g sampler 0 compare-enable) 1)
  (vka-reset *a*)
  (let* ((base (vk-alloc *a* VkSamplerCreateInfo))
         (s1 (progn (vka-reset *a*) (present-sampler *p* g 0)))
         (after-unnorm (gfx-ref g texture 0 unnormalized))
         (unnorm-vk (vk-read *a* VkSamplerCreateInfo base :unnormalized-coordinates))
         (min-f (vk-read *a* VkSamplerCreateInfo base :min-filter))
         (mag-f (vk-read *a* VkSamplerCreateInfo base :mag-filter))
         (mip-m (vk-read *a* VkSamplerCreateInfo base :mipmap-mode))
         (addr-u (vk-read *a* VkSamplerCreateInfo base :address-mode-u))
         (addr-v (vk-read *a* VkSamplerCreateInfo base :address-mode-v))
         (cmp-en (vk-read *a* VkSamplerCreateInfo base :compare-enable)))
    (setf (gfx-ref g texture 0 unnormalized) 0)
    (let ((s2 (present-sampler *p* g 0)))
      (format t "rsx-unnorm: ok=~D same=~D kept=~D vk-unnorm=~D min=~D mag=~D mip=~D u=~D v=~D cmp=~D~%"
              (if (/= s1 0) 1 0) (if (= s1 s2) 1 0) after-unnorm
              unnorm-vk min-f mag-f mip-m addr-u addr-v cmp-en))))
