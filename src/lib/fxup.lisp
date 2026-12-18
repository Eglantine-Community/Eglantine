;;;; fxup.lisp - the FidelityFX upscaler's CPU passes on RGBA8 images in guest memory: the 4x4 Lanczos upscale with the jitter, and the sharpening.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; THE PROVENANCE, PLAINLY. This file is a port of Blackwall's CPU passes of the FidelityFX upscaler, not an
;;;; original work. The source is Blackwall (blackwall-core), commit 04b83c3 (2026-12-17), GPL-3.0-or-later
;;;; (its LICENSE; its shims' SPDX line, src/shims/ffx_upscaler_shim.cpp), cited as [BLACKWALL2] in docs/refs.md.
;;;; The functions ported are Lanczos2, SpatialUpscaleCpu, ApplyRcas and Fnv1aBytes, which the shim runs on every
;;;; host that has no D3D12 device (on the Xbox, the only path). The arithmetic, the control flow and the order of
;;;; each float operation follow the shim step by step, rewritten in the static subset (docs/lisp.md) with the IEEE
;;;; primitives of float.lisp. Blackwall is GPL-3.0-or-later, so the port is licence-compatible with this tree.
;;;; The copyright holders are the Blackwall contributors as named in that commit's history; the copyright line of
;;;; each Blackwall file is kept there, not copied here. The maintainer decided this basis (open question (a) of the
;;;; PR, answered b): the file must not merge into a release until the PR is merged with that decision recorded.
;;;;
;;;; Arithmetic: every value is an IEEE binary32 bit pattern, each operation rounded to nearest-even as C's float
;;;; arithmetic is on x64 (SSE, no contraction). The integer steps are std::floor (:rdn), std::lround (:rna) and the
;;;; clamps of the shim. sin is core's FSIN (the host's sin on the float): not known to be bit-identical to the
;;;; shim's sinf on every host *(unverified)*. A last-bit difference changes an 8-bit result only at a rounding tie.
;;;;
;;;; Entry points (guest addresses u64, sizes and pixel coordinates u32 unless said):
;;;; - (fxu-spatial src rw rh uw uh jx jy out): the upscale of the RW x RH image at SRC to the UW x UH image at OUT,
;;;;   with the jitter JX, JY (binary32 bits). Writes OUT only.
;;;; - (fxu-rcas img uw uh sharp): the sharpening of the UW x UH image at IMG, in place, in the shim's raster order
;;;;   (the up and left neighbours are read after they were written). SHARP (binary32 bits) <= 0 does nothing. At
;;;;   SHARP 1.0 the division is 0/0 on a flat area: the caller (src/os/xbox/hle/xffx.lisp) refuses that case, so this
;;;;   pass is never asked for it.
;;;; - (fxu-fnv addr n): FNV-1a, 64 bits, of the N bytes at ADDR (the shim's frame hash).

(in-package :lib)

(defconstant +fxu-fnv-basis+ 14695981039346656037)
(defconstant +fxu-fnv-prime+ 1099511628211)

(defun fxu-clamp-i (v lo hi)
  "std::clamp of the integer V to [LO, HI]"
  (declare (type (signed-byte 32) v lo hi))
  (cond ((< v lo) lo) ((> v hi) hi) (t v)))

(defun fxu-clamp-f (v lo hi)
  "std::clamp(V, LO, HI) of binary32 bits: (v < lo) ? lo : (hi < v) ? hi : v"
  (declare (type u32 v lo hi))
  (cond ((= (flt :f32 v lo) 1) lo)
        ((= (flt :f32 hi v) 1) hi)
        (t v)))

(defun fxu-byte (v)
  "std::clamp(std::lround(V), 0, 255) of binary32 bits V, as a byte"
  (declare (type u32 v))
  (fcvt-to-int :f32 :rna v 0 255))

(defun fxu-lanczos2 (x)
  "Lanczos2(X), binary32 bits: 1 at |X| < 1e-5, 0 at |X| >= 2, else sinc(px) * sinc(px / 2) with px = pi |X|"
  (declare (type u32 x))
  (let ((ax (fabs :f32 x)))
    (declare (type u32 ax))
    (cond ((= (flt :f32 ax (fconst :f32 1.0e-5)) 1) (fconst :f32 1.0))
          ((= (fle :f32 (fconst :f32 2.0) ax) 1) 0)
          (t (let* ((px (fmul :f32 :rne (fconst :f32 3.14159265358979323846) ax))
                    (hx (fmul :f32 :rne px (fconst :f32 0.5)))
                    (a (fdiv :f32 :rne (fsin :f32 px) px))
                    (b (fdiv :f32 :rne (fsin :f32 hx) hx)))
               (declare (type u32 px hx a b))
               (fmul :f32 :rne a b))))))

(defun fxu-tap (d f)
  "Lanczos2 (float(D) - F), binary32 bits: the weight of the tap at offset D from the fraction F"
  (declare (type (signed-byte 32) d) (type u32 f))
  (fxu-lanczos2 (fsub :f32 :rne (int-to-f :f32 :rne d) f)))

(defun fxu-off (x y w)
  "the pixel index y * w + x, in 64 bits"
  (declare (type u64 x y w))
  (+ (* y w) x))

(defun fxu-coord (y uh jit h)
  "((y + 0.5) * h / uh) - 0.5 + jit: the source coordinate of the output pixel Y, binary32 bits"
  (declare (type u32 y uh h jit))
  (let* ((c (fmul :f32 :rne (fadd :f32 :rne (int-to-f :f32 :rne y) (fconst :f32 0.5)) (int-to-f :f32 :rne h)))
         (q (fdiv :f32 :rne c (int-to-f :f32 :rne uh))))
    (declare (type u32 c q))
    (fadd :f32 :rne (fsub :f32 :rne q (fconst :f32 0.5)) jit)))

(defun fxu-sample (src rw rh sx sy c)
  "channel C of the pixel (SX, SY) of the RW x RH RGBA8 image at SRC, the coordinates clamped to the image"
  (declare (type u64 src) (type u32 rw rh c) (type (signed-byte 32) sx sy))
  (let* ((cx (wrap 32 (fxu-clamp-i sx 0 (- rw 1))))
         (cy (wrap 32 (fxu-clamp-i sy 0 (- rh 1)))))
    (declare (type u32 cx cy))
    (mem-read 8 (+ src (* 4 (fxu-off cx cy rw)) c))))

(defun fxu-spatial (src rw rh uw uh jx jy out)
  "the upscale of the RW x RH RGBA8 image at SRC to the UW x UH image at OUT, with the jitter JX, JY (binary32)"
  (declare (type u64 src out) (type u32 rw rh uw uh jx jy))
  (let ((wy (make-array 4 :element-type 'u32 :initial-element 0))
        (wx (make-array 4 :element-type 'u32 :initial-element 0))
        (acc (make-array 4 :element-type 'u32 :initial-element 0))
        (lo (make-array 4 :element-type 'u32 :initial-element 0))
        (hi (make-array 4 :element-type 'u32 :initial-element 0)))
    (declare (type (simple-array u32 (4)) wy wx acc lo hi))
    (dotimes (y uh)
      (let* ((gy (fxu-coord y uh jy rh))
             (iy (fcvt-to-int :f32 :rdn gy -1073741824 1073741824))
             (fy (fsub :f32 :rne gy (int-to-f :f32 :rne iy))))
        (declare (type u32 gy fy) (type (signed-byte 32) iy))
        (dotimes (k 4)
          (setf (aref wy k) (fxu-tap (- k 1) fy)))
        (dotimes (x uw)
          (let* ((gx (fxu-coord x uw jx rw))
                 (ix (fcvt-to-int :f32 :rdn gx -1073741824 1073741824))
                 (fx (fsub :f32 :rne gx (int-to-f :f32 :rne ix)))
                 (wsum 0))
            (declare (type u32 gx fx wsum) (type (signed-byte 32) ix))
            (dotimes (k 4)
              (setf (aref wx k) (fxu-tap (- k 1) fx)))
            (dotimes (c 4)
              (setf (aref acc c) 0 (aref lo c) (fconst :f32 255.0) (aref hi c) 0))
            ;; the taps, dy outer and dx inner, summed in the shim's order
            (dotimes (ky 4)
              (let ((dy (- ky 1)))
                (declare (type (signed-byte 32) dy))
                (dotimes (kx 4)
                  (let* ((dx (- kx 1))
                         (w (fmul :f32 :rne (aref wy ky) (aref wx kx)))
                         (inside (and (>= dx 0) (<= dx 1) (>= dy 0) (<= dy 1))))
                    (declare (type (signed-byte 32) dx) (type u32 w))
                    (setq wsum (fadd :f32 :rne wsum w))
                    (dotimes (c 4)
                      (let ((v (int-to-f :f32 :rne (fxu-sample src rw rh (+ ix dx) (+ iy dy) c))))
                        (declare (type u32 v))
                        (setf (aref acc c) (fadd :f32 :rne (aref acc c) (fmul :f32 :rne v w)))
                        (when inside
                          (when (= (flt :f32 v (aref lo c)) 1) (setf (aref lo c) v))
                          (when (= (flt :f32 (aref hi c) v) 1) (setf (aref hi c) v)))))))))
            (let ((inv (if (= (flt :f32 (fconst :f32 1.0e-6) (fabs :f32 wsum)) 1)
                           (fdiv :f32 :rne (fconst :f32 1.0) wsum)
                           (fconst :f32 1.0))))
              (declare (type u32 inv))
              (dotimes (c 4)
                ;; the deringing clamp to the min and max of the 2x2 neighbourhood
                (let ((value (fxu-clamp-f (fmul :f32 :rne (aref acc c) inv) (aref lo c) (aref hi c))))
                  (declare (type u32 value))
                  (mem-write 8 (+ out (* 4 (fxu-off x y uw)) c) (fxu-byte value))))))))))
  nil)

(defun fxu-px (img uw uh x y c)
  "channel C of the pixel (X, Y) of the UW x UH RGBA8 image at IMG as binary32 bits, the coordinates clamped"
  (declare (type u64 img) (type u32 uw uh c) (type (signed-byte 32) x y))
  (let* ((cx (wrap 32 (fxu-clamp-i x 0 (- uw 1))))
         (cy (wrap 32 (fxu-clamp-i y 0 (- uh 1)))))
    (declare (type u32 cx cy))
    (int-to-f :f32 :rne (mem-read 8 (+ img (* 4 (fxu-off cx cy uw)) c)))))

(defun fxu-rcas (img uw uh sharp)
  "the RCAS sharpening of the UW x UH RGBA8 image at IMG, in place, with the sharpness SHARP (binary32 bits)"
  (declare (type u64 img) (type u32 uw uh sharp))
  (unless (= (fle :f32 sharp (fconst :f32 0.0)) 1)
    (let ((limit (fmul :f32 :rne (fconst :f32 0.25) sharp))
          (taps (make-array 5 :element-type 'u32 :initial-element 0)))
      (declare (type u32 limit) (type (simple-array u32 (5)) taps))
      (dotimes (y uh)
        (dotimes (x uw)
          (dotimes (c 3)
            (let* ((xi (wrap 32 x)) (yi (wrap 32 y))
                   (e (fxu-px img uw uh xi yi c))
                   (n (fxu-px img uw uh xi (- yi 1) c))
                   (s (fxu-px img uw uh xi (+ yi 1) c))
                   (w (fxu-px img uw uh (- xi 1) yi c))
                   (ea (fxu-px img uw uh (+ xi 1) yi c))
                   (mn e)
                   (mx e))
              (declare (type (signed-byte 32) xi yi) (type u32 e n s w ea mn mx))
              ;; std::min and std::max over the five taps (the centre and its four neighbours)
              (setf (aref taps 0) e (aref taps 1) n (aref taps 2) s (aref taps 3) w (aref taps 4) ea)
              (dotimes (k 5)
                (let ((v (aref taps k)))
                  (declare (type u32 v))
                  (when (= (flt :f32 v mn) 1) (setq mn v))
                  (when (= (flt :f32 mx v) 1) (setq mx v))))
              (let* ((room (fsub :f32 :rne (fconst :f32 255.0) mx))
                     (m1 (if (= (flt :f32 room mn) 1) room mn))
                     (spread (fsub :f32 :rne mx mn))
                     (m2 (if (= (flt :f32 spread (fconst :f32 1.0)) 1) (fconst :f32 1.0) spread))
                     (q (fxu-clamp-f (fdiv :f32 :rne m1 m2) 0 (fconst :f32 1.0)))
                     (lobe (fmul :f32 :rne q (fneg :f32 limit)))
                     (sum (fadd :f32 :rne (fadd :f32 :rne (fadd :f32 :rne n s) w) ea))
                     (num (fadd :f32 :rne e (fmul :f32 :rne lobe sum)))
                     (den (fadd :f32 :rne (fconst :f32 1.0) (fmul :f32 :rne (fconst :f32 4.0) lobe)))
                     (sharpened (fdiv :f32 :rne num den)))
                (declare (type u32 room m1 spread m2 q lobe sum num den sharpened))
                (mem-write 8 (+ img (* 4 (fxu-off (wrap 32 x) (wrap 32 y) uw)) c) (fxu-byte sharpened)))))))))
  nil)

(defun fxu-fnv (addr n)
  "the FNV-1a hash (64 bits) of the N bytes at ADDR"
  (declare (type u64 addr n))
  (let ((h +fxu-fnv-basis+))
    (declare (type u64 h))
    (dotimes (i n)
      (setq h (wrap 64 (* (logxor h (mem-read 8 (+ addr i))) +fxu-fnv-prime+))))
    h))
