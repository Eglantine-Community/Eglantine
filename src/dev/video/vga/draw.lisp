;;;; draw.lisp - the std VGA's picture, pixel by pixel: text, the planar and 256-colour modes, the VBE modes.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; What [QEMU-PC]'s display update draws (hw/display/vga.c vga_draw_text,
;;;; vga_draw_graphic and vga-helpers.h, read for facts), as VGA-SIZE
;;;; (width + 65536 x height) and VGA-PIXEL (#xRRGGBBAA) for a machine's
;;;; DEFINE-PICTURE-SHOW (src/lib/picture.lisp):
;;;;
;;;; - Blank while the Attribute Controller's index has PAS (bit 5) clear:
;;;;   the last size, black.
;;;; - Text (GR6 bit 0 clear): cells of 8 or 9 dots (SR1 bit 0; 16 with SR1
;;;;   bit 3) by CR9's scan lines, CR1 + 1 columns; the character and its
;;;;   attribute in planes 0 and 1, the font in plane 2 (32 bytes a
;;;;   glyph, its two maps by SR3), the ninth dot repeated for B0h-DFh with
;;;;   AR10 bit 2, blink (AR10 bit 3) as the background's high bit gone,
;;;;   the cursor (CRA-CRF) drawn in the foreground. Blinking text and the
;;;;   cursor are shown in their visible phase: the picture has no clock.
;;;; - Graphics: GR5's shift mode: 16 colours from the four planes, 4
;;;;   colours (CGA), 256 colours one byte a pixel; doubled dots by SR1
;;;;   bit 3 (and for the 256-colour mode outside VBE); CR9's scan lines
;;;;   and double scan, the CRTC's CGA and Hercules addressing (CR17 bits 0
;;;;   and 1), the line compare (from line 0 again).
;;;; - VBE: XRES x YRES of 8 (the DAC), 15, 16 (5:6:5), 24 (B, G, R) or 32
;;;;   (B, G, R, x) bits from the mode's start, the virtual width's bytes a
;;;;   line.
;;;; - The colours: a 16-colour index through AR0-AR15 and AR14 into the
;;;;   DAC; the DAC's 6-bit values widened as QEMU does (v << 2 | b0 << 1 |
;;;;   b0), its 8-bit values (VBE's DAC bit) as they are.
;;;;
;;;; Not drawn: horizontal pel panning (AR13), the 4-bit VBE mode's
;;;; quirks beyond the planar drawing.

(in-package :dev.video.vga)

(defun c6-to-8 (x)
  (declare (type u32 x))
  (let ((b (logand x 1)) (v (logand x #x3F)))
    (declare (type u32 b v))
    (logior (ash v 2) (ash b 1) b)))

(defun dac-colour (v i wide)
  "DAC entry I as #xRRGGBBFF, its values 8 bits when WIDE is 1, else 6"
  (declare (type vga v) (type u32 i wide))
  (let ((r (rf v (+ +pal+ (* i 3)))) (g (rf v (+ +pal+ (* i 3) 1))) (b (rf v (+ +pal+ (* i 3) 2))))
    (declare (type u32 r g b))
    (when (= wide 0) (setq r (c6-to-8 r) g (c6-to-8 g) b (c6-to-8 b)))
    (logior (ash (logand r #xFF) 24) (ash (logand g #xFF) 16) (ash (logand b #xFF) 8) #xFF)))

(defun colour16 (v i)
  "the 16-colour index I through the Attribute Controller's palette into the DAC ([QEMU-PC] update_palette16)"
  (declare (type vga v) (type u32 i))
  (let ((x (ar v (logand i 15))))
    (declare (type u32 x))
    (dac-colour v (if (logbitp 7 (ar v #x10))
                      (logior (ash (logand (ar v #x14) #xF) 4) (logand x #xF))
                      (logior (ash (logand (ar v #x14) #xC) 4) (logand x #x3F)))
                0)))

(defun vga-text-p (v)
  "the text mode: GR6 bit 0 clear"
  (declare (type vga v))
  (not (logbitp 0 (gr v 6))))

(defun blank-p (v)
  (declare (type vga v))
  (not (logbitp 5 (vga-ari v))))

(defun cell-width (v)
  (declare (type vga v))
  (let ((s1 (seq v 1)))
    (declare (type u32 s1))
    (cond ((logbitp 3 s1) 16) ((logbitp 0 s1) 8) (t 9))))

(defun cell-height (v)
  (declare (type vga v))
  (+ (logand (cr v 9) #x1F) 1))

(defun disp-lines (v)
  "the CRTC's displayed lines"
  (declare (type vga v))
  (+ (logior (cr v #x12) (ash (logand (cr v 7) 2) 7) (ash (logand (cr v 7) #x40) 3)) 1))

(defun text-rows (v)
  (declare (type vga v))
  (if (= (cr v 6) 100) 100 (floor (disp-lines v) (cell-height v))))

(defun shift-mode (v)
  (declare (type vga v))
  (logand (ash (gr v 5) -5) 3))

(defun planar-double-p (v)
  "the 16- and 4-colour modes with SR1 bit 3: each dot twice"
  (declare (type vga v))
  (and (< (shift-mode v) 2) (logbitp 3 (seq v 1))))

(defun drawn-size (v)
  "the size of the mode as it is set, blank or not"
  (declare (type vga v))
  (let ((w 0) (h 0))
    (declare (type u32 w h))
    (cond ((vga-vbe-p v) (setq w (vbe v +vbe-xres+) h (vbe v +vbe-yres+)))
          ((vga-text-p v) (setq w (* (+ (cr v 1) 1) (cell-width v)) h (* (text-rows v) (cell-height v))))
          (t (setq w (* (+ (cr v 1) 1) 8) h (disp-lines v))
             (when (planar-double-p v) (setq w (* w 2)))))
    (logior (logand w #xFFFF) (ash (logand h #xFFFF) 16))))

(defun vga-size (v)
  "the picture's size, width + 65536 x height: the mode's, the last one while blanked"
  (declare (type vga v))
  (unless (blank-p v)
    (setf (vga-lastsize v) (drawn-size v)))
  (vga-lastsize v))

;;; ---- text ----------------------------------------------------------------------------------

(defun font-base (v map)
  "the byte of plane 2 where character map MAP (0 or 1, the attribute's bit 3) starts"
  (declare (type vga v) (type u32 map))
  (let* ((s3 (seq v 3))
         (sel (if (= map 0)
                  (logior (logand (ash s3 -4) 1) (logand (ash s3 1) 6))
                  (logior (logand (ash s3 -5) 1) (logand (ash s3 -1) 6)))))
    (declare (type u32 s3 sel))
    (+ (* sel 32768) 2)))

(defun text-pixel (v x y)
  (declare (type vga v) (type u32 x y))
  (let* ((cw (cell-width v)) (ch (cell-height v)) (cx (floor x cw)) (col (- x (* cx cw)))
         (cy (floor y ch)) (line (- y (* cy ch)))
         (lo (ash (cr v #x13) 3)) (start (logior (ash (cr v #xC) 8) (cr v #xD)))
         (lc (logior (cr v #x18) (ash (logand (cr v 7) #x10) 4) (ash (logand (cr v 9) #x40) 3)))
         (split (floor (+ lc (- ch 1)) ch))
         (off (if (and (> lc 0) (>= cy split)) (* (- cy split) lo) (+ (* start 4) (* cy lo))))
         (a 0) (c 0) (attr 0) (font 0) (fg 0) (bg 0) (bit 0))
    (declare (type u32 cw ch cx col cy line lo start lc split off a c attr font fg bg bit))
    (setq a (+ off (* cx 4)))
    (if (> (+ a 2) (vga-vsize v))
        #x000000FF
        (progn
          (setq c (vram8 v a) attr (vram8 v (+ a 1)))
          (setq font (vram8 v (+ (font-base v (logand (ash attr -3) 1)) (* 128 c) (* 4 line))))
          (if (logbitp 3 (ar v #x10))
              (setq bg (colour16 v (logand (ash attr -4) 7)) fg (colour16 v (logand attr 15)))
              (setq bg (colour16 v (ash attr -4)) fg (colour16 v (logand attr 15))))
          (setq bit (cond ((= cw 16) (ldb (byte 1 (- 7 (ash col -1))) font))
                          ((< col 8) (ldb (byte 1 (- 7 col)) font))
                          ((and (>= c #xB0) (<= c #xDF) (logbitp 2 (ar v #x10))) (logand font 1))
                          (t 0)))
          ;; the cursor
          (let ((cur (logior (ash (cr v #xE) 8) (cr v #xF))) (ls (logand (cr v #xA) #x1F))
                (le (min (logand (cr v #xB) #x1F) (- ch 1))))
            (declare (type u32 cur ls le))
            (when (and (= a (* cur 4)) (not (logbitp 5 (cr v #xA))) (>= le ls) (< ls ch) (>= line ls) (<= line le))
              (setq bit 1)))
          (if (= bit 1) fg bg)))))

;;; ---- graphics ------------------------------------------------------------------------------

(defun lines-counted (n mask)
  "the lines K below N with K & MASK = MASK: the CRTC's line address steps"
  (declare (type u32 n mask))
  (let ((r (* (ash n -2) (case mask (0 4) (3 1) (t 2)))))
    (declare (type u32 r))
    (dotimes (j (logand n 3))
      (when (= (logand (+ (logand n #xFFFFFFFC) j) mask) mask) (setq r (+ r 1))))
    r))

(defun line-addr (v y)
  "the memory byte where line Y of a graphics mode starts ([QEMU-PC] vga_draw_graphic's addr)"
  (declare (type vga v) (type u32 y))
  (let* ((vbe (vga-vbe-p v))
         (lo (if vbe (vga-vline v) (ash (cr v #x13) 3)))
         (start (if vbe (vga-vstart v) (logior (ash (cr v #xC) 8) (cr v #xD))))
         (lc (if vbe 65535 (logior (cr v #x18) (ash (logand (cr v 7) #x10) 4) (ash (logand (cr v 9) #x40) 3))))
         (ds (ash (cr v 9) -7))
         (ms (if (logbitp 0 (cr v #x17)) (- (ash (+ (logand (cr v 9) #x1F) 1) ds) 1) ds))
         (mask (logxor (logand (cr v #x17) 3) 3))
         (y1 (floor y (+ ms 1)))
         (a (if (> y lc)
                (* lo (- (lines-counted y1 mask) (lines-counted (floor (+ lc 1) (+ ms 1)) mask)))
                (+ (* start 4) (* lo (lines-counted y1 mask))))))
    (declare (type u32 lo start lc ds ms mask y1 a))
    (unless (logbitp 0 (cr v #x17))
      (let ((sh (+ 14 (logand (ash (cr v #x17) -6) 1))))
        (declare (type u32 sh))
        (setq a (logior (logand a (wrap 32 (lognot (ash 1 sh)))) (ash (logand y1 1) sh)))))
    (unless (logbitp 1 (cr v #x17))
      (setq a (logior (logand a #xFFFF7FFF) (ash (logand y1 2) 14))))
    (wrap 32 a)))

(defun planar-dword (v a)
  "the four planes' bytes at legacy byte A (a multiple of 4), the planes AR12 does not enable cleared"
  (declare (type vga v) (type u32 a))
  (logand (vram32 v (logand a (- +plane-bytes+ 4))) (mask16 (logand (ar v #x12) #xF))))

(defun planar-pixel (v a x sm)
  "the dot X of a 16-colour (SM 0) or 4-colour (SM 1) line from byte A"
  (declare (type vga v) (type u32 a x sm))
  (let* ((d (planar-dword v (+ a (* (ash x -3) 4)))) (k (logand x 7)) (i 0))
    (declare (type u32 d k i))
    (if (= sm 0)
        (dotimes (p 4)
          (setq i (logior i (ash (ldb (byte 1 (+ (* 8 p) (- 7 k))) d) p))))
        (let ((lo (if (< k 4) 0 1)) (s (- 6 (* 2 (logand k 3)))))   ; planes 0 and 2, then 1 and 3
          (declare (type u32 lo s))
          (setq i (logior (ldb (byte 2 (+ (* 8 lo) s)) d) (ash (ldb (byte 2 (+ (* 8 (+ lo 2)) s)) d) 2)))))
    (colour16 v i)))

(defun graphics-pixel (v x y)
  (declare (type vga v) (type u32 x y))
  (let ((a (line-addr v y)) (sm (shift-mode v)))
    (declare (type u32 a sm))
    (when (planar-double-p v) (setq x (ash x -1)))
    (cond ((vga-vbe-p v)
           (case (vbe v +vbe-bpp+)
             (8 (dac-colour v (vram8 v (+ a x)) (vga-dac8 v)))
             (15 (let ((p (logior (vram8 v (+ a (* x 2))) (ash (vram8 v (+ a (* x 2) 1)) 8))))
                   (declare (type u32 p))
                   (logior (ash (logand (ash p -7) #xF8) 24) (ash (logand (ash p -2) #xF8) 16)
                           (ash (logand (ash p 3) #xF8) 8) #xFF)))
             (16 (let ((p (logior (vram8 v (+ a (* x 2))) (ash (vram8 v (+ a (* x 2) 1)) 8))))
                   (declare (type u32 p))
                   (logior (ash (logand (ash p -8) #xF8) 24) (ash (logand (ash p -3) #xFC) 16)
                           (ash (logand (ash p 3) #xF8) 8) #xFF)))
             (24 (let ((b (+ a (* x 3))))
                   (declare (type u32 b))
                   (logior (ash (vram8 v (+ b 2)) 24) (ash (vram8 v (+ b 1)) 16) (ash (vram8 v b) 8) #xFF)))
             (32 (let ((b (+ a (* x 4))))
                   (declare (type u32 b))
                   (logior (ash (vram8 v (+ b 2)) 24) (ash (vram8 v (+ b 1)) 16) (ash (vram8 v b) 8) #xFF)))
             (t (planar-pixel v a x sm))))
          ((>= sm 2) (dac-colour v (vram8 v (+ a (ash x -1))) (vga-dac8 v)))  ; 256 colours, dots doubled
          (t (planar-pixel v a x sm)))))

(defun vga-pixel (v x y)
  "the picture's pixel at X, Y as #xRRGGBBAA (black while blanked)"
  (declare (type vga v) (type u32 x y))
  (cond ((blank-p v) #x000000FF)
        ((and (not (vga-vbe-p v)) (vga-text-p v)) (text-pixel v x y))
        (t (graphics-pixel v x y))))
