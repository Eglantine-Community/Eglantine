;;;; plan.lisp - the Direct3D 8 calls that give an abstract state: the shared planner's, by name.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The planner is src/core/callplan.lisp's (docs/gfx.md): these name it for D3D8.

(in-package :hostisa.d3d8)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun d3d8-state-plan (g wants) (call-state-plan 'd3d8 g wants))
  (defun d3d8-op-plan (op &optional g wants) (call-op-plan 'd3d8 op g wants))
  (defun d3d8-planned () (callapi-planned (find-call-api 'd3d8))))

(defmacro define-d3d8-calls (name earlier prep fixed vars &optional op op-fixed)
  `(define-api-calls d3d8 ,name ,earlier ,prep ,fixed ,vars ,op ,op-fixed))
