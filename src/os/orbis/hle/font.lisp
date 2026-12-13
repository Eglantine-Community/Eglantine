;;;; font.lisp - libSceFont: libraries, renderers, fonts, glyphs, strings and writing, with no rasterizer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The library's handles, metrics and state as [KYTYPS5] src/libs/libFont.cpp has them (commit d3e3251).
;;;; Its handles are host pointers there; here each object is a slot of one table of the kernel's memory
;;;; (16 bytes a slot, the handle its address; slot 0 unused), with its kind: a library, a renderer, a font,
;;;; a string, a writing line, a glyph or a writing state. What the guest reads through a pointer (a writing
;;;; step, its letter step and metrics, a line's steps, a glyph's outline, a render result's image) is a
;;;; block of the kernel's memory the object owns.
;;;;
;;;; No font file is read and no glyph is drawn: KytyPS5 reads TrueType outlines with stb_truetype (and its
;;;; own Noto fonts when the game's are not TrueType), which is a rasterizer we do not have (docs/todo.md).
;;;; The metrics are KytyPS5's own for a font it cannot read (fill_bitmap_metrics: a cell of the font's
;;;; pixel height H, clamped to 8..128, and width (H+1)/2, its ascent 3H/4); kerning is 0 as KytyPS5 gives
;;;; for such a font. A glyph image is refused (0 by 0, the surface not written) and an outline is empty
;;;; (0 contours), each said once.
;;;;
;;;; Errors: KytyPS5 answers -1 for a null or bad argument; the codes here are the library's own for the
;;;; same case ([ANYPS5] core/libs/prx/libSceFont/include/FontTypes.hpp, commit 4c882c3: INVALID_PARAMETER,
;;;; INVALID_LIBRARY, INVALID_FONT_HANDLE, INVALID_GLYPH, INVALID_WRITING, ...). A text parser (a guest
;;;; function) is not called: the text is read as UTF-8 bytes, as KytyPS5 does without one, said once.
;;;;
;;;; Layouts ([KYTYPS5] libFont.cpp): SceFontMemory (64 bytes): type (u16, 1) at 0, attr at 2, size (u32) at
;;;; 4, address at 8, mspace at 16, interface at 24, destroy callback at 32, its object at 40, user and parent
;;;; at 48 and 56. SceFontTextSource (96): start at 8, end at 16, current at 24, parser at 32, its object at
;;;; 40, default font at 48, systemUse[0] (the writing form, 0x10 horizontal) at 56, [1] (the text's size)
;;;; at 64. SceFontCreateStringDetail: default font at 8. SceFontTextCodes (64): order at 0, code (u32) at 8,
;;;; the character at 16, the terminal one at 24. SceFontGlyphMetrics (32): width, height, horizontal
;;;; bearingX, bearingY, advance, vertical bearingX, bearingY, advance (f32). SceFontWriting (256): systemUse
;;;; [0] the state, [1] its step, [2] the next character, [3] its letter step, [4] its metrics.
;;;; SceFontWritingStep (72): x, y, advanceX, advanceY, font at 16, profile (u32: characters in bits 0..7)
;;;; at 24, glyph code at 28, positioning x, y at 32, glyph metrics at 40. SceFontWritingLetterStep (64):
;;;; x, y, advanceX, advanceY, then counts (texts at 16, glyphs at 24, u8 base components at 32, base focus
;;;; at 34, character texts at 37, base texts at 38). SceFontWritingMetrics (24): advanceX, advanceY, extent
;;;; top, bottom, left, right. SceFontWritingLineStep (64): x, y, advanceX, advanceY, spacing progress,
;;;; orderer at 24, adjusting x, y at 32, metrics at 40. SceFontRenderSurface (128): buffer at 0, widthByte
;;;; (s32) at 8, pixelSizeByte (s8) at 12, width, height (s32) at 16, 20, scissor x0, y0, x1, y1 (u32) at 24.
;;;; SceFontRenderResult (64): transImage* at 0, surface image (address, widthByte u32, pixelSizeByte u8,
;;;; format u8) at 8, update rect x, y, w, h at 24, image metrics (bearingX, bearingY, advance, stride f32,
;;;; width, height u32) at 40. SceFontTransImage (24): address, widthByte, width, height. SceFontGlyphOutline
;;;; (32): contours (s16), points (s16), flags, then three pointers. SceFontKerning: 4 f32.

(in-package :os.orbis)

(defconstant +font-error-invalid-parameter+ #x80460002)
(defconstant +font-error-invalid-library+ #x80460004)
(defconstant +font-error-invalid-font-handle+ #x80460005)
(defconstant +font-error-invalid-glyph+ #x80460006)
(defconstant +font-error-invalid-renderer+ #x80460007)
(defconstant +font-error-invalid-text-source+ #x80460008)
(defconstant +font-error-invalid-string+ #x80460009)
(defconstant +font-error-invalid-writing+ #x8046000A)
(defconstant +font-error-allocation-failed+ #x80460010)
(defconstant +font-error-functional-limit+ #x8046005C)

(defconstant +font-writing-horizontal+ #x10)
(defconstant +fnt-slots+ 256)           ; objects of all kinds
(defconstant +fnt-chars+ 8192)          ; characters of all strings
(defconstant +fnt-line-steps+ 64)       ; steps of one writing line
;; the kinds of a slot
(defconstant +fnt-library+ 1)
(defconstant +fnt-renderer+ 2)
(defconstant +fnt-font+ 3)
(defconstant +fnt-string+ 4)
(defconstant +fnt-line+ 5)
(defconstant +fnt-glyph+ 6)
(defconstant +fnt-writing+ 7)
;; f32 constants
(defconstant +f32-4+ #x40800000)
(defconstant +f32-8+ #x41000000)
(defconstant +f32-16+ #x41800000)
(defconstant +f32-half+ #x3F000000)
(defconstant +f32-one+ #x3F800000)
(defconstant +f32-three-quarters+ #x3F400000)
(defconstant +f32-minus-12+ #xC1400000)

(defmacro define-fnt-fields (type &rest names)
  "one array of TYPE a slot for each of NAMES"
  `(progn
     ,@(loop for n in names
             collect `(declaim (type (simple-array ,type (256)) ,n))
             collect `(defparameter ,n (make-array 256 :element-type ',type :initial-element 0)))))

(declaim (type (simple-array u8 (256)) *fnt-kind*))
(defparameter *fnt-kind* (make-array 256 :element-type 'u8 :initial-element 0))
;; a font: its library, data, size, font set, open mode, attribute, renderer, the scale and effects of its
;; style and of its rendering (f32 bits), its trans image (a block of 32 bytes). A library or renderer: its
;; memory (DATA) and edition (SIZE). A string: its first character (FIRST), count, writing form, terminal
;; code and order. A glyph: its font (LIB), code (SIZE), attribute, form (MODE), its outline (BLOCK).
;; A writing line: its block (metrics at 0, steps at 32), count of steps, cursor. A writing state: its
;; block (step at 0, letter step at 80, metrics at 144), its SceFontWriting (OWNER), the next and the
;; current character, the invisible mask (ATTR).
(define-fnt-fields u64 *fnt-lib* *fnt-data* *fnt-size* *fnt-set* *fnt-mode* *fnt-attr* *fnt-renderer*
  *fnt-block* *fnt-owner* *fnt-next* *fnt-cur* *fnt-first* *fnt-count* *fnt-cursor* *fnt-form*
  *fnt-term-code* *fnt-term-order*)
(define-fnt-fields u32 *fnt-sw* *fnt-sh* *fnt-wx* *fnt-wy* *fnt-wm* *fnt-slant* *fnt-rsw* *fnt-rsh*
  *fnt-rwx* *fnt-rwy* *fnt-rwm* *fnt-rslant*)

;; the characters: each its string's slot (0 free), font, code and order; one a slot of 8 bytes of the
;; kernel's memory, its address the guest's SceFontTextCharacter
(declaim (type (simple-array u16 (8192)) *fch-str*) (type (simple-array u32 (8192)) *fch-code*)
         (type (simple-array u64 (8192)) *fch-font* *fch-order*))
(defparameter *fch-str* (make-array 8192 :element-type 'u16 :initial-element 0))
(defparameter *fch-code* (make-array 8192 :element-type 'u32 :initial-element 0))
(defparameter *fch-font* (make-array 8192 :element-type 'u64 :initial-element 0))
(defparameter *fch-order* (make-array 8192 :element-type 'u64 :initial-element 0))

(declaim (type u64 *fnt-arena* *fnt-chars* *fnt-utf8-next*) (type u32 *fnt-said*))
(defparameter *fnt-arena* 0)
(defparameter *fnt-chars* 0)
(defparameter *fnt-utf8-next* 0)
(defparameter *fnt-said* 0)

(defmacro fnt-once (bit &rest items)
  "say ITEMS the first time only (BIT of *fnt-said*)"
  `(when (= (logand *fnt-said* ,bit) 0)
     (setq *fnt-said* (logior *fnt-said* ,bit))
     (say 1 ,@items)))

(defun fnt-handle (slot) (declare (type u64 slot)) (+ *fnt-arena* (* 16 slot)))

(defun fnt-slot (h kind)
  "the slot of handle H if it is a live object of KIND, else 0"
  (declare (type u64 h kind))
  (if (and (/= *fnt-arena* 0) (>= h (+ *fnt-arena* 16)) (< h (+ *fnt-arena* (* 16 +fnt-slots+)))
           (= (logand (- h *fnt-arena*) 15) 0)
           (= (aref *fnt-kind* (ash (- h *fnt-arena*) -4)) kind))
      (ash (- h *fnt-arena*) -4)
      0))

(defun fnt-new (kind)
  "a free slot made an object of KIND -> the slot, 0 when the table is full (said once)"
  (declare (type u64 kind))
  (when (= *fnt-arena* 0) (setq *fnt-arena* (kmem-alloc (* 16 +fnt-slots+) 16)))
  (let ((s 0))
    (declare (type u64 s))
    (dotimes (i +fnt-slots+)
      (when (and (= s 0) (> i 0) (= (aref *fnt-kind* i) 0)) (setq s i)))
    (if (= s 0)
        (progn (fnt-once 1 "font: more than 255 objects (libraries, fonts, strings, glyphs, writings), refused") 0)
        (progn
          (setf (aref *fnt-kind* s) kind (aref *fnt-block* s) 0 (aref *fnt-attr* s) 0 (aref *fnt-count* s) 0
                (aref *fnt-cursor* s) 0 (aref *fnt-next* s) 0 (aref *fnt-cur* s) 0 (aref *fnt-owner* s) 0)
          s))))

(defun fnt-free (slot size)
  "SLOT's object gone, its block of SIZE bytes (if any) given back"
  (declare (type u64 slot size))
  (when (/= (aref *fnt-block* slot) 0) (kmem-free (aref *fnt-block* slot) size 0))
  (setf (aref *fnt-kind* slot) 0 (aref *fnt-block* slot) 0)
  nil)

(defun fnt-f32 (addr) (declare (type u64 addr)) (mem-read 32 addr :le))
(defun fnt-set-f32 (addr v) (declare (type u64 addr v)) (mem-write 32 addr v :le) nil)
(defun fnt-int-f32 (i) (declare (type u64 i)) (int-to-f :f32 :rne (wrap 32 i)))
(defun fnt-f32-min (a b) (declare (type u64 a b)) (if (= (flt :f32 b a) 1) b a))
(defun fnt-f32-max (a b) (declare (type u64 a b)) (if (= (flt :f32 a b) 1) b a))
(defun fnt-trunc0 (v)
  "the f32 V truncated to an integer, below 0 as 0 ((int) then max 0)"
  (declare (type u64 v))
  (fcvt-to-int :f32 :rtz v 0 #x7FFFFFFF))

;;; ---- metrics: KytyPS5's for a font it cannot read ---------------------------------------------

(defun fnt-height (font)
  "the cell's pixel height: the font's scale (16 when not above 1) rounded, clamped to 8..128"
  (declare (type u64 font))
  (let* ((s (fnt-slot font +fnt-font+))
         (sh (if (/= s 0) (aref *fnt-sh* s) +f32-16+))
         (scale (if (= (flt :f32 +f32-one+ sh) 1) sh +f32-16+)))
    (declare (type u64 s sh scale))
    (min 128 (max 8 (fcvt-to-int :f32 :rtz (fadd :f32 :rne scale +f32-half+) 0 #x7FFFFFFF)))))

(defun fnt-width (font) (declare (type u64 font)) (min 128 (max 4 (floor (+ (fnt-height font) 1) 2))))

(defun fnt-metrics (font m)
  "the glyph metrics of FONT (whatever the code) written at M (if not 0)"
  (declare (type u64 font m))
  (when (/= m 0)
    (let ((h (fnt-int-f32 (fnt-height font))) (w (fnt-int-f32 (fnt-width font))))
      (declare (type u64 h w))
      (fnt-set-f32 m w) (fnt-set-f32 (+ m 4) h)
      (fnt-set-f32 (+ m 8) 0) (fnt-set-f32 (+ m 12) (fmul :f32 :rne h +f32-three-quarters+))
      (fnt-set-f32 (+ m 16) w)
      (fnt-set-f32 (+ m 20) 0) (fnt-set-f32 (+ m 24) 0) (fnt-set-f32 (+ m 28) h)))
  nil)

(defun fnt-writing-metrics (m n)
  "the metrics at M of N characters of 8 pixels (KytyPS5's fill_writing_metrics)"
  (declare (type u64 m n))
  (let ((adv (fmul :f32 :rne (fnt-int-f32 n) +f32-8+)))
    (declare (type u64 adv))
    (fnt-set-f32 m adv) (fnt-set-f32 (+ m 4) 0)
    (fnt-set-f32 (+ m 8) +f32-minus-12+) (fnt-set-f32 (+ m 12) +f32-4+)
    (fnt-set-f32 (+ m 16) 0) (fnt-set-f32 (+ m 20) adv))
  nil)

;;; ---- memory, libraries, renderers ---------------------------------------------------------------

(defhle "libSceFont" "sceFontMemoryInit" :ret :i32
  :args ((mem :addr) (addr :addr) (size :u32) (iface :addr) (mspace :addr) (cb :addr) (obj :addr))
  (if (= mem 0)
      +font-error-invalid-parameter+
      (progn
        (mem-write 16 mem 1 :le) (mem-write 16 (+ mem 2) 0 :le) (mem-write 32 (+ mem 4) size :le)
        (mem-write 64 (+ mem 8) addr :le) (mem-write 64 (+ mem 16) mspace :le)
        (mem-write 64 (+ mem 24) iface :le) (mem-write 64 (+ mem 32) cb :le)
        (mem-write 64 (+ mem 40) obj :le)
        (mem-write 64 (+ mem 48) 0 :le) (mem-write 64 (+ mem 56) 0 :le)
        0)))

(defhle "libSceFont" "sceFontMemoryTerm" :ret :i32 :args ((mem :addr))
  (when (/= mem 0) (mem-write 16 mem 0 :le))
  0)

(defun fnt-create (kind mem edition out)
  "a library or renderer (KIND) of memory MEM and EDITION, its handle at OUT"
  (declare (type u64 kind mem edition out))
  (if (= out 0)
      +font-error-invalid-parameter+
      (let ((s (fnt-new kind)))
        (declare (type u64 s))
        (if (= s 0)
            +font-error-allocation-failed+
            (progn (setf (aref *fnt-data* s) mem (aref *fnt-size* s) edition)
                   (mem-write 64 out (fnt-handle s) :le)
                   0)))))

(defun fnt-destroy (kind out)
  "the library or renderer (KIND) whose handle is at OUT destroyed, the handle made 0"
  (declare (type u64 kind out))
  (when (/= out 0)
    (let ((s (fnt-slot (mem-read 64 out :le) kind)))
      (declare (type u64 s))
      (when (/= s 0) (fnt-free s 0)))
    (mem-write 64 out 0 :le))
  0)

(defhle "libSceFont" "sceFontCreateLibraryWithEdition" :ret :i32 :args ((mem :addr) (sel :addr) (edition :u64) (out :addr)) (fnt-create +fnt-library+ mem edition out))
(defhle "libSceFont" "sceFontCreateLibrary" :ret :i32 :args ((mem :addr) (sel :addr) (out :addr)) (fnt-create +fnt-library+ mem 0 out))
(defhle "libSceFont" "sceFontDestroyLibrary" :ret :i32 :args ((out :addr)) (fnt-destroy +fnt-library+ out))
(defhle "libSceFont" "sceFontCreateRendererWithEdition" :ret :i32 :args ((mem :addr) (sel :addr) (edition :u64) (out :addr)) (fnt-create +fnt-renderer+ mem edition out))
(defhle "libSceFont" "sceFontCreateRenderer" :ret :i32 :args ((mem :addr) (sel :addr) (out :addr)) (fnt-create +fnt-renderer+ mem 0 out))
(defhle "libSceFont" "sceFontDestroyRenderer" :ret :i32 :args ((out :addr)) (fnt-destroy +fnt-renderer+ out))

;; the system fonts, external fonts and the device cache: taken (KytyPS5 only logs them); the library
;; must be one ([ANYPS5] Library.cpp checks its magic)
(defun fnt-library-call (lib) (declare (type u64 lib)) (if (= (fnt-slot lib +fnt-library+) 0) +font-error-invalid-library+ 0))
(defhle "libSceFont" "sceFontSupportSystemFonts" :ret :i32 :args ((lib :addr)) (fnt-library-call lib))
(defhle "libSceFont" "sceFontSupportExternalFonts" :ret :i32 :args ((lib :addr) (font-max :u32) (formats :u32))
  (fnt-library-call lib))
(defhle "libSceFont" "sceFontAttachDeviceCacheBuffer" :ret :i32 :args ((lib :addr) (buffer :addr) (size :u32))
  (fnt-library-call lib))

;;; ---- fonts -----------------------------------------------------------------------------------------

(defun fnt-open (lib data size set mode out)
  "a font of library LIB on DATA (SIZE bytes), its handle at OUT: scale 8 x 16 pixels, no effect"
  (declare (type u64 lib data size set mode out))
  (if (= out 0)
      +font-error-invalid-parameter+
      (let ((s (fnt-new +fnt-font+)))
        (declare (type u64 s))
        (if (= s 0)
            +font-error-allocation-failed+
            (progn
              (setf (aref *fnt-lib* s) lib (aref *fnt-data* s) data (aref *fnt-size* s) size (aref *fnt-set* s) set
                    (aref *fnt-mode* s) mode (aref *fnt-renderer* s) 0
                    (aref *fnt-sw* s) +f32-8+ (aref *fnt-sh* s) +f32-16+ (aref *fnt-rsw* s) +f32-8+
                    (aref *fnt-rsh* s) +f32-16+ (aref *fnt-wx* s) 0 (aref *fnt-wy* s) 0 (aref *fnt-wm* s) 0
                    (aref *fnt-slant* s) 0 (aref *fnt-rwx* s) 0 (aref *fnt-rwy* s) 0 (aref *fnt-rwm* s) 0
                    (aref *fnt-rslant* s) 0
                    ;; its trans image: no image (0 by 0)
                    (aref *fnt-block* s) (kmem-alloc 32 16))
              (mem-write 64 out (fnt-handle s) :le)
              0)))))

(defhle "libSceFont" "sceFontOpenFontSet" :ret :i32 :args ((lib :addr) (set :u32) (mode :u32) (detail :addr) (out :addr)) (fnt-open lib detail 0 set mode out))
(defhle "libSceFont" "sceFontOpenFontMemory" :ret :i32 :args ((lib :addr) (addr :addr) (size :u32) (detail :addr) (out :addr)) (fnt-open lib addr size 0 0 out))
(defhle "libSceFont" "sceFontOpenFontInstance" :ret :i32 :args ((font :addr) (setup :addr) (out :addr))
  (let ((s (fnt-slot font +fnt-font+)))
    (declare (type u64 s))
    (cond ((= out 0) +font-error-invalid-parameter+)
          ((= font 0) (fnt-open 0 setup 0 0 0 out))
          ((= s 0) +font-error-invalid-font-handle+)
          (t (fnt-open (aref *fnt-lib* s) (aref *fnt-data* s) (aref *fnt-size* s) (aref *fnt-set* s)
                       (aref *fnt-mode* s) out)))))

(defhle "libSceFont" "sceFontCloseFont" :ret :i32 :args ((font :addr))
  (let ((s (fnt-slot font +fnt-font+)))
    (declare (type u64 s))
    (if (= s 0) +font-error-invalid-font-handle+ (progn (fnt-free s 32) 0))))

(defhle "libSceFont" "sceFontDefineAttribute" :ret :i32 :args ((font :addr) (attr :i32) (old :addr))
  (let ((s (fnt-slot font +fnt-font+)))
    (declare (type u64 s))
    (when (/= old 0) (mem-write 32 old (if (/= s 0) (aref *fnt-attr* s) 0) :le))
    (when (/= s 0) (setf (aref *fnt-attr* s) (wrap 32 attr)))
    0))

(defhle "libSceFont" "sceFontBindRenderer" :ret :i32 :args ((font :addr) (renderer :addr))
  (let ((s (fnt-slot font +fnt-font+)))
    (declare (type u64 s))
    (if (= s 0) +font-error-invalid-font-handle+ (progn (setf (aref *fnt-renderer* s) renderer) 0))))
(defhle "libSceFont" "sceFontUnbindRenderer" :ret :i32 :args ((font :addr))
  (let ((s (fnt-slot font +fnt-font+)))
    (declare (type u64 s))
    (if (= s 0) +font-error-invalid-font-handle+ (progn (setf (aref *fnt-renderer* s) 0) 0))))
(defhle "libSceFont" "sceFontRebindRenderer" :ret :i32 :args ((font :addr))
  (if (= (fnt-slot font +fnt-font+) 0) +font-error-invalid-font-handle+ 0))

;; the style's and the rendering's scale and effects: f32 arguments (xmm0, xmm1), a mode after them
(defmacro fnt-set-style (font &rest pairs)
  "the font's fields set (ARRAY VALUE pairs) -> 0, INVALID_FONT_HANDLE when FONT is not one"
  `(let ((s (fnt-slot ,font +fnt-font+)))
     (declare (type u64 s))
     (if (= s 0)
         +font-error-invalid-font-handle+
         (progn ,@(loop for (a v) on pairs by #'cddr collect `(setf (aref ,a s) (wrap 32 ,v))) 0))))
(defhle "libSceFont" "sceFontSetScalePixel" :ret :i32 :args ((font :addr) (w :f32) (h :f32))
  (fnt-set-style font *fnt-sw* w *fnt-sh* h))
(defhle "libSceFont" "sceFontSetEffectSlant" :ret :i32 :args ((font :addr) (slant :f32))
  (fnt-set-style font *fnt-slant* slant))
(defhle "libSceFont" "sceFontSetEffectWeight" :ret :i32 :args ((font :addr) (wx :f32) (wy :f32) (mode :u32))
  (fnt-set-style font *fnt-wx* wx *fnt-wy* wy *fnt-wm* mode))
(defhle "libSceFont" "sceFontSetupRenderScalePixel" :ret :i32 :args ((font :addr) (w :f32) (h :f32))
  (fnt-set-style font *fnt-rsw* w *fnt-rsh* h))
(defhle "libSceFont" "sceFontSetupRenderEffectSlant" :ret :i32 :args ((font :addr) (slant :f32))
  (fnt-set-style font *fnt-rslant* slant))
(defhle "libSceFont" "sceFontSetupRenderEffectWeight" :ret :i32 :args ((font :addr) (wx :f32) (wy :f32) (mode :u32))
  (fnt-set-style font *fnt-rwx* wx *fnt-rwy* wy *fnt-rwm* mode))

;; SceFontHorizontalLayout: baseLineY, lineHeight, effectHeight; the vertical one baseLineX, lineWidth,
;; effectWidth (KytyPS5: 0, 16, 16 for every font)
(defhle "libSceFont" "sceFontGetHorizontalLayout" :ret :i32 :args ((font :addr) (layout :addr))
  (cond ((= (fnt-slot font +fnt-font+) 0) +font-error-invalid-font-handle+)
        ((= layout 0) +font-error-invalid-parameter+)
        (t (let ((h (fnt-int-f32 (fnt-height font))))
             (declare (type u64 h))
             (fnt-set-f32 layout (fmul :f32 :rne h +f32-three-quarters+))
             (fnt-set-f32 (+ layout 4) h) (fnt-set-f32 (+ layout 8) h)
             0))))
(defhle "libSceFont" "sceFontGetVerticalLayout" :ret :i32 :args ((font :addr) (layout :addr))
  (cond ((= (fnt-slot font +fnt-font+) 0) +font-error-invalid-font-handle+)
        ((= layout 0) +font-error-invalid-parameter+)
        (t (fnt-set-f32 layout 0) (fnt-set-f32 (+ layout 4) +f32-16+) (fnt-set-f32 (+ layout 8) +f32-16+) 0)))

(defhle "libSceFont" "sceFontGetCharGlyphMetrics" :ret :i32 :args ((font :addr) (code :u32) (m :addr)) (fnt-metrics font m) 0)
(defhle "libSceFont" "sceFontGetRenderCharGlyphMetrics" :ret :i32 :args ((font :addr) (code :u32) (m :addr)) (fnt-metrics font m) 0)

(defhle "libSceFont" "sceFontGetKerning" :ret :i32 :args ((font :addr) (pre :u32) (code :u32) (k :addr))
  (cond ((= k 0) +font-error-invalid-parameter+)
        (t (guest-zero (wrap 32 k) 16)
           (if (= (fnt-slot font +fnt-font+) 0) +font-error-invalid-font-handle+ 0))))

;;; ---- glyphs and rendering ----------------------------------------------------------------------------

(defhle "libSceFont" "sceFontRenderSurfaceInit" :ret :void :args ((surf :addr) (buf :addr) (width-byte :i32) (pixel-size :i32) (width :i32) (height :i32))
  (when (/= surf 0)
    (let ((w (if (logbitp 31 width) 0 (wrap 32 width))) (h (if (logbitp 31 height) 0 (wrap 32 height))))
      (declare (type u64 w h))
      (guest-zero (wrap 32 surf) 128)
      (mem-write 64 surf buf :le) (mem-write 32 (+ surf 8) width-byte :le) (mem-write 8 (+ surf 12) pixel-size)
      (mem-write 32 (+ surf 16) w :le) (mem-write 32 (+ surf 20) h :le)
      (mem-write 32 (+ surf 32) w :le) (mem-write 32 (+ surf 36) h :le)))
  0)

;; the scissor from (x0, y0), w by h, inside the surface ([ANYPS5] Render.cpp; KytyPS5 takes the last two
;; as the far corner)
(defun fnt-clip (p0 n size)
  "the far edge of P0 + N (signed 32-bit) inside 0..SIZE"
  (declare (type u64 p0 n size))
  (let ((e (wrap 64 (+ (sext 32 p0) (sext 32 n)))))
    (declare (type u64 e))
    (cond ((logbitp 63 e) 0) ((> e size) size) (t e))))
(defhle "libSceFont" "sceFontRenderSurfaceSetScissor" :ret :void :args ((surf :addr) (x0 :i32) (y0 :i32) (w :i32) (h :i32))
  (when (/= surf 0)
    (let ((sw (mem-read 32 (+ surf 16) :le)) (sh (mem-read 32 (+ surf 20) :le)))
      (declare (type u64 sw sh))
      (mem-write 32 (+ surf 24) (if (logbitp 31 x0) 0 (min (wrap 32 x0) sw)) :le)
      (mem-write 32 (+ surf 28) (if (logbitp 31 y0) 0 (min (wrap 32 y0) sh)) :le)
      (mem-write 32 (+ surf 32) (fnt-clip x0 w sw) :le) (mem-write 32 (+ surf 36) (fnt-clip y0 h sh) :le)))
  0)

;; a glyph image: refused (no rasterizer); the metrics and the result as KytyPS5 fills them, the image 0 by 0
(defun fnt-render (font code surf x y m result)
  (declare (type u64 font code surf x y m result))
  (let ((s (fnt-slot font +fnt-font+)))
    (declare (type u64 s))
    (if (= s 0)
        +font-error-invalid-font-handle+
        (progn
          (fnt-once 2 "font: glyph images refused: no font rasterizer (an empty image, nothing drawn)")
          (fnt-metrics font m)
          (when (/= result 0)
            (let* ((h (fnt-int-f32 (fnt-height font))) (w (fnt-int-f32 (fnt-width font)))
                   (by (fmul :f32 :rne h +f32-three-quarters+)))
              (declare (type u64 h w by))
              (guest-zero (wrap 32 result) 64)
              (mem-write 64 result (aref *fnt-block* s) :le)
              (when (/= surf 0)
                (let ((wb (mem-read 32 (+ surf 8) :le)) (ps (mem-read 8 (+ surf 12))))
                  (declare (type u64 wb ps))
                  (mem-write 64 (+ result 8) (mem-read 64 surf :le) :le)
                  (mem-write 32 (+ result 16) (if (logbitp 31 wb) 0 wb) :le)
                  (mem-write 8 (+ result 20) (if (logbitp 7 ps) 0 ps))))
              ;; the update rect's corner: the pen plus the bearing (bearing x is 0), its size 0 by 0
              (mem-write 32 (+ result 24) (fnt-trunc0 x) :le)
              (mem-write 32 (+ result 28) (fnt-trunc0 (fsub :f32 :rne y by)) :le)
              (fnt-set-f32 (+ result 44) by) (fnt-set-f32 (+ result 48) w) (fnt-set-f32 (+ result 52) w)))
          0))))

(defhle "libSceFont" "sceFontRenderCharGlyphImage" :ret :i32
  :args ((font :addr) (code :u32) (surf :addr) (x :f32) (y :f32) (m :addr) (result :addr))
  (fnt-render font code surf x y m result))
(defhle "libSceFont" "sceFontRenderCharGlyphImageHorizontal" :ret :i32
  :args ((font :addr) (code :u32) (surf :addr) (x :f32) (y :f32) (m :addr) (result :addr))
  (fnt-render font code surf x y m result))
(defhle "libSceFont" "sceFontRenderCharGlyphImageVertical" :ret :i32
  :args ((font :addr) (code :u32) (surf :addr) (x :f32) (y :f32) (m :addr) (result :addr))
  (fnt-render font code surf x y m result))

;; SceFontGenerateGlyphDetail: glyphForm (u8, 1 outline) at 6
(defhle "libSceFont" "sceFontGenerateCharGlyph" :ret :i32 :args ((font :addr) (code :u32) (detail :addr) (out :addr))
  (cond ((= out 0) +font-error-invalid-parameter+)
        ((= (fnt-slot font +fnt-font+) 0) +font-error-invalid-font-handle+)
        (t (let ((s (fnt-new +fnt-glyph+)))
             (declare (type u64 s))
             (if (= s 0)
                 +font-error-allocation-failed+
                 (progn
                   (setf (aref *fnt-lib* s) font (aref *fnt-size* s) code
                         (aref *fnt-mode* s) (if (/= detail 0) (mem-read 8 (+ detail 6)) 0)
                         ;; its outline: 0 contours, 0 points
                         (aref *fnt-block* s) (kmem-alloc 32 16))
                   (when (= (aref *fnt-mode* s) 1)
                     (fnt-once 4 "font: glyph outlines refused: no font rasterizer (an empty outline)"))
                   (mem-write 64 out (fnt-handle s) :le)
                   0))))))

(defhle "libSceFont" "sceFontDeleteGlyph" :ret :i32 :args ((mem :addr) (out :addr))
  (when (/= out 0)
    (let ((s (fnt-slot (mem-read 64 out :le) +fnt-glyph+)))
      (declare (type u64 s))
      (when (/= s 0) (fnt-free s 32)))
    (mem-write 64 out 0 :le))
  0)

(defhle "libSceFont" "sceFontGlyphDefineAttribute" :ret :i32 :args ((glyph :addr) (attr :i32) (old :addr))
  (let ((s (fnt-slot glyph +fnt-glyph+)))
    (declare (type u64 s))
    (when (/= old 0) (mem-write 32 old (if (/= s 0) (aref *fnt-attr* s) 0) :le))
    (when (/= s 0) (setf (aref *fnt-attr* s) (wrap 32 attr)))
    0))

(defhle "libSceFont" "sceFontGlyphRefersOutline" :ret :addr :args ((glyph :addr))
  (let ((s (fnt-slot glyph +fnt-glyph+)))
    (declare (type u64 s))
    (if (and (/= s 0) (= (aref *fnt-mode* s) 1)) (aref *fnt-block* s) 0)))

;;; ---- text sources, strings, characters ----------------------------------------------------------------

(defhle "libSceFont" "sceFontTextSourceInit" :ret :i32 :args ((src :addr) (text :addr) (size :u32) (parser :addr) (object :addr))
  (if (= src 0)
      +font-error-invalid-parameter+
      (let ((n (if (and (/= text 0) (= size 0)) (cstr-len (wrap 32 text) 4096) (wrap 32 size))))
        (declare (type u64 n))
        (guest-zero (wrap 32 src) 96)
        (mem-write 64 (+ src 8) text :le)
        (mem-write 64 (+ src 16) (if (/= text 0) (+ text n) 0) :le)
        (mem-write 64 (+ src 24) text :le)
        (mem-write 64 (+ src 32) parser :le) (mem-write 64 (+ src 40) object :le)
        (mem-write 64 (+ src 56) +font-writing-horizontal+ :le) (mem-write 64 (+ src 64) n :le)
        0)))
(defhle "libSceFont" "sceFontTextSourceRewind" :ret :i32 :args ((src :addr))
  (if (= src 0) +font-error-invalid-parameter+ (progn (mem-write 64 (+ src 24) (mem-read 64 (+ src 8) :le) :le) 0)))
(defhle "libSceFont" "sceFontTextSourceSetWritingForm" :ret :i32 :args ((src :addr) (form :i32))
  (if (= src 0) +font-error-invalid-parameter+ (progn (mem-write 64 (+ src 56) (wrap 32 form) :le) 0)))
(defhle "libSceFont" "sceFontTextSourceSetDefaultFont" :ret :i32 :args ((src :addr) (font :addr))
  (if (= src 0) +font-error-invalid-parameter+ (progn (mem-write 64 (+ src 48) font :le) 0)))

(defun fnt-utf8 (p end)
  "the code of the UTF-8 character at P (before END) -> its code, *FNT-UTF8-NEXT* after it; a lead byte
   whose sequence does not fit is its own code (KytyPS5's parse_text_bytes)"
  (declare (type u64 p end))
  (let ((c (mem-read 8 p)) (q (+ p 1)))
    (declare (type u64 c q))
    (when (/= (logand c #x80) 0)
      (cond ((and (= (logand c #xE0) #xC0) (< q end))
             (setq c (logior (ash (logand c #x1F) 6) (logand (mem-read 8 q) #x3F)) q (+ q 1)))
            ((and (= (logand c #xF0) #xE0) (< (+ q 1) end))
             (setq c (logior (ash (logand c #x0F) 12) (ash (logand (mem-read 8 q) #x3F) 6)
                             (logand (mem-read 8 (+ q 1)) #x3F))
                   q (+ q 2)))
            ((and (= (logand c #xF8) #xF0) (< (+ q 2) end))
             (setq c (logior (ash (logand c #x07) 18) (ash (logand (mem-read 8 q) #x3F) 12)
                             (ash (logand (mem-read 8 (+ q 1)) #x3F) 6) (logand (mem-read 8 (+ q 2)) #x3F))
                   q (+ q 3)))))
    (setq *fnt-utf8-next* q)
    c))

(defun fch-of (p)
  "the character at guest address P -> its index + 1, 0 when it is none"
  (declare (type u64 p))
  (if (and (/= *fnt-chars* 0) (>= p *fnt-chars*) (< p (+ *fnt-chars* (* 8 +fnt-chars+)))
           (= (logand (- p *fnt-chars*) 7) 0) (/= (aref *fch-str* (ash (- p *fnt-chars*) -3)) 0))
      (+ (ash (- p *fnt-chars*) -3) 1)
      0))
(defun fch-addr (i) (declare (type u64 i)) (+ *fnt-chars* (* 8 i)))

(defun fch-next (p)
  "the character after the one at P in its string, 0 when it is the last"
  (declare (type u64 p))
  (let ((c (fch-of p)))
    (declare (type u64 c))
    (if (= c 0)
        0
        (let ((s (aref *fch-str* (- c 1))))
          (declare (type u64 s))
          (if (< c (+ (aref *fnt-first* s) (aref *fnt-count* s))) (fch-addr c) 0)))))

(defun fch-prev (p)
  (declare (type u64 p))
  (let ((c (fch-of p)))
    (declare (type u64 c))
    (if (or (= c 0) (<= (- c 1) (aref *fnt-first* (aref *fch-str* (- c 1))))) 0 (fch-addr (- c 2)))))

(defun fch-run (n)
  "the first of N free characters in a row -> its index, +fnt-chars+ when there are none"
  (declare (type u64 n))
  (let ((start 0) (len 0) (r +fnt-chars+))
    (declare (type u64 start len r))
    (dotimes (i +fnt-chars+)
      (when (= r +fnt-chars+)
        (if (= (aref *fch-str* i) 0)
            (progn (when (= len 0) (setq start i)) (setq len (+ len 1)) (when (= len n) (setq r start)))
            (setq len 0))))
    r))

(defhle "libSceFont" "sceFontCreateString" :ret :i32 :args ((mem :addr) (src :addr) (detail :addr) (out :addr))
  (if (= out 0)
      +font-error-invalid-parameter+
      (let* ((dfont (if (and (/= detail 0) (/= (mem-read 64 (+ detail 8) :le) 0))
                        (mem-read 64 (+ detail 8) :le)
                        (if (/= src 0) (mem-read 64 (+ src 48) :le) 0)))
             (form (if (and (/= src 0) (/= (mem-read 64 (+ src 56) :le) 0))
                       (wrap 32 (mem-read 64 (+ src 56) :le))
                       +font-writing-horizontal+))
             (start (if (/= src 0) (mem-read 64 (+ src 8) :le) 0))
             (end (if (/= src 0) (mem-read 64 (+ src 16) :le) 0))
             (n 0) (p 0))
        (declare (type u64 dfont form start end n p))
        (when (and (/= src 0) (/= (mem-read 64 (+ src 32) :le) 0))
          (fnt-once 8 "font: a text parser (guest code) is not called; the text is read as UTF-8"))
        (when (or (= start 0) (= end 0)) (setq end start))
        (mem-write 64 out 0 :le)
        ;; counted first, then a run of free characters taken
        (setq p start)
        (loop while (< p end) do (fnt-utf8 p end) (setq p *fnt-utf8-next* n (+ n 1)))
        (let ((f0 (if (= n 0) 0 (fch-run n))) (s (fnt-new +fnt-string+)))
          (declare (type u64 f0 s))
          (cond ((= s 0) +font-error-allocation-failed+)
                ((= f0 +fnt-chars+)
                 (fnt-free s 0)
                 (fnt-once 16 "font: more than 8192 characters in strings, refused")
                 +font-error-allocation-failed+)
                (t
                 (when (= *fnt-chars* 0) (setq *fnt-chars* (kmem-alloc (* 8 +fnt-chars+) 16)))
                 (setf (aref *fnt-first* s) f0 (aref *fnt-count* s) n (aref *fnt-form* s) form
                       (aref *fnt-term-code* s) 0 (aref *fnt-term-order* s) 0)
                 (setq p start)
                 (dotimes (i n)
                   (let ((c (fnt-utf8 p end)))
                     (declare (type u64 c))
                     (setf (aref *fch-str* (+ f0 i)) s (aref *fch-font* (+ f0 i)) dfont
                           (aref *fch-code* (+ f0 i)) (wrap 32 c) (aref *fch-order* (+ f0 i)) p)
                     (setq p *fnt-utf8-next*)))
                 (when (/= src 0) (mem-write 64 (+ src 24) end :le))
                 (mem-write 64 out (fnt-handle s) :le)
                 0))))))

(defhle "libSceFont" "sceFontDestroyString" :ret :i32 :args ((out :addr))
  (when (/= out 0)
    (let ((s (fnt-slot (mem-read 64 out :le) +fnt-string+)))
      (declare (type u64 s))
      (when (/= s 0)
        (dotimes (i (aref *fnt-count* s)) (setf (aref *fch-str* (+ (aref *fnt-first* s) i)) 0))
        (fnt-free s 0)))
    (mem-write 64 out 0 :le))
  0)

(defhle "libSceFont" "sceFontStringGetWritingForm" :ret :i32 :args ((str :addr))
  (let ((s (fnt-slot str +fnt-string+))) (declare (type u64 s)) (if (/= s 0) (aref *fnt-form* s) +font-writing-horizontal+)))
(defhle "libSceFont" "sceFontStringGetTerminateCode" :ret :u32 :args ((str :addr))
  (let ((s (fnt-slot str +fnt-string+))) (declare (type u64 s)) (if (/= s 0) (aref *fnt-term-code* s) 0)))
(defhle "libSceFont" "sceFontStringGetTerminateOrder" :ret :addr :args ((str :addr))
  (let ((s (fnt-slot str +fnt-string+))) (declare (type u64 s)) (if (/= s 0) (aref *fnt-term-order* s) 0)))

(defun fnt-string-first (s)
  "the first character of string slot S (0 when none or empty)"
  (declare (type u64 s))
  (if (or (= s 0) (= (aref *fnt-count* s) 0)) 0 (fch-addr (aref *fnt-first* s))))

(defhle "libSceFont" "sceFontStringRefersTextCharacters" :ret :addr :args ((str :addr) (count :addr))
  (let ((s (fnt-slot str +fnt-string+)))
    (declare (type u64 s))
    (when (/= count 0) (mem-write 32 count (if (/= s 0) (aref *fnt-count* s) 0) :le))
    (fnt-string-first s)))

;; the characters from START (the string's first when 0) to LAST (its end when 0): their count
(defhle "libSceFont" "sceFontStringRefersRenderCharacters" :ret :addr :args ((str :addr) (start :addr) (last :addr) (count :addr))
  (let* ((f0 (if (= start 0) (fnt-string-first (fnt-slot str +fnt-string+)) start))
         (n 0) (found 0) (c f0))
    (declare (type u64 f0 n found c))
    (when (/= (fch-of f0) 0)
      (loop while (and (/= c 0) (= found 0))
            do (setq n (+ n 1))
               (if (= c last) (setq found 1) (setq c (fch-next c))))
      (when (and (= found 0) (/= last 0)) (setq n 0)))
    (when (/= count 0) (mem-write 32 count n :le))
    (if (/= n 0) f0 0)))

(defhle "libSceFont" "sceFontCharacterRefersTextNext" :ret :addr :args ((ch :addr)) (fch-next ch))
(defhle "libSceFont" "sceFontCharacterRefersTextBack" :ret :addr :args ((ch :addr)) (fch-prev ch))

(defun fnt-text-codes (codes ch term)
  (declare (type u64 codes ch term))
  (let ((c (fch-of ch)))
    (declare (type u64 c))
    (when (and (/= codes 0) (/= c 0))
      (guest-zero (wrap 32 codes) 64)
      (mem-write 64 codes (aref *fch-order* (- c 1)) :le)
      (mem-write 32 (+ codes 8) (aref *fch-code* (- c 1)) :le)
      (mem-write 64 (+ codes 16) ch :le) (mem-write 64 (+ codes 24) term :le)))
  nil)

(defhle "libSceFont" "sceFontCharactersRefersTextCodes" :ret :addr :args ((ch :addr) (term :addr) (codes :addr)) (fnt-text-codes codes ch term) codes)
(defhle "libSceFont" "sceFontTextCodesStepNext" :ret :addr :args ((codes :addr))
  (if (= codes 0)
      0
      (let* ((term (mem-read 64 (+ codes 24) :le)) (next (fch-next (mem-read 64 (+ codes 16) :le))))
        (declare (type u64 term next))
        (if (or (= next 0) (= next term)) 0 (progn (fnt-text-codes codes next term) codes)))))
(defhle "libSceFont" "sceFontTextCodesStepBack" :ret :addr :args ((codes :addr))
  (if (= codes 0)
      0
      (let* ((term (mem-read 64 (+ codes 24) :le)) (prev (fch-prev (mem-read 64 (+ codes 16) :le))))
        (declare (type u64 term prev))
        (if (= prev 0) 0 (progn (fnt-text-codes codes prev term) codes)))))

;; no bidirectional text: every level 0; no syllables; no format characters
(defhle "libSceFont" "sceFontCharacterGetBidiLevel" :ret :i32 :args ((ch :addr) (level :addr))
  (when (/= level 0) (mem-write 32 level 0 :le))
  (if (or (= (fch-of ch) 0) (= level 0)) +font-error-invalid-parameter+ 0))
(defhle "libSceFont" "sceFontCharacterGetSyllableStringState" :ret :i32 :args ((ch :addr) (state :addr))
  (if (or (= (fch-of ch) 0) (= state 0)) +font-error-invalid-parameter+ (progn (mem-write 32 state 0 :le) 0)))
(defhle "libSceFont" "sceFontCharacterLooksFormatCharacters" :ret :u32 :args ((ch :addr)) 0)
(defhle "libSceFont" "sceFontCharacterLooksWhiteSpace" :ret :u32 :args ((ch :addr))
  (let ((c (fch-of ch)))
    (declare (type u64 c))
    (if (= c 0)
        0
        (let ((code (aref *fch-code* (- c 1))))
          (declare (type u64 code))
          (if (or (= code 32) (= code 9) (= code 10) (= code 13)) 1 0)))))
(defhle "libSceFont" "sceFontCharacterGetTextFontCode" :ret :i32 :args ((ch :addr) (font :addr) (code :addr))
  (let ((c (fch-of ch)))
    (declare (type u64 c))
    (if (= c 0)
        +font-error-invalid-parameter+
        (progn (when (/= font 0) (mem-write 64 font (aref *fch-font* (- c 1)) :le))
               (when (/= code 0) (mem-write 32 code (aref *fch-code* (- c 1)) :le))
               0))))
(defhle "libSceFont" "sceFontCharacterGetTextOrder" :ret :i32 :args ((ch :addr) (order :addr))
  (let ((c (fch-of ch)))
    (declare (type u64 c))
    (if (or (= c 0) (= order 0))
        +font-error-invalid-parameter+
        (progn (mem-write 64 order (aref *fch-order* (- c 1)) :le) 0))))

;;; ---- writing: a string's characters stepped one glyph at a time -----------------------------------------

(defconstant +fnt-writing-block+ 176)

(defun fnt-writing (w)
  "the writing state of the SceFontWriting at W -> its slot, 0 when it has none"
  (declare (type u64 w))
  (if (= w 0) 0 (fnt-slot (mem-read 64 w :le) +fnt-writing+)))

(defhle "libSceFont" "sceFontWritingInit" :ret :i32 :args ((w :addr) (str :addr) (ch :addr))
  (if (= w 0)
      +font-error-invalid-parameter+
      ;; the state this SceFontWriting had is used again (KytyPS5 frees it and makes another)
      (let ((s (fnt-writing w)))
        (declare (type u64 s))
        (when (= s 0)
          (dotimes (i +fnt-slots+)
            (when (and (= s 0) (= (aref *fnt-kind* i) +fnt-writing+) (= (aref *fnt-owner* i) w)) (setq s i))))
        (when (= s 0)
          (setq s (fnt-new +fnt-writing+))
          (when (/= s 0) (setf (aref *fnt-block* s) (kmem-alloc +fnt-writing-block+ 16))))
        (if (= s 0)
            +font-error-allocation-failed+
            (let ((b (aref *fnt-block* s))
                  (next (if (/= (fch-of ch) 0) ch (fnt-string-first (fnt-slot str +fnt-string+)))))
              (declare (type u64 b next))
              (guest-zero (wrap 32 b) +fnt-writing-block+)
              (guest-zero (wrap 32 w) 256)
              (setf (aref *fnt-owner* s) w (aref *fnt-next* s) next (aref *fnt-cur* s) 0 (aref *fnt-attr* s) 0)
              (mem-write 64 w (fnt-handle s) :le) (mem-write 64 (+ w 8) b :le) (mem-write 64 (+ w 16) next :le)
              (mem-write 64 (+ w 24) (+ b 80) :le) (mem-write 64 (+ w 32) (+ b 144) :le)
              0)))))

(defhle "libSceFont" "sceFontWritingSetMaskInvisible" :ret :i32 :args ((w :addr) (mask :i32))
  (let ((s (fnt-writing w)))
    (declare (type u64 s))
    (if (= s 0) +font-error-invalid-writing+ (progn (setf (aref *fnt-attr* s) (wrap 32 mask)) 0))))

;; the next character's step: its glyph at the pen (the advance so far), the extent grown by its box
(defhle "libSceFont" "sceFontWritingRefersRenderStep" :ret :addr :args ((w :addr))
  (let ((s (fnt-writing w)))
    (declare (type u64 s))
    (if (or (= s 0) (= (fch-of (aref *fnt-next* s)) 0))
        (progn (when (/= s 0) (setf (aref *fnt-cur* s) 0)) 0)
        (let* ((b (aref *fnt-block* s)) (ch (aref *fnt-next* s)) (c (- (fch-of ch) 1))
               (font (aref *fch-font* c)) (lb (+ b 80)) (m (+ b 144))
               (f0 (if (= (logand (mem-read 32 (+ b 24) :le) #xFF) 0) 1 0))
               (x (fnt-f32 m)))
          (declare (type u64 b ch c font lb m f0 x))
          (setf (aref *fnt-cur* s) ch (aref *fnt-next* s) (fch-next ch))
          ;; the step
          (guest-zero (wrap 32 b) 72)
          (fnt-set-f32 b x) (mem-write 64 (+ b 16) font :le) (mem-write 32 (+ b 24) 1 :le)
          (mem-write 32 (+ b 28) (aref *fch-code* c) :le) (fnt-set-f32 (+ b 32) x)
          (fnt-metrics font (+ b 40))
          (fnt-set-f32 (+ b 8) (fnt-f32 (+ b 56)))
          ;; its letter step: one text, one glyph
          (guest-zero (wrap 32 lb) 64)
          (fnt-set-f32 lb x) (fnt-set-f32 (+ lb 8) (fnt-f32 (+ b 8)))
          (mem-write 32 (+ lb 16) 1 :le) (mem-write 32 (+ lb 24) 1 :le)
          (mem-write 8 (+ lb 32) 1) (mem-write 8 (+ lb 34) 1) (mem-write 8 (+ lb 37) 1) (mem-write 8 (+ lb 38) 1)
          ;; the extent
          (let* ((left (fadd :f32 :rne x (fnt-f32 (+ b 48)))) (right (fadd :f32 :rne left (fnt-f32 (+ b 40))))
                 (top (fneg :f32 (fnt-f32 (+ b 52)))) (bottom (fadd :f32 :rne top (fnt-f32 (+ b 44)))))
            (declare (type u64 left right top bottom))
            (if (= f0 1)
                (progn (fnt-set-f32 (+ m 8) top) (fnt-set-f32 (+ m 12) bottom)
                       (fnt-set-f32 (+ m 16) left) (fnt-set-f32 (+ m 20) right))
                (progn (fnt-set-f32 (+ m 8) (fnt-f32-min (fnt-f32 (+ m 8)) top))
                       (fnt-set-f32 (+ m 12) (fnt-f32-max (fnt-f32 (+ m 12)) bottom))
                       (fnt-set-f32 (+ m 16) (fnt-f32-min (fnt-f32 (+ m 16)) left))
                       (fnt-set-f32 (+ m 20) (fnt-f32-max (fnt-f32 (+ m 20)) right)))))
          (fnt-set-f32 m (fadd :f32 :rne x (fnt-f32 (+ b 8))))
          b))))

(defhle "libSceFont" "sceFontWritingRefersRenderStepCharacter" :ret :addr :args ((w :addr) (letter :addr))
  (let* ((s (fnt-writing w)) (ch (if (/= s 0) (aref *fnt-cur* s) 0)))
    (declare (type u64 s ch))
    (when (/= s 0) (setf (aref *fnt-cur* s) 0))
    (when (/= letter 0) (mem-write 64 letter (if (/= ch 0) (+ (aref *fnt-block* s) 80) 0) :le))
    ch))

(defhle "libSceFont" "sceFontWritingGetRenderMetrics" :ret :i32 :args ((w :addr) (out :addr))
  (let ((s (fnt-writing w)))
    (declare (type u64 s))
    (cond ((= s 0) +font-error-invalid-writing+)
          ((= out 0) +font-error-invalid-parameter+)
          (t (guest-move (wrap 32 out) (wrap 32 (+ (aref *fnt-block* s) 144)) 24) 0))))

;;; ---- writing lines: orders laid one after another ---------------------------------------------------------

(defconstant +fnt-line-block+ (+ 32 (* 64 64)))

(defhle "libSceFont" "sceFontCreateWritingLine" :ret :i32 :args ((mem :addr) (form :i32) (detail :addr) (out :addr))
  (if (= out 0)
      +font-error-invalid-parameter+
      (let ((s (fnt-new +fnt-line+)))
        (declare (type u64 s))
        (if (= s 0)
            +font-error-allocation-failed+
            (progn (setf (aref *fnt-form* s) (wrap 32 form) (aref *fnt-block* s) (kmem-alloc +fnt-line-block+ 16))
                   (fnt-writing-metrics (aref *fnt-block* s) 0)
                   (mem-write 64 out (fnt-handle s) :le)
                   0)))))

(defhle "libSceFont" "sceFontDestroyWritingLine" :ret :i32 :args ((out :addr))
  (when (/= out 0)
    (let ((s (fnt-slot (mem-read 64 out :le) +fnt-line+)))
      (declare (type u64 s))
      (when (/= s 0) (fnt-free s +fnt-line-block+)))
    (mem-write 64 out 0 :le))
  0)

(defmacro with-fnt-line (line &body body)
  "BODY on the writing line LINE (S its slot, B its block); INVALID_WRITING when it is not one"
  `(let ((s (fnt-slot ,line +fnt-line+)))
       (declare (type u64 s))
       (if (= s 0)
           +font-error-invalid-writing+
           (let ((b (aref *fnt-block* s)))
             (declare (type u64 b) (ignorable b))
             ,@body))))

(defhle "libSceFont" "sceFontWritingLineClear" :ret :i32 :args ((line :addr))
  (with-fnt-line line
    (setf (aref *fnt-count* s) 0 (aref *fnt-cursor* s) 0)
    (fnt-writing-metrics b 0)
    0))

;; an order of METRICS (one character's when 0) after the line's advance; its extent joins the line's
(defhle "libSceFont" "sceFontWritingLineWritesOrder" :ret :i32
  :args ((line :addr) (attr :u64) (metrics :addr) (orderer :addr))
 (with-fnt-line line
  (if (>= (aref *fnt-count* s) +fnt-line-steps+)
      (progn (fnt-once 32 "font: more than 64 orders on a writing line, refused") +font-error-functional-limit+)
      (let ((st (+ b 32 (* 64 (aref *fnt-count* s)))) (old (fnt-f32 b)))
        (declare (type u64 st old))
        (guest-zero (wrap 32 st) 64)
        (if (/= metrics 0) (guest-move (wrap 32 (+ st 40)) (wrap 32 metrics) 24) (fnt-writing-metrics (+ st 40) 1))
        (fnt-set-f32 st old)
        (fnt-set-f32 (+ st 8) (fnt-f32 (+ st 40))) (fnt-set-f32 (+ st 12) (fnt-f32 (+ st 44)))
        (mem-write 64 (+ st 24) orderer :le)
        (setf (aref *fnt-count* s) (+ (aref *fnt-count* s) 1) (aref *fnt-cursor* s) 0)
        (fnt-set-f32 b (fadd :f32 :rne old (fnt-f32 (+ st 40))))
        (fnt-set-f32 (+ b 4) (fadd :f32 :rne (fnt-f32 (+ b 4)) (fnt-f32 (+ st 44))))
        (let ((top (fnt-f32 (+ st 48))) (bottom (fnt-f32 (+ st 52)))
              (left (fadd :f32 :rne old (fnt-f32 (+ st 56)))) (right (fadd :f32 :rne old (fnt-f32 (+ st 60)))))
          (declare (type u64 top bottom left right))
          (if (= (aref *fnt-count* s) 1)
              (progn (fnt-set-f32 (+ b 8) top) (fnt-set-f32 (+ b 12) bottom)
                     (fnt-set-f32 (+ b 16) left) (fnt-set-f32 (+ b 20) right))
              (progn (fnt-set-f32 (+ b 8) (fnt-f32-min (fnt-f32 (+ b 8)) top))
                     (fnt-set-f32 (+ b 12) (fnt-f32-max (fnt-f32 (+ b 12)) bottom))
                     (fnt-set-f32 (+ b 16) (fnt-f32-min (fnt-f32 (+ b 16)) left))
                     (fnt-set-f32 (+ b 20) (fnt-f32-max (fnt-f32 (+ b 20)) right)))))
        0))))

;; the spaces: the advance the line's ([ANYPS5] WritingLine.cpp's argument order, advance first; KytyPS5
;; names them head, inline, tail, advance and writes the advance as head and tail), head, inline and tail 0:
;; no spacing between orders (*unverified*)
(defhle "libSceFont" "sceFontWritingLineGetOrderingSpace" :ret :i32
  :args ((line :addr) (advance :addr) (head :addr) (inline :addr) (tail :addr))
  (with-fnt-line line
    (when (/= advance 0) (fnt-set-f32 advance (fnt-f32 b)))
    (when (/= head 0) (fnt-set-f32 head 0))
    (when (/= inline 0) (fnt-set-f32 inline 0))
    (when (/= tail 0) (fnt-set-f32 tail 0))
    0))

(defhle "libSceFont" "sceFontWritingLineRefersRenderStep" :ret :addr :args ((line :addr))
  (let ((s (fnt-slot line +fnt-line+)))
    (declare (type u64 s))
    (if (or (= s 0) (>= (aref *fnt-cursor* s) (aref *fnt-count* s)))
        0
        (progn (setf (aref *fnt-cursor* s) (+ (aref *fnt-cursor* s) 1))
               (+ (aref *fnt-block* s) 32 (* 64 (- (aref *fnt-cursor* s) 1)))))))

(defhle "libSceFont" "sceFontWritingLineGetRenderMetrics" :ret :i32 :args ((line :addr) (out :addr))
  (with-fnt-line line
    (if (= out 0) +font-error-invalid-parameter+ (progn (guest-move (wrap 32 out) (wrap 32 b) 24) 0))))

;;; ---- libSceFontFt: the FreeType driver's selections, formats and font aliases --------------------------
;;; A selection is the {value, kind} pair KytyPS5 gives back (src/libs/libFontFt.cpp: kind 0 the library, 1
;;; the renderer; [ANYPS5] gives its driver table for value 0, else null); sceFontCreateLibrary and
;;; sceFontCreateRenderer do not read it. Every format is supported on a valid library ([ANYPS5]
;;; libSceFontFt/src/Driver.cpp asks FreeType for its module; the glyphs are refused anyway). The alias table
;;; is [ANYPS5] Export.cpp's layout (#x2020 bytes: magic #x1FA0 (u16) at 0, the count (u32) at 4, the index's
;;; top at 8, the strings' cursor at 16, their end at 24, the strings from 32, the index of {alias, target}
;;; pairs down from the end); an alias of a font id keeps the id (u32) as its target, not the font's name.

(defconstant +font-error-not-initialized+ #x80460020)
(defconstant +font-error-no-support-format+ #x80460019)
(defconstant +font-error-no-space+ #x8046005C)
(defconstant +fft-table-size+ #x2020)
(declaim (type u64 *fft-library* *fft-renderer* *fft-glyphs* *fft-aliases*))
(defparameter *fft-library* 0)
(defparameter *fft-renderer* 0)
(defparameter *fft-glyphs* 0)
(defparameter *fft-aliases* 0)

(defun fft-selection (value kind)
  "the {VALUE, KIND} selection of KIND (0 library, 1 renderer, 2 glyphs), one block each"
  (declare (type u64 value kind))
  (let ((b (cond ((= kind 0) *fft-library*) ((= kind 1) *fft-renderer*) (t *fft-glyphs*))))
    (declare (type u64 b))
    (when (= b 0)
      (setq b (kmem-alloc 16 16))
      (cond ((= kind 0) (setq *fft-library* b)) ((= kind 1) (setq *fft-renderer* b)) (t (setq *fft-glyphs* b))))
    (mem-write 32 b value :le)
    (mem-write 32 (+ b 4) kind :le)
    b))
(defhle "libSceFontFt" "sceFontSelectLibraryFt" :ret :addr :args ((value :i32)) (fft-selection value 0))
(defhle "libSceFontFt" "sceFontSelectRendererFt" :ret :addr :args ((value :i32)) (fft-selection value 1))
;; the glyph selection: [ANYPS5] only (its table for 0, else null); here a selection of kind 2 (*unverified*)
(defhle "libSceFontFt" "sceFontSelectGlyphsFt" :ret :addr :args ((selector :i32))
  (if (= selector 0) (fft-selection 0 2) 0))

(defhle "libSceFontFt" "sceFontFtSupportBdf" :ret :i32 :args ((lib :addr)) (fnt-library-call lib))
(defhle "libSceFontFt" "sceFontFtSupportCid" :ret :i32 :args ((lib :addr)) (fnt-library-call lib))
(defhle "libSceFontFt" "sceFontFtSupportOpenType" :ret :i32 :args ((lib :addr)) (fnt-library-call lib))
(defhle "libSceFontFt" "sceFontFtSupportOpenTypeOtf" :ret :i32 :args ((lib :addr)) (fnt-library-call lib))
(defhle "libSceFontFt" "sceFontFtSupportOpenTypeTtf" :ret :i32 :args ((lib :addr)) (fnt-library-call lib))
(defhle "libSceFontFt" "sceFontFtSupportPcf" :ret :i32 :args ((lib :addr)) (fnt-library-call lib))
(defhle "libSceFontFt" "sceFontFtSupportPfr" :ret :i32 :args ((lib :addr)) (fnt-library-call lib))
(defhle "libSceFontFt" "sceFontFtSupportSystemFonts" :ret :i32 :args ((lib :addr)) (fnt-library-call lib))
(defhle "libSceFontFt" "sceFontFtSupportTrueType" :ret :i32 :args ((lib :addr)) (fnt-library-call lib))
(defhle "libSceFontFt" "sceFontFtSupportTrueTypeGx" :ret :i32 :args ((lib :addr)) (fnt-library-call lib))
(defhle "libSceFontFt" "sceFontFtSupportType1" :ret :i32 :args ((lib :addr)) (fnt-library-call lib))
(defhle "libSceFontFt" "sceFontFtSupportType42" :ret :i32 :args ((lib :addr)) (fnt-library-call lib))
(defhle "libSceFontFt" "sceFontFtSupportWinFonts" :ret :i32 :args ((lib :addr)) (fnt-library-call lib))
(defhle "libSceFontFt" "sceFontFtSupportFontFormats" :ret :i32 :args ((lib :addr) (formats :u32))
  (cond ((= (fnt-slot lib +fnt-library+) 0) +font-error-invalid-library+)
        ((/= (logand formats #xFFFFFF00) 0) +font-error-no-support-format+)
        (t 0)))

(defun fft-table ()
  "the alias table, 0 when it is not set up"
  (if (and (/= *fft-aliases* 0) (= (mem-read 16 *fft-aliases* :le) #x1FA0)) *fft-aliases* 0))
(defhle "libSceFontFt" "sceFontFtInitAliases" :ret :i32 :args ((aliases :addr))
  (if (= aliases 0)
      +font-error-invalid-parameter+
      (let ((cur (mem-read 64 aliases :le)))
        (declare (type u64 cur))
        (when (= *fft-aliases* 0) (setq *fft-aliases* (kmem-alloc +fft-table-size+ 16)))
        (if (and (/= cur *fft-aliases*) (> cur #x10))
            +font-error-invalid-parameter+
            (let ((tb *fft-aliases*))
              (declare (type u64 tb))
              (guest-zero (wrap 32 tb) 32)
              (mem-write 16 tb #x1FA0 :le)
              (mem-write 64 (+ tb 8) (+ tb +fft-table-size+) :le)
              (mem-write 64 (+ tb 16) (+ tb 32) :le)
              (mem-write 64 (+ tb 24) (+ tb +fft-table-size+) :le)
              (mem-write 64 aliases tb :le)
              0)))))
(defhle "libSceFontFt" "sceFontFtTermAliases" :ret :i32 :args ((aliases :addr))
  (if (= aliases 0)
      +font-error-invalid-parameter+
      (let ((tb (mem-read 64 aliases :le)))
        (declare (type u64 tb))
        (mem-write 64 aliases 0 :le)
        (if (or (< tb #x11) (/= tb (fft-table)))
            +font-error-not-initialized+
            (progn (guest-zero (wrap 32 tb) 32) 0)))))

(defun fft-add (alias target size)
  "ALIAS (a C string) then SIZE bytes from TARGET (a guest address; with SIZE 0 the u32 TARGET itself) into
   the table, and an index entry for them -> 0 or the error"
  (declare (type u64 alias target size))
  (let* ((tb (fft-table))
         (cur (if (= tb 0) 0 (mem-read 64 (+ tb 16) :le)))
         (end (if (= tb 0) 0 (mem-read 64 (+ tb 24) :le)))
         (la (if (= alias 0) 0 (cstr-len (wrap 32 alias) 256)))
         (need (+ la 1 (if (= size 0) 4 size) 16)))
    (declare (type u64 tb cur end la need))
    (cond ((= tb 0) +font-error-not-initialized+)
          ((or (= alias 0) (< end cur)) +font-error-invalid-parameter+)
          ((>= need (- end cur)) +font-error-no-space+)
          (t (guest-move (wrap 32 cur) (wrap 32 alias) la)
             (mem-write 8 (+ cur la) 0)
             (if (= size 0)
                 (mem-write 32 (+ cur la 1) target :le)
                 (guest-move (wrap 32 (+ cur la 1)) (wrap 32 target) size))
             (let ((top (mem-read 64 (+ tb 8) :le)))
               (declare (type u64 top))
               (mem-write 64 (- top 16) cur :le)
               (mem-write 64 (- top 8) (+ cur la 1) :le)
               (mem-write 64 (+ tb 8) (- top 16) :le)
               (mem-write 32 (+ tb 4) (+ (mem-read 32 (+ tb 4) :le) 1) :le)
               (mem-write 64 (+ tb 16) (+ cur need -16) :le)
               (mem-write 64 (+ tb 24) (- top 16) :le))
             0))))
(defhle "libSceFontFt" "sceFontFtSetAliasFont" :ret :i32 :args ((alias :addr) (id :u32)) (fft-add alias id 0))
(defhle "libSceFontFt" "sceFontFtSetAliasPath" :ret :i32 :args ((alias :addr) (path :addr))
  (if (or (= path 0) (= (mem-read 8 path) 0))
      (if (= (fft-table) 0) +font-error-not-initialized+ +font-error-invalid-parameter+)
      (fft-add alias path (+ (cstr-len (wrap 32 path) 1024) 1))))
