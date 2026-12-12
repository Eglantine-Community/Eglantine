;;;; uvi.lisp - Signetics 2637 UVI 128x208 8-colour tile, UDG and 4-sprite renderer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.arcadia)

(declaim (type (simple-array u32 (8)) *uvi-pal*)
         (type (simple-array u8 (256)) *uvi-font*)
         (type (simple-array u32 (26624)) *uvi-fb*)) ; 128 * 208

;; Signetics 2637 8-colour RGB palette (inverted 3-bit BGR: 0=White .. 7=Black)
(defparameter *uvi-pal*
  (make-array 8 :element-type 'u32
              :initial-contents
              '(#xFFFFFF #xFFFF00 #x00FFFF #x00E000
                #xFF00FF #xE00000 #x0000E0 #x000000)))

;; Built-in 8x8 glyph subset (32 glyphs x 8 bytes: 0=blank, 1=solid, 2=checker, 3=frame,
;; 4=stripes, 5..14=digits 0..9, 15..31=letters & symbols)
(defparameter *uvi-font*
  (make-array 256 :element-type 'u8
              :initial-contents
              '(;; 0: blank
                #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
                ;; 1: solid block
                #xFF #xFF #xFF #xFF #xFF #xFF #xFF #xFF
                ;; 2: checkerboard
                #xAA #x55 #xAA #x55 #xAA #x55 #xAA #x55
                ;; 3: box frame
                #xFF #x81 #x81 #x81 #x81 #x81 #x81 #xFF
                ;; 4: horizontal bars
                #xFF #x00 #xFF #x00 #xFF #x00 #xFF #x00
                ;; 5: '0'
                #x3C #x66 #x6E #x76 #x66 #x66 #x3C #x00
                ;; 6: '1'
                #x18 #x38 #x18 #x18 #x18 #x18 #x7E #x00
                ;; 7: '2'
                #x3C #x66 #x06 #x1C #x30 #x60 #x7E #x00
                ;; 8: '3'
                #x3C #x66 #x06 #x1C #x06 #x66 #x3C #x00
                ;; 9: '4'
                #x0C #x1C #x3C #x6C #x7E #x0C #x0C #x00
                ;; 10: '5'
                #x7E #x60 #x7C #x06 #x06 #x66 #x3C #x00
                ;; 11: '6'
                #x3C #x60 #x7C #x66 #x66 #x66 #x3C #x00
                ;; 12: '7'
                #x7E #x06 #x0C #x18 #x30 #x30 #x30 #x00
                ;; 13: '8'
                #x3C #x66 #x66 #x3C #x66 #x66 #x3C #x00
                ;; 14: '9'
                #x3C #x66 #x66 #x3E #x06 #x0C #x38 #x00
                ;; 15: 'A'
                #x18 #x3C #x66 #x7E #x66 #x66 #x66 #x00
                ;; 16: 'B'
                #x7C #x66 #x66 #x7C #x66 #x66 #x7C #x00
                ;; 17: 'C'
                #x3C #x66 #x60 #x60 #x60 #x66 #x3C #x00
                ;; 18: 'D'
                #x78 #x6C #x66 #x66 #x66 #x6C #x78 #x00
                ;; 19: 'E'
                #x7E #x60 #x60 #x7C #x60 #x60 #x7E #x00
                ;; 20: 'F'
                #x7E #x60 #x60 #x7C #x60 #x60 #x60 #x00
                ;; 21: diamond
                #x18 #x3C #x7E #xFF #xFF #x7E #x3C #x18
                ;; 22: cross
                #x18 #x18 #x18 #xFF #xFF #x18 #x18 #x18
                ;; 23: diagonal
                #x81 #x42 #x24 #x18 #x18 #x24 #x42 #x81
                ;; 24..31: geometric tiles
                #xF0 #xF0 #xF0 #xF0 #x0F #x0F #x0F #x0F
                #x0F #x0F #x0F #x0F #xF0 #xF0 #xF0 #xF0
                #xFF #xFF #x00 #x00 #x00 #x00 #xFF #xFF
                #xC3 #xC3 #xC3 #xC3 #xC3 #xC3 #xC3 #xC3
                #x3C #x7E #xFF #xFF #xFF #xFF #x7E #x3C
                #x18 #x3C #x7E #x18 #x18 #x18 #x18 #x00
                #x00 #x18 #x18 #x18 #x7E #x3C #x18 #x00
                #xFF #xC3 #xA5 #x99 #x99 #xA5 #xC3 #xFF)))

(defparameter *uvi-fb* (make-array 26624 :element-type 'u32 :initial-element 0))

(defun arc-uvi-reset ()
  (dotimes (i 26624) (setf (aref *uvi-fb* i) 0))
  nil)

(defun uvi-tile-row (code row)
  "fetch 8-pixel bitmap row (0..7) for tile CODE: bit 6 set -> UDG 0..7 at 1980h-19BFh"
  (declare (type u8 code) (type u32 row))
  (if (/= (logand code #x40) 0)
      (mem-read 8 (+ +uvi-ram+ #x180 (ash (logand code 7) 3) (logand row 7)))
      (aref *uvi-font* (+ (ash (logand code #x1F) 3) (logand row 7)))))

(defun arc-uvi-render ()
  "render 128x208 Arcadia 2001 frame (16x13/26 tile grid + 4 UDG sprites)"
  (let* ((r-bg (mem-read 8 (+ +uvi-ram+ #xF8)))
         (r-fg (mem-read 8 (+ +uvi-ram+ #xF9)))
         (r-ctl (mem-read 8 (+ +uvi-ram+ #xFD)))
         (hi-res (/= (logand r-bg #x80) 0))
         (bg-rgb (aref *uvi-pal* (logand r-bg 7)))
         (fg-rgb (aref *uvi-pal* (logand r-fg 7)))
         (spr01-rgb (aref *uvi-pal* (logand (ash r-bg -3) 7)))
         (spr23-rgb (aref *uvi-pal* (logand (ash r-fg -3) 7)))
         (dbl-spr (/= (logand r-ctl 2) 0))
         (coll 0))
    (declare (type u8 r-bg r-fg r-ctl coll) (type u32 bg-rgb fg-rgb spr01-rgb spr23-rgb))
    ;; 1. Render 16x26 (or doubled 16x13) tilemap
    (dotimes (y +screen-h+)
      (let* ((trow (if hi-res (ash y -3) (ash y -4)))
             (py (if hi-res (logand y 7) (logand (ash y -1) 7)))
             (base-off (if (< trow 13)
                           (* trow 16)
                           (+ #x200 (* (- trow 13) 16))))
             (yoff (* y +screen-w+)))
        (declare (type u32 trow py base-off yoff))
        (dotimes (col 16)
          (let* ((code (mem-read 8 (+ +uvi-ram+ base-off col)))
                 (bits (uvi-tile-row code py))
                 ;; Tile bit 7 overrides colour to palette index (code >> 4) & 7 if set
                 (c-fg (if (/= (logand code #x80) 0)
                           (aref *uvi-pal* (logand (ash code -4) 7))
                           fg-rgb))
                 (x0 (ash col 3)))
            (declare (type u8 code bits) (type u32 c-fg x0))
            (dotimes (px 8)
              (let ((on (/= (logand bits (ash #x80 (- (the s32 px)))) 0)))
                (setf (aref *uvi-fb* (+ yoff x0 px)) (if on c-fg bg-rgb))))))))
    ;; 2. Overlay 4 hardware 8x8 sprites (UDG 0..3 at 1980h..199Fh; Y/X at 18F0h..18F7h)
    (dotimes (s 4)
      (let* ((sy (mem-read 8 (+ +uvi-ram+ #xF0 (ash s 1))))
             (sx (mem-read 8 (+ +uvi-ram+ #xF1 (ash s 1))))
             (sh (if dbl-spr 16 8))
             (srgb (if (< s 2) spr01-rgb spr23-rgb)))
        (declare (type u32 sy sx sh srgb))
        (when (and (< sy +screen-h+) (< sx +screen-w+) (/= sy #xFF))
          (dotimes (dy sh)
            (let ((yy (+ sy dy)))
              (declare (type u32 yy))
              (when (< yy +screen-h+)
                (let* ((gy (if dbl-spr (ash dy -1) dy))
                       (bits (mem-read 8 (+ +uvi-ram+ #x180 (ash s 3) gy)))
                       (yoff (* yy +screen-w+)))
                  (declare (type u32 gy yoff) (type u8 bits))
                  (dotimes (dx 8)
                    (let ((xx (+ sx dx)))
                      (declare (type u32 xx))
                      (when (and (< xx +screen-w+)
                                 (/= (logand bits (ash #x80 (- (the s32 dx)))) 0))
                        (when (/= (aref *uvi-fb* (+ yoff xx)) bg-rgb)
                          (setq coll (logior coll (ash 1 s))))
                        (setf (aref *uvi-fb* (+ yoff xx)) srgb)))))))))))
    ;; Latch collision bits into 18FFh low nibble
    (mem-write 8 (+ +uvi-ram+ #xFF)
               (logior (if (/= *vblank-flag* 0) #x80 0) (logand coll #x0F))))
  nil)

(defun arc-uvi-pixel (x y)
  (declare (type u32 x y))
  (if (and (< x +screen-w+) (< y +screen-h+))
      (aref *uvi-fb* (+ (* y +screen-w+) x))
      0))
