;;;; dafb.lisp - Quadra 800 DAFB video controller, 256-entry RAMDAC CLUT and 640x480 renderer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Mapped at $F9800000-$F98003FF (32-bit big-endian registers):
;;;;   +$0000  DAFB_BASE      (VRAM byte offset of display start)
;;;;   +$0004  DAFB_STRIDE    (bytes per scanline; 0 = auto from depth)
;;;;   +$0008  DAFB_DEPTH     (0 = 1bpp mono, 1 = 8bpp CLUT, 2 = 16bpp RGB555, 3 = 32bpp 00RRGGBB)
;;;;   +$000C  DAFB_CTRL      (bit 0 = display enable, bit 1 = VBlank IRQ enable)
;;;;   +$0010  DAFB_IRQ_STAT  (bit 0 = VBlank IRQ pending; write 1 to clear)
;;;;   +$0200  CLUT_ADDR      (write sets CLUT index 0..255 and resets RGB channel to 0)
;;;;   +$0204  CLUT_DATA      (3 sequential writes set R, G, B then auto-increment CLUT index)

(in-package :sys.mac)

(declaim (type u32 *dafb-base* *dafb-stride* *dafb-depth* *dafb-ctrl* *dafb-irq*)
         (type u8 *clut-idx* *clut-chan*)
         (type (simple-array u32 (256)) *dafb-clut*))

(defparameter *dafb-base* 0)
(defparameter *dafb-stride* 0)
(defparameter *dafb-depth* 1)           ; 8bpp default
(defparameter *dafb-ctrl* 1)            ; display enabled
(defparameter *dafb-irq* 0)
(defparameter *clut-idx* 0)
(defparameter *clut-chan* 0)
(defparameter *dafb-clut* (make-array 256 :element-type 'u32 :initial-element 0))

(defun dafb-power-on ()
  (setq *dafb-base* 0
        *dafb-stride* 0
        *dafb-depth* 1
        *dafb-ctrl* 1
        *dafb-irq* 0
        *clut-idx* 0
        *clut-chan* 0)
  ;; Default 256-entry greyscale ramp (index 0 = white, 255 = black, Mac convention)
  (dotimes (i 256)
    (let ((g (- 255 i)))
      (declare (type u8 g))
      (setf (aref *dafb-clut* i) (logior (ash g 16) (ash g 8) g))))
  (dotimes (i (* +screen-w+ +screen-h+))
    (mem-write 32 (+ +screen+ (* 4 i)) 0 :le))
  nil)

(defun dafb-rgb555 (p)
  "convert 16-bit big-endian RGB555 (0RRRRRGGGGGBBBBB) to #x00RRGGBB"
  (declare (type u16 p))
  (let* ((r5 (logand (ash p -10) 31))
         (g5 (logand (ash p -5) 31))
         (b5 (logand p 31))
         (r (logior (ash r5 3) (ash r5 -2)))
         (g (logior (ash g5 3) (ash g5 -2)))
         (b (logior (ash b5 3) (ash b5 -2))))
    (declare (type u8 r5 g5 b5 r g b))
    (logior (ash r 16) (ash g 8) b)))

(defun dafb-read32 (off)
  (declare (type u32 off))
  (case (logand off #x3FC)
    (#x000 *dafb-base*)
    (#x004 *dafb-stride*)
    (#x008 *dafb-depth*)
    (#x00C *dafb-ctrl*)
    (#x010 *dafb-irq*)
    (#x200 *clut-idx*)
    (t 0)))

(defun dafb-write32 (off v)
  (declare (type u32 off v))
  (case (logand off #x3FC)
    (#x000 (setq *dafb-base* (logand v #x000FFFFC)))
    (#x004 (setq *dafb-stride* (logand v #x0000FFFF)))
    (#x008 (setq *dafb-depth* (logand v 3)))
    (#x00C (setq *dafb-ctrl* (logand v 3)))
    (#x010
     (when (/= (logand v 1) 0)
       (setq *dafb-irq* 0)))
    (#x200
     (setq *clut-idx* (logand v #xFF)
           *clut-chan* 0))
    (#x204
     (let* ((idx *clut-idx*)
            (cur (aref *dafb-clut* idx))
            (c (logand v #xFF)))
       (declare (type u8 idx c) (type u32 cur))
       (cond
         ((= *clut-chan* 0)
          (setf (aref *dafb-clut* idx) (logior (logand cur #x00FFFF) (ash c 16)))
          (setq *clut-chan* 1))
         ((= *clut-chan* 1)
          (setf (aref *dafb-clut* idx) (logior (logand cur #xFF00FF) (ash c 8)))
          (setq *clut-chan* 2))
         (t
          (setf (aref *dafb-clut* idx) (logior (logand cur #xFFFF00) c))
          (setq *clut-chan* 0
                *clut-idx* (wrap 8 (+ idx 1))))))))
  nil)

(defun dafb-vram8 (off)
  (declare (type u32 off))
  (if (< off +vram-size+) (mem-read 8 (+ +vram+ off)) 0))

(defun dafb-vram16 (off)
  (declare (type u32 off))
  (if (< (+ off 1) +vram-size+)
      (logior (ash (mem-read 8 (+ +vram+ off)) 8)
              (mem-read 8 (+ +vram+ off 1)))
      0))

(defun dafb-vram32 (off)
  (declare (type u32 off))
  (if (< (+ off 3) +vram-size+)
      (logior (ash (mem-read 8 (+ +vram+ off)) 24)
              (ash (mem-read 8 (+ +vram+ off 1)) 16)
              (ash (mem-read 8 (+ +vram+ off 2)) 8)
              (mem-read 8 (+ +vram+ off 3)))
      0))

(defun dafb-put-pixel (x y rgb)
  (declare (type u32 x y rgb))
  (mem-write 32 (+ +screen+ (* 4 (+ x (* +screen-w+ y)))) rgb :le)
  nil)

(defun dafb-render-frame ()
  "scan out 640x480 from DAFB VRAM according to *DAFB-DEPTH* and *DAFB-CLUT*"
  (if (= (logand *dafb-ctrl* 1) 0)
      (dotimes (i (* +screen-w+ +screen-h+))
        (mem-write 32 (+ +screen+ (* 4 i)) 0 :le))
      (let* ((d *dafb-depth*)
             (stride (if (/= *dafb-stride* 0)
                         *dafb-stride*
                         (case d (0 80) (1 640) (2 1280) (t 2560)))))
        (declare (type u32 d stride))
        (dotimes (y +screen-h+)
          (let ((row (+ *dafb-base* (* y stride))))
            (declare (type u32 row))
            (cond
              ;; 1bpp monochrome (MSB first, 0 = white, 1 = black)
              ((= d 0)
               (dotimes (bx 80)
                 (let ((b (dafb-vram8 (+ row bx)))
                       (x0 (* bx 8)))
                   (declare (type u8 b) (type u32 x0))
                   (dotimes (k 8)
                     (let ((bit (logand (ash b (- k 7)) 1)))
                       (declare (type u8 bit))
                       (dafb-put-pixel (+ x0 k) y (if (= bit 1) #x000000 #xFFFFFF)))))))
              ;; 8bpp CLUT
              ((= d 1)
               (dotimes (x +screen-w+)
                 (dafb-put-pixel x y (aref *dafb-clut* (dafb-vram8 (+ row x))))))
              ;; 16bpp big-endian RGB555
              ((= d 2)
               (dotimes (x +screen-w+)
                 (dafb-put-pixel x y (dafb-rgb555 (dafb-vram16 (+ row (* x 2)))))))
              ;; 32bpp big-endian 00RRGGBB
              (t
               (dotimes (x +screen-w+)
                 (dafb-put-pixel x y (logand (dafb-vram32 (+ row (* x 4))) #xFFFFFF)))))))))
  nil)
