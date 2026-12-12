;;;; vector.lisp - Vectrex DAC/integrator beam physics and 256x320 phosphor rasterizer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Beam coordinates are kept in signed 16.8 fixed-point centered at (0, 0),
;;;; mapped onto the 256x320 framebuffer with screen center at (128, 160).
;;;; VIA signals:
;;;;   - DAC X = signed(Port A), DAC Y = latched when MUX=0 SEL=0, Z = latched when MUX=0 SEL=2
;;;;   - RAMP (Port B bit 7, active-low): 0 integrates (bx += dac_x * dt, by += dac_y * dt)
;;;;   - ZERO (CA2, active-low): 0 returns beam to (0, 0)
;;;;   - BLANK (CB2 / SR bit 7, active-low): 1 illuminates beam at intensity Z

(in-package :sys.vectrex)

(declaim (type s32 *beam-x* *beam-y* *dac-x* *dac-y*)
         (type u8 *dac-z* *beam-ramp* *beam-zero* *beam-blank*))

(defparameter *beam-x* 0)
(defparameter *beam-y* 0)
(defparameter *dac-x* 0)
(defparameter *dac-y* 0)
(defparameter *dac-z* 0)
(defparameter *beam-ramp* 1)  ; active-low: 1 = halted, 0 = integrating
(defparameter *beam-zero* 1)  ; active-low: 0 = zeroed at center
(defparameter *beam-blank* 0) ; active-low: 1 = unblanked (lit)

(defun vec-clear-fb ()
  "clear 256x320 phosphor intensity buffer"
  (dotimes (i (* +screen-w+ +screen-h+))
    (mem-write 8 (+ +fb+ i) 0))
  nil)

(defun vec-reset-beam ()
  (setq *beam-x* 0 *beam-y* 0 *dac-x* 0 *dac-y* 0 *dac-z* 0
        *beam-ramp* 1 *beam-zero* 1 *beam-blank* 0)
  (vec-clear-fb)
  nil)

(defun vec-plot (x y bright)
  (declare (type s32 x y) (type u8 bright))
  (when (and (>= x 0) (< x +screen-w+) (>= y 0) (< y +screen-h+))
    (let* ((off (+ +fb+ (* y +screen-w+) x))
           (cur (mem-read 8 off)))
      (declare (type u32 off) (type u8 cur))
      (when (> bright cur)
        (mem-write 8 off bright))))
  nil)

(defun vec-draw-line (x0 y0 x1 y1 bright)
  "rasterize vector segment (X0,Y0)-(X1,Y1) into 256x320 phosphor buffer using Bresenham stepping"
  (declare (type s32 x0 y0 x1 y1) (type u8 bright))
  (when (= bright 0) (return-from vec-draw-line nil))
  (setq *vec-draws* (wrap 64 (+ *vec-draws* 1)))
  (let* ((dx (if (>= x1 x0) (- x1 x0) (- x0 x1)))
         (dy (if (>= y1 y0) (- y1 y0) (- y0 y1)))
         (sx (if (< x0 x1) 1 -1))
         (sy (if (< y0 y1) 1 -1))
         (err (- dx dy))
         (x x0)
         (y y0)
         (steps 0))
    (declare (type s32 dx dy sx sy err x y steps))
    (loop while (< steps 640) do
      (vec-plot x y bright)
      (when (and (= x x1) (= y y1)) (return))
      (let ((e2 (* err 2)))
        (declare (type s32 e2))
        (when (> e2 (- 0 dy))
          (setq err (- err dy) x (+ x sx)))
        (when (< e2 dx)
          (setq err (+ err dx) y (+ y sy))))
      (setq steps (+ steps 1))))
  nil)

(defun vec-screen-x (bx)
  (declare (type s32 bx))
  (+ 128 (ash bx -6)))

(defun vec-screen-y (by)
  (declare (type s32 by))
  (- 160 (ash by -6)))

(defun vec-clamp (v lo hi)
  (declare (type s32 v lo hi))
  (cond ((< v lo) lo) ((> v hi) hi) (t v)))

(defun vec-beam-step (dt)
  "integrate Vectrex X/Y deflection over DT 1.5 MHz cycles and rasterize lit segments"
  (declare (type u32 dt))
  (if (= *beam-zero* 0)
      (setq *beam-x* 0 *beam-y* 0)
      (when (= *beam-ramp* 0)
        (let* ((x0 (vec-screen-x *beam-x*))
               (y0 (vec-screen-y *beam-y*))
               (nx (vec-clamp (+ *beam-x* (* *dac-x* (the s32 dt))) -8192 8191))
               (ny (vec-clamp (+ *beam-y* (* *dac-y* (the s32 dt))) -10240 10239))
               (x1 (vec-screen-x nx))
               (y1 (vec-screen-y ny)))
          (declare (type s32 x0 y0 nx ny x1 y1))
          (setq *beam-x* nx *beam-y* ny)
          (when (and (= *beam-blank* 1) (> *dac-z* 0))
            (let ((b (min 255 (* (the u32 *dac-z*) 2))))
              (declare (type u32 b))
              (vec-draw-line x0 y0 x1 y1 (logand b #xFF)))))))
  nil)

(defun vec-pixel (x y)
  "24-bit phosphor-white RGB pixel at (X, Y) in 256x320 Vectrex display"
  (declare (type u32 x y))
  (if (and (< x +screen-w+) (< y +screen-h+))
      (let ((p (mem-read 8 (+ +fb+ (* y +screen-w+) x))))
        (declare (type u8 p))
        (if (= p 0) 0
            (logior (ash p 16) (ash p 8) p)))
      0))
