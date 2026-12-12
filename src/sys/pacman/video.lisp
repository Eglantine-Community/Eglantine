;;;; video.lisp - Namco Z80 224x288 8x8 tilemap, 8 16x16 sprites and BBGGGRRR colour PROM.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.pacman)

(declaim (type (simple-array u8 (32)) *col-prom*)
         (type (simple-array u8 (256)) *pal-prom*)
         (type (simple-array u8 (16)) *spr-pos*)
         (type (simple-array u32 (64512)) *pac-fb*) ; 224 x 288 RGB24
         (type u8 *flip-screen*))

(defparameter *col-prom* (make-array 32 :element-type 'u8 :initial-element 0))
(defparameter *pal-prom* (make-array 256 :element-type 'u8 :initial-element 0))
(defparameter *spr-pos* (make-array 16 :element-type 'u8 :initial-element 0))
(defparameter *pac-fb* (make-array 64512 :element-type 'u32 :initial-element 0))
(defparameter *flip-screen* 0)

;; Classic 32-entry BBGGGRRR colour PROM defaults (black, red, pink, cyan, orange, blue, yellow, white...)
(declaim (type (simple-array u8 (32)) *default-col-prom*))
(defparameter *default-col-prom*
  (make-array 32 :element-type 'u8
              :initial-contents '(#x00 #x07 #xD7 #xF0 #x27 #xC0 #x37 #xFF
                                  #x00 #x38 #x1F #xC7 #xE0 #x3F #xB7 #xDE
                                  #x00 #x05 #xA5 #xB0 #x1D #x80 #x2D #xAD
                                  #x00 #x28 #x15 #x85 #x90 #x2A #x6A #x55)))

(defun pac-init-default-gfx ()
  "initialize default BBGGGRRR colour PROM, 64x4 palette LUT and basic tile/sprite patterns"
  (dotimes (i 32)
    (setf (aref *col-prom* i) (aref *default-col-prom* i)))
  (dotimes (p 64)
    (let ((base (* p 4)))
      (declare (type u16 base))
      (setf (aref *pal-prom* base) 0
            (aref *pal-prom* (+ base 1)) (logand (+ (mod p 7) 1) #x1F)
            (aref *pal-prom* (+ base 2)) (logand (+ (mod (+ p 2) 7) 1) #x1F)
            (aref *pal-prom* (+ base 3)) (logand (+ (mod (+ p 4) 7) 1) #x1F))))
  ;; Tile 0 = blank; Tile 1 = solid colour 1; Tile 2 = solid colour 2; Tile 3 = checkerboard 3
  (dotimes (i 4096) (mem-write 8 (+ +tilerom+ i) 0))
  (dotimes (i 16)
    (mem-write 8 (+ +tilerom+ 16 i) #x0F)  ; tile 1: plane0 = 1 -> ci=1
    (mem-write 8 (+ +tilerom+ 32 i) #xF0)  ; tile 2: plane1 = 1 -> ci=2
    (mem-write 8 (+ +tilerom+ 48 i) #xFF)) ; tile 3: both planes -> ci=3
  ;; Sprite 0 = solid colour 1; Sprite 1 = solid colour 2; Sprite 2 = solid colour 3
  (dotimes (i 4096) (mem-write 8 (+ +sprrom+ i) 0))
  (dotimes (i 64)
    (mem-write 8 (+ +sprrom+ i) #x0F)
    (mem-write 8 (+ +sprrom+ 64 i) #xF0)
    (mem-write 8 (+ +sprrom+ 128 i) #xFF))
  nil)

(defun pac-color-rgb (col-idx)
  "decode 8-bit BBGGGRRR colour PROM entry to 24-bit 0xRRGGBB"
  (declare (type u8 col-idx))
  (let* ((raw (aref *col-prom* (logand col-idx #x1F)))
         (r (ash (* (logand raw 7) 255) -3))
         (g (ash (* (logand (ash raw -3) 7) 255) -3))
         (b (* (logand (ash raw -6) 3) 85)))
    (declare (type u8 raw) (type u32 r g b))
    (logior (ash (min r 255) 16) (ash (min g 255) 8) (min b 255))))

(defun pac-vram-offset (tx ty)
  "authentic Namco 28x36 portrait VRAM offset (000h..3FFh) for tile column TX (0..27), row TY (0..35)"
  (declare (type u16 tx ty))
  (cond
    ((< ty 2)
     (logand (+ #x3C2 (- 27 tx) (* ty 32)) #x3FF))
    ((< ty 34)
     (logand (+ #x040 (* (- 27 tx) 32) (- ty 2)) #x3FF))
    (t
     (logand (+ #x002 (- 27 tx) (* (- ty 34) 32)) #x3FF))))

(defun pac-tile-px (tile px py)
  "fetch 2-bpp pixel (0..3) from 16-byte 8x8 tile TILE at (PX, PY)"
  (declare (type u8 tile px py))
  ;; Authentic 2-bpp Namco layout: bottom half (py 4..7) in bytes 0..7, top half (py 0..3) in bytes 8..15,
  ;; columns right-to-left (7 - px), low nibble = plane 0, high nibble = plane 1.
  (let* ((half (if (< py 4) 8 0))
         (col (- 7 (logand px 7)))
         (row (logand py 3))
         (b (mem-read 8 (+ +tilerom+ (* tile 16) half col)))
         (p0 (if (logbitp row b) 1 0))
         (p1 (if (logbitp (+ row 4) b) 2 0)))
    (declare (type u8 half col row b p0 p1))
    (logior p0 p1)))

(defun pac-spr-px (spr px py)
  "fetch 2-bpp pixel (0..3) from 64-byte 16x16 sprite SPR at (PX, PY)"
  (declare (type u8 spr px py))
  (let* ((strip (cond ((< py 4) 1) ((< py 8) 2) ((< py 12) 3) (t 0)))
         (xblk (if (< px 8) 32 0))
         (col (- 7 (logand px 7)))
         (row (logand py 3))
         (off (+ (* spr 64) xblk (* strip 8) col))
         (b (mem-read 8 (+ +sprrom+ off)))
         (p0 (if (logbitp row b) 1 0))
         (p1 (if (logbitp (+ row 4) b) 2 0)))
    (declare (type u8 strip xblk col row b p0 p1) (type u32 off))
    (logior p0 p1)))

(defun pac-render-frame ()
  "render 224x288 tilemap and 8 hardware 16x16 sprites into *pac-fb*"
  ;; 1. 28x36 8x8 tiles
  (dotimes (ty 36)
    (dotimes (tx 28)
      (let* ((voff (pac-vram-offset tx ty))
             (tile (mem-read 8 (+ +vram+ voff)))
             (pal (logand (mem-read 8 (+ +cram+ voff)) #x3F))
             (pbase (* pal 4)))
        (declare (type u16 voff pbase) (type u8 tile pal))
        (dotimes (py 8)
          (let ((sy (+ (* ty 8) py)))
            (declare (type u32 sy))
            (dotimes (px 8)
              (let* ((sx (+ (* tx 8) px))
                     (ci (pac-tile-px tile px py))
                     (col (aref *pal-prom* (logand (+ pbase ci) #xFF)))
                     (rgb (pac-color-rgb col)))
                (declare (type u32 sx rgb) (type u8 ci col))
                (setf (aref *pac-fb* (+ (* sy +screen-w+) sx)) rgb))))))))
  ;; 2. 8 hardware 16x16 sprites (back-to-front: 7 down to 0)
  (dotimes (k 8)
    (let* ((i (- 7 k))
           (attr (mem-read 8 (+ +ram+ #x3F0 (* i 2))))
           (pal (logand (mem-read 8 (+ +ram+ #x3F1 (* i 2))) #x3F))
           (spr (ash attr -2))
           (fx (if (logbitp 1 attr) 1 0))
           (fy (if (logbitp 0 attr) 1 0))
           (raw-x (aref *spr-pos* (* i 2)))
           (raw-y (aref *spr-pos* (+ (* i 2) 1)))
           (sx0 (- 240 (the s32 raw-x)))
           (sy0 (- 272 (the s32 raw-y)))
           (pbase (* pal 4)))
      (declare (type u8 i attr pal spr fx fy raw-x raw-y)
               (type s32 sx0 sy0) (type u16 pbase))
      (when (and (/= raw-x 0) (/= raw-y 0))
        (dotimes (py 16)
          (let ((dy (+ sy0 py)))
            (declare (type s32 dy))
            (when (and (>= dy 0) (< dy +screen-h+))
              (dotimes (px 16)
                (let ((dx (+ sx0 px)))
                  (declare (type s32 dx))
                  (when (and (>= dx 0) (< dx +screen-w+))
                    (let* ((spx (if (= fx 1) (- 15 px) px))
                           (spy (if (= fy 1) (- 15 py) py))
                           (ci (pac-spr-px spr spx spy)))
                      (declare (type u8 spx spy ci))
                      (when (/= ci 0)
                        (let* ((col (aref *pal-prom* (logand (+ pbase ci) #xFF)))
                               (rgb (pac-color-rgb col)))
                          (declare (type u8 col) (type u32 rgb))
                          (setf (aref *pac-fb* (+ (* (the u32 dy) +screen-w+) (the u32 dx)))
                                rgb)))))))))))))
  nil)

(defun pac-pixel (x y)
  (declare (type u32 x y))
  (if (or (>= x +screen-w+) (>= y +screen-h+))
      0
      (aref *pac-fb* (+ (* y +screen-w+) x))))
