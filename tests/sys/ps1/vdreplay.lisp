;;;; vdreplay.lisp - a recorded PS1 GPU stream replayed onto the reference Voodoo, frames as PPM.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Input: a recording of the binary's GPU port words (--gpu-record FILE, src/sys/ps1/
;;;; bus.lisp), loaded after this file. The PS1 GPU (its reference, src/isa/psxgpu) runs every
;;;; word; its primitives in the frames just before each frame of *VR-DUMPS* go to the Voodoo
;;;; too, through the pair (src/isel/psxgpuvd.lisp); other frames' primitives are skipped
;;;; (the evaluator's time), VRAM's other writes always mirrored. At a frame of *VR-DUMPS*:
;;;; <dir>/vd-NNNNN.ppm (the Voodoo's buffer under the PS1's display area) and ps1-NNNNN.ppm
;;;; (the PS1 reference's display), and the pair's counts. By hand, not a ctest (a disc):
;;;;   ctil --eval <core> <psxgpu> <voodoo> isel/{package,prove,vd}.lisp isel/psxgpuvd.lisp \
;;;;        tests/sys/ps1/vdreplay.lisp gpu.rec

(in-package :isa.voodoo)

(defparameter *vr-dumps* '(500 1000 1500 2000 2500 3000))
(defparameter *vr-dir* "/tmp/vdwork/replay")
(defvar *vr-gpu* (isa.psxgpu::make-gpu))
(defvar *vr-on* nil)
(defvar *vr-frame* 0)

(pv-init)
(isa.psxgpu::gpu-reset *vr-gpu*)

(defun isa.psxgpu::gpu-drawn (gpu) (when *vr-on* (pv-drawn gpu)) nil)
(defun isa.psxgpu::gpu-written (gpu x y w h) (pv-written gpu x y (min w 1024) (min h 512)) nil)

(let ((execute (symbol-function 'isa.psxgpu::gp0-execute)))
  (setf (symbol-function 'isa.psxgpu::gp0-execute)
        (lambda (gpu cmd)
          (let ((op (ldb (byte 8 24) cmd)))
            ;; outside the windows: no primitive (polylines kept: their words follow)
            (unless (and (not *vr-on*) (>= op #x20) (< op #x80) (not (and (>= op #x48) (< op #x50)))
                         (not (and (>= op #x58) (< op #x60))))
              (funcall execute gpu cmd))))))

(defun vr-ppm (path w h pixel)
  (with-open-file (o path :direction :output :if-exists :supersede)
    (format o "P3~%~D ~D~%255~%" w h)
    (dotimes (y h)
      (dotimes (x w)
        (let ((c (funcall pixel x y)))
          (format o "~D ~D ~D " (ldb (byte 8 16) c) (ldb (byte 8 8) c) (ldb (byte 8 0) c))))
      (terpri o))))

(defun vr-dump (n)
  (let* ((g *vr-gpu*) (w (isa.psxgpu::gpu-display-width g)) (h (isa.psxgpu::gpu-display-height g))
         (sx (isa.psxgpu::gpu-disp-x g)) (sy (isa.psxgpu::gpu-disp-y g)))
    (vr-ppm (format nil "~A/ps1-~5,'0D.ppm" *vr-dir* n) w h (lambda (x y) (isa.psxgpu::display-rgb g x y)))
    (vr-ppm (format nil "~A/vd-~5,'0D.ppm" *vr-dir* n) w h
            (lambda (x y) (vd-expand565 (vd-pixel *pv-vd* 0 (logand (+ sx x) 1023) (logand (+ sy y) 511)))))
    (format t "frame ~D: ~Dx~D at ~D,~D; Voodoo writes ~D, triangles ~D, pixels out ~D; refused ~S~%"
            n w h sx sy *pv-writes* (vd-triangles *pv-vd*) (vd-pixels-out *pv-vd*) *pv-refused*)))

(defun cl-user::w (port v)
  (case port
    (0 (isa.psxgpu::gp0-write *vr-gpu* v))
    (1 (isa.psxgpu::gp1-write *vr-gpu* v))
    (t (setq *vr-frame* v)
       (when (member v *vr-dumps*) (vr-dump v))
       (setq *vr-on* (and (some (lambda (d) (and (>= (+ v 3) d) (< v d))) *vr-dumps*) t))))
  nil)
(defun w (port v) (cl-user::w port v))
