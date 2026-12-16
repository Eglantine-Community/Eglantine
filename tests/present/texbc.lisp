;; texgpu.lisp with the DXT formats only, 8 random blocks each (both of BC1's
;; modes, BC3's two alpha modes), loaded before it: the presenter's GPU decode
;; (present_texbc turns the device's BC1..3 off with KIT_VK_OFF), whose texels
;; are the exact ones (src/core/codec/bc.lisp). The device's own BC decoder
;; rounds the interpolated texels its way: up to 1 per channel on lavapipe, 2 on
;; RADV, so a native run of these blocks does not give this golden
(in-package :rsxvk)
(eval-when (:compile-toplevel :load-toplevel :execute)
  (setf (symbol-value '*texgpu-bc*) t))     ; texgpu.lisp defines it (nil when alone)
