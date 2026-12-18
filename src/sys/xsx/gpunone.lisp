;;;; gpunone.lisp - the D3D12 frame hooks of a build whose GPU host has no Vulkan-style presenter: nothing shown
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The HLE counts the clears and the flips (src/os/xbox/hle/xd3gfx.lisp); with this host there is no frame to show,
;;;; so the hooks do nothing. The software host's own path is a later slice (docs/xbox-gfx.md).

(in-package :os.xbox)

(defun xd3g-hook-clear (g)
  "no frame on this host: the clear of the abstract state G is only counted"
  (declare (type core:gfx g) (ignorable g))
  nil)

(defun xd3g-hook-show (gva width height format)
  "no frame on this host: the flip is only counted, no picture is shown (the result is 0)"
  (declare (type u64 gva) (type u32 width height format) (ignorable gva width height format))
  0)
