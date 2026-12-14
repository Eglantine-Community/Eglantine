;;;; cost.lisp - a generic baseline price of Direct3D 8's work, in nanoseconds, until a device is measured.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The build's GPU cost model when XSPE_GPU=dx8 (role :gpu: *COST-GPU*). A row is
;;;; (class (:x latency cost nil nil source)), COST the nanoseconds per item. Each figure is a
;;;; BASELINE, not a measurement: a DX8-class device of about 2002 that draws a pixel a clock or
;;;; better at about 200 MHz, with a driver call of about a microsecond *(unverified)*. The figures
;;;; are low on purpose, so that a presenter that prices the device against the CPU side (the
;;;; reference's raster of the rectangle on the CPU's cost model, and its upload) gives the work to
;;;; the device. A measured model of one device (the D600's 855GM) replaces it; the box's figures so
;;;; far (refs.md [D3D8-SDK] section) are of a present and a textured quad with a present, not of a draw
;;;; alone.
;;;;
;;;;   :draw         one DrawPrimitiveUP of a few pretransformed vertices: the call, the vertices
;;;;                 through the runtime, the setup
;;;;   :state        one SetRenderState, SetTextureStageState, SetTexture or SetViewport
;;;;   :pixel        one pixel drawn: textured, alpha tested or blended alike
;;;;   :texel        one texel of a texture made from the guest's memory: read back, decoded on the
;;;;                 CPU (through its CLUT), written into the locked level; a decode is kept and drawn
;;;;                 again in later frames, so the baseline prices it spread over them, at a tenth of
;;;;                 the CPU's work for it (about 10 ns a texel on the D600 *(unverified)*: not measured)
;;;;   :upload-pixel one pixel copied from system memory into the target (CopyRects)
;;;;   :read-pixel   one pixel copied from the target into system memory and read

(in-package :hostisa.d3d8)

(defcostmodel d3d8-baseline :isa :d3d8 :role :gpu :unit :ns
  :doc "Direct3D 8, a generic baseline that favours the device: nanoseconds per draw, state call, pixel, texel and copied pixel (not measured)"
  :props (:baseline t)
  :rows ((:draw (:x nil 1000 nil nil :unverified))
         (:state (:x nil 100 nil nil :unverified))
         (:pixel (:x nil 2.5 nil nil :unverified))
         (:texel (:x nil 1 nil nil :unverified))
         (:upload-pixel (:x nil 5 nil nil :unverified))
         (:read-pixel (:x nil 10 nil nil :unverified))))
