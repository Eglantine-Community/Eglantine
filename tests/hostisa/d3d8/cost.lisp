;;;; cost.lisp - Direct3D 8's baseline cost model: registered as the build's GPU model, its prices.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; src/hostisa/d3d8/cost.lisp's D3D8-BASELINE: loaded, it is *COST-GPU*; each class's price in core's
;;;; cost units (thousandths of a nanosecond), as src/present/d8raster.lisp reads them.

(in-package :hostisa.d3d8)

(format t "gpu model: ~(~A~)~%" *cost-gpu*)
(let ((m (find-cost-model 'd3d8-baseline)))
  (format t "isa ~(~S~) role ~(~S~) unit ~(~S~) baseline ~S~%"
          (costm-isa m) (costm-role m) (costm-unit m) (getf (costm-props m) :baseline)))
(dolist (class '(:draw :state :pixel :texel :upload-pixel :read-pixel))
  (format t "~(~A~): ~D~%" class (cost-units (cost-class-entry 'd3d8-baseline class))))
