;;;; vdg.lisp - Motorola MC6847 Video Display Generator (256x192 SG4 / CG2 / CG3 / CG6 / RG6).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.coco)

;; Authentic 9-colour MC6847 VDG palette:
;;   0=Green, 1=Yellow, 2=Blue, 3=Red, 4=Buff, 5=Cyan, 6=Magenta, 7=Orange, 8=Black
(declaim (type (simple-array u32 (9)) *vdg-pal*))
(defparameter *vdg-pal*
  (make-array 9 :element-type 'u32 :initial-contents
    '(#x00FF00 #xFFFF00 #x0000FF #xFF0000
      #xFFFFFF #x00FFFF #xFF00FF #xFF8000
      #x000000)))

(defun vdg-palette-rgb (idx)
  (declare (type u8 idx))
  (aref *vdg-pal* (min idx 8)))

(defun vdg-pixel (x y)
  "compute 24-bit RGB pixel at (X, Y) in 256x192 MC6847 VDG active display"
  (declare (type u32 x y))
  (when (or (>= x +screen-w+) (>= y +screen-h+))
    (return-from vdg-pixel 0))
  (let* ((ag  (if (logbitp 7 *vdg-ctrl*) 1 0))
         (gm  (logand (ash *vdg-ctrl* -4) 7))
         (css (if (logbitp 3 *vdg-ctrl*) 1 0))
         (pal-off (if (= css 1) 4 0)))
    (declare (type u8 ag gm css pal-off))
    (if (= ag 0)
        ;; Alphanumeric / Semigraphics-4 (32 cols x 16 rows, 8x12 pixels/cell)
        (let* ((col (ash x -3))
               (row (floor y 12))
               (cx (logand x 7))
               (cy (mod y 12))
               (b (mem-read 8 (+ +ram+ (wrap 16 (+ *sam-vbase* (* row 32) col))))))
          (declare (type u32 col row cx cy) (type u8 b))
          (if (logbitp 7 b)
              ;; Semigraphics-4: bits 6:4 = colour (0..7), bits 3:0 = 2x2 quadrants
              (let* ((cidx (logand (ash b -4) 7))
                     (qbit (+ (if (< cx 4) 1 0) (if (< cy 6) 2 0))))
                (declare (type u8 cidx) (type u32 qbit))
                (if (logbitp qbit b) (aref *vdg-pal* cidx) #x000000))
              ;; Text cell background (dark green or black)
              (if (logbitp 6 b) (aref *vdg-pal* pal-off) #x003300)))
        ;; Graphics modes (A/G = 1)
        (case gm
          (7 ; RG6: 256x192 2-colour 1-bpp (32 bytes/row = 6144 bytes)
           (let* ((b (mem-read 8 (+ +ram+ (wrap 16 (+ *sam-vbase* (* y 32) (ash x -3))))))
                  (lit (logbitp (- 7 (logand x 7)) b)))
             (declare (type u8 b))
             (if lit (aref *vdg-pal* pal-off) #x000000)))
          (6 ; CG6: 128x192 4-colour 2-bpp (32 bytes/row = 6144 bytes)
           (let* ((px (ash x -1))
                  (b (mem-read 8 (+ +ram+ (wrap 16 (+ *sam-vbase* (* y 32) (ash px -2))))))
                  (shift (- 6 (* (logand px 3) 2)))
                  (ci (logand (ash b (- 0 shift)) 3)))
             (declare (type u32 px) (type u8 b ci) (type s32 shift))
             (aref *vdg-pal* (+ pal-off ci))))
          (4 ; CG3: 128x96 4-colour 2-bpp (32 bytes/row, 2 scanlines/row = 3072 bytes)
           (let* ((px (ash x -1))
                  (ry (ash y -1))
                  (b (mem-read 8 (+ +ram+ (wrap 16 (+ *sam-vbase* (* ry 32) (ash px -2))))))
                  (shift (- 6 (* (logand px 3) 2)))
                  (ci (logand (ash b (- 0 shift)) 3)))
             (declare (type u32 px ry) (type u8 b ci) (type s32 shift))
             (aref *vdg-pal* (+ pal-off ci))))
          (t ; CG2/default: 128x64 4-colour 2-bpp (32 bytes/row, 3 scanlines/row)
           (let* ((px (ash x -1))
                  (ry (floor y 3))
                  (b (mem-read 8 (+ +ram+ (wrap 16 (+ *sam-vbase* (* ry 32) (ash px -2))))))
                  (shift (- 6 (* (logand px 3) 2)))
                  (ci (logand (ash b (- 0 shift)) 3)))
             (declare (type u32 px ry) (type u8 b ci) (type s32 shift))
             (aref *vdg-pal* (+ pal-off ci))))))))
