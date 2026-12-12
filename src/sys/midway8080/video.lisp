;;;; video.lisp - Midway 8080 1-bpp VRAM rotated 90 degrees CCW to 224x256 portrait RGB.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; VRAM at 2400h-3FFFh (offset 0400h-1FFFh in +RAM+) holds 224 columns x 32 bytes
;;;; (256 bits per column, LSB = bottom of portrait screen, MSB = top).
;;;; Portrait pixel (x, y) for x in 0..223, y in 0..255 reads bit (7 - (y & 7))
;;;; of VRAM[x * 32 + ((255 - y) >> 3)] -> equivalently bit ((255 - y) & 7).

(in-package :sys.midway8080)

(defun mw-pixel-colour (x y)
  "lit pixel RGB colour at portrait (X, Y): pure white or optional classic colour-gel overlay"
  (declare (type u32 x y))
  (if (= *overlay* 0)
      #xFFFFFF
      (cond
        ((and (>= y 32) (< y 64)) #xFF3838)
        ((and (>= y 184) (< y 240)) #x38FF58)
        ((and (>= y 240) (>= x 16) (< x 134)) #x38FF58)
        (t #xFFFFFF))))

(defun mw-render-frame ()
  "rotate 7 KiB 1-bpp VRAM (2400h-3FFFh) 90 degrees CCW into 224x256 portrait *SCREEN*"
  (dotimes (col +screen-w+)
    (let ((vbase (+ +ram+ #x0400 (* col 32))))
      (declare (type u32 vbase))
      (dotimes (byte-i 32)
        (let ((vbyte (mem-read 8 (+ vbase byte-i)))
              (y-base (- 255 (* byte-i 8))))
          (declare (type u8 vbyte) (type u32 y-base))
          (dotimes (b 8)
            (let* ((y (- y-base b))
                   (rgb (if (logbitp b vbyte) (mw-pixel-colour col y) #x000000)))
              (declare (type u32 y rgb))
              (mem-write 32 (+ +screen+ (* 4 (+ col (* y +screen-w+)))) rgb :le)))))))
  nil)
