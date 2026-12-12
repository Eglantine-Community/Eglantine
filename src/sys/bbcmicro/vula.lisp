;;;; vula.lisp - BBC Micro Video ULA (FE20h/FE21h) 16-entry palette & 640x256 renderer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.bbcmicro)

(declaim (type (simple-array u32 (8)) *bbc-phys-rgb*)
         (type (simple-array u8 (16)) *vula-pal*)
         (type (simple-array u32 (163840)) *bbc-fb*)
         (type u8 *vula-ctrl*))

;; BBC Micro 8 physical RGB colours (bit 0=Red, bit 1=Green, bit 2=Blue)
(defparameter *bbc-phys-rgb*
  (make-array 8 :element-type 'u32
              :initial-contents
              '(#x000000 #xFF0000 #x00FF00 #xFFFF00
                #x0000FF #xFF00FF #x00FFFF #xFFFFFF)))

(defparameter *vula-pal* (make-array 16 :element-type 'u8 :initial-element 0))
(defparameter *bbc-fb* (make-array 163840 :element-type 'u32 :initial-element 0))
(defparameter *vula-ctrl* #xD8)         ; Mode 1 default: 16 MHz clock, 40 chars/line (320x256 4-col)

(defun vula-reset ()
  (setq *vula-ctrl* #xD8)
  (dotimes (i 16) (setf (aref *vula-pal* i) (logand i 7)))
  ;; Default 4-colour Mode 1 palette: 0=Black, 1=Red, 2=Yellow, 3=White
  (setf (aref *vula-pal* 0) 0 (aref *vula-pal* 2) 1
        (aref *vula-pal* 8) 3 (aref *vula-pal* 10) 7)
  (dotimes (i 163840) (setf (aref *bbc-fb* i) 0))
  nil)

(defun vula-write (reg v)
  "write Video ULA control (REG=0, FE20h) or palette (REG=1, FE21h)"
  (declare (type u8 reg v))
  (if (= (logand reg 1) 0)
      (setq *vula-ctrl* v)
      (let ((logical (ash v -4))
            (phys (logxor (logand v #x07) #x07)))
        (declare (type u8 logical phys))
        (setf (aref *vula-pal* logical) phys)))
  nil)

(defun vula-screen-wrap-size ()
  "decode IC32 bits 5..4 hardware scroll wrap-around size (20K/16K/10K/8K)"
  (case (logand (ash *ic32* -4) 3)
    (0 #x2800) ; 10 KiB (Mode 4/5)
    (1 #x2000) ; 8 KiB
    (2 #x5000) ; 20 KiB (Mode 0/1/2)
    (t #x4000))) ; 16 KiB

(defun vula-render-line (y)
  "render scanline Y (0..255) into 640x256 RGB framebuffer from CRTC MA/RA and 32 KiB RAM"
  (declare (type u16 y))
  (when (< y +screen-h+)
    (let* ((row-off (* y +screen-w+))
           (disp (crtc-disp-p))
           (hdisp (min 80 (crtc-hdisp)))
           (ma *crtc-ma*)
           (ra (logand *crtc-ra* 7))
           (hi-clk (if (logbitp 4 *vula-ctrl*) 1 0))
           (cgrp (logand (ash *vula-ctrl* -2) 3))
           (wrap-sz (vula-screen-wrap-size)))
      (declare (type u32 row-off wrap-sz) (type u16 ma) (type u8 disp hdisp ra hi-clk cgrp))
      (dotimes (x +screen-w+)
        (setf (aref *bbc-fb* (+ row-off x)) 0))
      (when (= disp 1)
        (dotimes (col hdisp)
          (let* ((raw (logior (ash (+ ma col) 3) ra))
                 (vaddr (if (>= raw #x8000) (logand (- raw wrap-sz) #x7FFF) (logand raw #x7FFF)))
                 (b (mem-read 8 (+ +ram+ vaddr))))
            (declare (type u32 raw vaddr) (type u8 b))
            (cond
              ((and (= hi-clk 1) (= cgrp 3))
               ;; Mode 0: 80 bytes/line, 1 bpp (8 pixels/byte, 1x -> 640 px)
               (let ((xb (* col 8)))
                 (declare (type u32 xb))
                 (when (< (+ xb 7) +screen-w+)
                   (dotimes (p 8)
                     (let* ((lcol (if (logbitp (- 7 p) b) 8 0))
                            (rgb (aref *bbc-phys-rgb* (aref *vula-pal* lcol))))
                       (declare (type u8 lcol) (type u32 rgb))
                       (setf (aref *bbc-fb* (+ row-off xb p)) rgb))))))
              ((and (= hi-clk 1) (= cgrp 2))
               ;; Mode 1: 80 bytes/line (40 CRTC chars -> 4 pixels/byte, 2 bpp, 2x -> 640 px)
               ;; Wait: in standard BBC Mode 1, CRTC R1=80 bytes/line -> 4 pixels/byte * 80 = 320 px -> 2x = 640 px!
               (let ((xb (* col 8)))
                 (declare (type u32 xb))
                 (when (< (+ xb 7) +screen-w+)
                   (dotimes (p 4)
                     (let* ((b1 (if (logbitp (- 7 p) b) 8 0))
                            (b0 (if (logbitp (- 3 p) b) 2 0))
                            (rgb (aref *bbc-phys-rgb* (aref *vula-pal* (logior b1 b0)))))
                       (declare (type u8 b1 b0) (type u32 rgb))
                       (setf (aref *bbc-fb* (+ row-off xb (* p 2))) rgb
                             (aref *bbc-fb* (+ row-off xb (* p 2) 1)) rgb))))))
              ((and (= hi-clk 1) (= cgrp 1))
               ;; Mode 2: 80 bytes/line, 4 bpp (2 pixels/byte, 4x -> 640 px)
               (let ((xb (* col 8)))
                 (declare (type u32 xb))
                 (when (< (+ xb 7) +screen-w+)
                   (let* ((l0 (logior (if (logbitp 7 b) 8 0) (if (logbitp 5 b) 4 0)
                                      (if (logbitp 3 b) 2 0) (if (logbitp 1 b) 1 0)))
                          (l1 (logior (if (logbitp 6 b) 8 0) (if (logbitp 4 b) 4 0)
                                      (if (logbitp 2 b) 2 0) (if (logbitp 0 b) 1 0)))
                          (c0 (aref *bbc-phys-rgb* (aref *vula-pal* l0)))
                          (c1 (aref *bbc-phys-rgb* (aref *vula-pal* l1))))
                     (declare (type u8 l0 l1) (type u32 c0 c1))
                     (dotimes (k 4)
                       (setf (aref *bbc-fb* (+ row-off xb k)) c0
                             (aref *bbc-fb* (+ row-off xb 4 k)) c1))))))
              ((and (= hi-clk 0) (= cgrp 2))
               ;; Mode 4: 40 bytes/line, 1 bpp (8 pixels/byte, 2x -> 640 px)
               (let ((xb (* col 16)))
                 (declare (type u32 xb))
                 (when (< (+ xb 15) +screen-w+)
                   (dotimes (p 8)
                     (let* ((lcol (if (logbitp (- 7 p) b) 8 0))
                            (rgb (aref *bbc-phys-rgb* (aref *vula-pal* lcol))))
                       (declare (type u8 lcol) (type u32 rgb))
                       (setf (aref *bbc-fb* (+ row-off xb (* p 2))) rgb
                             (aref *bbc-fb* (+ row-off xb (* p 2) 1)) rgb))))))
              (t
               ;; Mode 5 / fallback: 40 bytes/line, 2 bpp (4 pixels/byte, 4x -> 640 px)
               (let ((xb (* col 16)))
                 (declare (type u32 xb))
                 (when (< (+ xb 15) +screen-w+)
                   (dotimes (p 4)
                     (let* ((b1 (if (logbitp (- 7 p) b) 8 0))
                            (b0 (if (logbitp (- 3 p) b) 2 0))
                            (rgb (aref *bbc-phys-rgb* (aref *vula-pal* (logior b1 b0)))))
                       (declare (type u8 b1 b0) (type u32 rgb))
                       (dotimes (k 4)
                         (setf (aref *bbc-fb* (+ row-off xb (* p 4) k)) rgb)))))))))))))
  nil)

(defun vula-pixel (x y)
  (declare (type u32 x y))
  (if (and (< x +screen-w+) (< y +screen-h+))
      (aref *bbc-fb* (+ (* y +screen-w+) x))
      0))
