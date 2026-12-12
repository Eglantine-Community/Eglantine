;;;; ppu.lisp - CPS-A/B custom 384x224 PPU: 12-bit+brightness palette, Scroll1/2/3 & OBJ sprites.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; CPS-A registers (800100h-80013Fh, 32 words):
;;;;   00h OBJ base, 02h Scroll1 base, 04h Scroll2 base, 06h Scroll3 base,
;;;;   08h RowScroll base, 0Ah Palette base (all shifted left by 8 into 192 KiB GFX RAM),
;;;;   0Ch/0Eh Scroll1 X/Y, 10h/12h Scroll2 X/Y, 14h/16h Scroll3 X/Y, 22h Video Control.
;;;; CPS-B registers (800140h-80017Fh, 32 words):
;;;;   26h Layer Control (bit 1=OBJ, bit 2=Scroll1, bit 3=Scroll2, bit 4=Scroll3),
;;;;   28h Palette Control, 2Ah/2Ch 16x16 unsigned multiplier inputs, 2Eh/30h product.
;;;;
;;;; GFX ROM tiles use 4-bpp packed nibbles (high nibble = left pixel, low nibble = right pixel;
;;;; colour index 15 = transparent): 32 bytes/8x8, 128 bytes/16x16, 512 bytes/32x32.

(in-package :sys.cps1)

(declaim (type (simple-array u16 (32)) *cps-a* *cps-b*)
         (type (simple-array u32 (86016)) *cps-fb*))

(defparameter *cps-a* (make-array 32 :element-type 'u16 :initial-element 0))
(defparameter *cps-b* (make-array 32 :element-type 'u16 :initial-element 0))
(defparameter *cps-fb* (make-array 86016 :element-type 'u32 :initial-element 0))

(defun cps-ppu-power-on ()
  (dotimes (i 32)
    (setf (aref *cps-a* i) 0 (aref *cps-b* i) 0))
  ;; Default layer control (reg 13h = offset 26h): enable OBJ + Scroll1 + Scroll2 + Scroll3
  (setf (aref *cps-b* #x13) #x001E)
  (dotimes (i #x30000) (mem-write 8 (+ +gfxram+ i) 0))
  (dotimes (i 86016) (setf (aref *cps-fb* i) 0))
  nil)

(defun gfxram-read16 (off)
  "big-endian 16-bit read from 192 KiB CPS GFX RAM at byte offset OFF"
  (declare (type u32 off))
  (let ((a (if (< off #x30000) off (mod off #x30000))))
    (declare (type u32 a))
    (logior (ash (mem-read 8 (+ +gfxram+ a)) 8)
            (mem-read 8 (+ +gfxram+ (logand (+ a 1) #x3FFFF))))))

(defun cps-base-off (reg-idx)
  "decode CPS-A base register REG-IDX to byte offset inside 192 KiB GFX RAM"
  (declare (type u8 reg-idx))
  (let ((raw (ash (logand (aref *cps-a* reg-idx) #x03FF) 8)))
    (declare (type u32 raw))
    (if (< raw #x30000) raw (mod raw #x30000))))

(defun cps-pal-rgb (pal-base pal-idx col-idx)
  "decode 16-bit CPS-1 palette entry (4-bit brightness + 4-bit R/G/B) to #x00RRGGBB"
  (declare (type u32 pal-base) (type u16 pal-idx) (type u8 col-idx))
  (let* ((off (+ pal-base (ash (+ (ash pal-idx 4) col-idx) 1)))
         (w (gfxram-read16 off))
         (br (+ 16 (logand (ash w -12) #x0F)))
         (r (min 255 (ash (* (logand (ash w -8) #x0F) br) -1)))
         (g (min 255 (ash (* (logand (ash w -4) #x0F) br) -1)))
         (b (min 255 (ash (* (logand w #x0F) br) -1))))
    (declare (type u32 off r g b) (type u16 w) (type u8 br))
    (logior (ash r 16) (ash g 8) b)))

(defun cps-gfx-pix (tile-byte-off px py stride-bytes)
  "read 4-bpp packed pixel at (PX, PY) inside GFX ROM tile starting at TILE-BYTE-OFF"
  (declare (type u32 tile-byte-off px py stride-bytes))
  (let ((addr (+ tile-byte-off (* py stride-bytes) (ash px -1))))
    (declare (type u32 addr))
    (if (and (> *gfx-size* 0) (< addr *gfx-size*))
        (let ((b (mem-read 8 (+ +gfxrom+ addr))))
          (declare (type u8 b))
          (if (= (logand px 1) 0) (ash b -4) (logand b #x0F)))
        15)))

(defun cps-draw-scroll (pal-base map-base sx sy tile-sz stride-bytes pal-page)
  "render a 64x64 CPS scroll layer (tile-sz = 8, 16 or 32)"
  (declare (type u32 pal-base map-base tile-sz stride-bytes) (type u16 sx sy pal-page))
  (let ((tshift (case tile-sz (8 3) (16 4) (t 5)))
        (tmask (- tile-sz 1))
        (tile-bytes (* tile-sz stride-bytes)))
    (declare (type u8 tshift) (type u32 tmask tile-bytes))
    (dotimes (y +screen-h+)
      (let* ((wy (+ y sy))
             (ty (logand (ash wy (- tshift)) 63))
             (py (logand wy tmask))
             (row-off (* y +screen-w+)))
        (declare (type u32 wy ty py row-off))
        (dotimes (x +screen-w+)
          (let* ((wx (+ x sx))
                 (tx (logand (ash wx (- tshift)) 63))
                 ;; CPS scroll maps are column-major: ((tx & 63) * 64 + (ty & 63)) * 4
                 (eoff (+ map-base (ash (+ (ash tx 6) ty) 2)))
                 (code (gfxram-read16 eoff))
                 (attr (gfxram-read16 (+ eoff 2)))
                 (px0 (logand wx tmask))
                 (px (if (logbitp 5 attr) (- tmask px0) px0))
                 (pyf (if (logbitp 6 attr) (- tmask py) py))
                 (c (cps-gfx-pix (* code tile-bytes) px pyf stride-bytes)))
            (declare (type u32 wx tx eoff px0 px pyf) (type u16 code attr) (type u8 c))
            (when (< c 15)
              (let ((pidx (+ pal-page (logand attr #x1F))))
                (declare (type u16 pidx))
                (setf (aref *cps-fb* (+ row-off x)) (cps-pal-rgb pal-base pidx c)))))))))
  nil)

(defun cps-draw-objs (pal-base obj-base)
  "render CPS-1 16x16 hardware sprites (OBJ table in GFX RAM, 4 words/entry, FF00h end marker)"
  (declare (type u32 pal-base obj-base))
  (let ((done 0))
    (declare (type u8 done))
    (dotimes (i 256)
      (when (= done 0)
        (let* ((eoff (+ obj-base (ash i 3)))
               (wx (gfxram-read16 eoff))
               (wy (gfxram-read16 (+ eoff 2)))
               (code (gfxram-read16 (+ eoff 4)))
               (attr (gfxram-read16 (+ eoff 6))))
          (declare (type u32 eoff) (type u16 wx wy code attr))
          (if (= (logand attr #xFF00) #xFF00)
              (setq done 1)
              (let* ((sx (logand wx #x03FF))
                     (sy (logand wy #x03FF))
                     (pal (logand attr #x1F))
                     (fx (if (logbitp 5 attr) 1 0))
                     (fy (if (logbitp 6 attr) 1 0))
                     (bw (+ 1 (logand (ash attr -8) #x0F)))
                     (bh (+ 1 (logand (ash attr -12) #x0F))))
                (declare (type u16 sx sy pal) (type u8 fx fy bw bh))
                (dotimes (by bh)
                  (dotimes (bx bw)
                    (let* ((tcode (+ code bx (* by 16)))
                           (tx-base (+ sx (* bx 16)))
                           (ty-base (+ sy (* by 16))))
                      (declare (type u32 tcode tx-base ty-base))
                      (dotimes (py 16)
                        (let ((dy (logand (+ ty-base py) #x03FF)))
                          (declare (type u32 dy))
                          (when (< dy +screen-h+)
                            (let ((row-off (* dy +screen-w+))
                                  (spy (if (= fy 1) (- 15 py) py)))
                              (declare (type u32 row-off spy))
                              (dotimes (px 16)
                                (let ((dx (logand (+ tx-base px) #x03FF)))
                                  (declare (type u32 dx))
                                  (when (< dx +screen-w+)
                                    (let* ((spx (if (= fx 1) (- 15 px) px))
                                           (c (cps-gfx-pix (* tcode 128) spx spy 8)))
                                      (declare (type u32 spx) (type u8 c))
                                      (when (< c 15)
                                        (setf (aref *cps-fb* (+ row-off dx))
                                              (cps-pal-rgb pal-base pal c))))))))))))))))))))
  nil)

(defun cps-render-frame ()
  "composite CPS-1 384x224 frame: backdrop, Scroll3 (32x32), Scroll2 (16x16), OBJ (16x16), Scroll1 (8x8)"
  (let* ((pal-base (cps-base-off 5))
         (bg (cps-pal-rgb pal-base 0 0))
         (lctrl (aref *cps-b* #x13)))
    (declare (type u32 pal-base bg) (type u16 lctrl))
    (dotimes (i 86016) (setf (aref *cps-fb* i) bg))
    (when (logbitp 4 lctrl)
      (cps-draw-scroll pal-base (cps-base-off 3) (aref *cps-a* 10) (aref *cps-a* 11) 32 16 96))
    (when (logbitp 3 lctrl)
      (cps-draw-scroll pal-base (cps-base-off 2) (aref *cps-a* 8) (aref *cps-a* 9) 16 8 64))
    (when (logbitp 1 lctrl)
      (cps-draw-objs pal-base (cps-base-off 0)))
    (when (logbitp 2 lctrl)
      (cps-draw-scroll pal-base (cps-base-off 1) (aref *cps-a* 6) (aref *cps-a* 7) 8 4 32)))
  nil)

(defun cps-pixel (x y)
  (declare (type u32 x y))
  (if (and (< x +screen-w+) (< y +screen-h+))
      (aref *cps-fb* (+ (* y +screen-w+) x))
      0))

(defun cps-line-event ()
  "advance CPS-1 raster line, trigger 68k Level 2 VBlank IRQ at line 224, wrap at 262"
  (setq *vline* (+ *vline* 1))
  (z80-catch-up)
  (cps1-audio-advance +line-clocks+)
  (when (= *vline* +screen-h+)
    (cps-render-frame)
    (setf (m68k-irq *cpu*) 2))
  (when (= *vline* (+ +screen-h+ 4))
    (setf (m68k-irq *cpu*) 0))
  (when (>= *vline* +lines-per-frame+)
    (setq *vline* 0
          *frames* (wrap 64 (+ *frames* 1))
          *frame-done* 1)
    (cps1-frame))
  (sched-in +ev-line+ +line-clocks+)
  nil)
