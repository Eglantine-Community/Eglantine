;;;; gpugen.lisp - host-neutral GX fallback when the build has no Vulkan GX pair (XSPE_GPU_HAS_VK OFF).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded by the binary only (XSPE_MACHINE_MAIN) in place of gpuvk.lisp on
;;;; non-Vulkan GPU hosts (amdgpu, sw, i915, adreno, d3dkmt_nv, cuda, rocm):
;;;; GX uses its reference rasterizer (src/isa/gx) and the VI scans out from
;;;; guest memory through the active presenter (show.lisp).

(in-package :sys.gc)

(defun isa.gx:gx-host-clock ()
  (run:host-real-usec))

(defun gc-gpu-set-raster-check (n)
  (declare (type u64 n) (ignore n))
  nil)

(defun gc-gpu-write-back-all () nil)
(defun gc-gpu-forget-all () nil)
(defun gc-gpu-say-status () nil)

(defun gc-show ()
  (gc-show-memory)
  nil)
