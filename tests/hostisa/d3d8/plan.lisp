;;;; plan.lisp - the Direct3D 8 calls the shared planner finds for abstract states, run again and checked.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The PS1's states as a presenter wants them (src/present/sgraster.lisp's kind): a 1024 x 512 target of
;;;; A1R5G5B5, the drawing area as the scissor, no culling, the semi-transparency blends (B + F, B - F), a
;;;; texture modulated by the shade, a textured mode from a state that has the colour already, then a draw of a
;;;; strip. Each want planned from a device with its target
;;;; set (src/hostisa/d3d8/plan.lisp), then the calls run on a fresh device and derived: each want must hold.

(in-package :hostisa.d3d8)

(defun d3d8-plan-check (setup wants)
  (let ((g (make-d8)) (fresh (make-d8)) (bad 0))
    (funcall setup g)
    (funcall setup fresh)
    (multiple-value-bind (calls refused) (d3d8-state-plan g wants)
      (dolist (c calls)
        (format t "~(~A~)~{ ~X~}~%" (car c) (mapcar (lambda (a) (if (floatp a) (f32-bits a) a)) (cdr c)))
        (apply (callcmd-fn (find-call-cmd 'd3d8 (car c))) fresh (cdr c)))
      (dolist (r refused) (format t "refused ~S: ~A~%" (first r) (third r)))
      (d3d8-derive fresh)
      (dolist (w wants)
        (unless (or (find (first w) refused :key #'first :test #'equal)
                    (eql (call-gfx-get (d8-gfx fresh) (first w)) (second w)))
          (incf bad)
          (format t "differs ~S: ~S~%" w (call-gfx-get (d8-gfx fresh) (first w)))))
      (format t "d3d8 plan: ~D wants, ~D calls, ~D refused, ~D differ~%" (length wants) (length calls)
              (length refused) bad))))

(defun d3d8-plan-target (g)
  (d3d8-set-render-target g #x100000 25 1024 512 2048))

;; the target, the drawing area, no culling, B + F with a texture modulated by the shade
(d3d8-plan-check #'d3d8-plan-target
                 '(((color-target 0 format) #x1D019) ((pass width) 1024) ((scissor 0 x) 16) ((scissor 0 y) 8)
                   ((scissor 0 width) 320) ((scissor 0 height) 240) ((raster cull-mode) 0)
                   ((blend 0 enable) 1) ((blend 0 src-color) 1) ((blend 0 dst-color) 1) ((blend 0 color-op) 0)
                   ((env-stage count) 1) ((env-stage 0 color-op) 1) ((env-stage 0 color-source0) 3)
                   ((env-stage 0 color-source1) 0)))
;; B - F, and the alpha test
(d3d8-plan-check #'d3d8-plan-target
                 '(((blend 0 enable) 1) ((blend 0 src-color) 1) ((blend 0 dst-color) 1) ((blend 0 color-op) 2)
                   ((alpha-test enable) 1) ((alpha-test compare) 4)))
;; an untextured polygon: the shade alone, flat
(d3d8-plan-check #'d3d8-plan-target
                 '(((env-stage count) 1) ((env-stage 0 color-op) 0) ((env-stage 0 color-source0) 0)
                   ((env-stage 0 alpha-op) 0) ((env-stage 0 alpha-source0) 0) ((raster shade-model) 1)))
;; the colour already given by the device's FVF (XYZRHW | DIFFUSE), then the texel coordinate after it: the
;; one SetVertexShader keeps the colour the state met before any call (FVF 144h, not 104h)
(d3d8-plan-check (lambda (g) (d3d8-plan-target g) (d3d8-set-vertex-shader g #x44))
                 '(((vertex-attribute 1 enable) 1) ((vertex-attribute 2 enable) 1) ((vertex-attribute 2 offset) 20)))
;; a texture sampled by stage 0, its colour and alpha (src/present/d8raster.lisp's textured mode)
(d3d8-plan-check (lambda (g) (d3d8-plan-target g) (d3d8-set-vertex-shader g #x44))
                 '(((vertex-attribute 1 enable) 1) ((vertex-attribute 2 enable) 1)
                   ((texture 0 enable) 1) ((texture 0 address) #x200000) ((texture 0 format) #x1D015)
                   ((texture 0 width) 256) ((texture 0 height) 256) ((texture 0 pitch) 1024)
                   ((env-stage 0 color-op) 0) ((env-stage 0 color-source0) 3)
                   ((env-stage 0 alpha-op) 0) ((env-stage 0 alpha-source0) 3)))
;; the draw: a strip of two triangles, four vertices
(let ((g (make-d8)) (wants '(((primitive topology) 4) ((draw count) 4))))
  (d3d8-plan-target g)
  (format t "draw: ~(~A~)~%" (d3d8-op-plan 'draw))
  (multiple-value-bind (cmd args refused) (d3d8-op-plan 'draw g wants)
    (format t "~(~A~)~{ ~X~}~%" cmd args)
    (dolist (r refused) (format t "refused ~S: ~A~%" (first r) (third r)))
    (d3d8-derive g)
    (format t "draw wants held: ~D of ~D~%"
            (count-if (lambda (w) (eql (call-gfx-get (d8-gfx g) (first w)) (second w))) wants)
            (length wants))))
