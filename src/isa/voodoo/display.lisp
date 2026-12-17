;;;; display.lisp - the card as a display: its video set-up, a picture through the LFB, the swap.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A machine with no GPU of its own to match (the N64's VI picture, a frame drawn in guest
;;;; memory) shows its picture on the card: the card's video is set up for 640 x 480 at 60 Hz,
;;;; 16 bits a pixel, two colour buffers and a depth buffer, and it drives the monitor. Each
;;;; picture goes into the back buffer through the linear frame buffer (LFB) window, then a
;;;; swap shows it. The steps are the order of [OPTN64] core/dos/voodoo.s (voodoo_init,
;;;; vd_copyimg, vd_swap); the fields are [SST1] 5 and [V2SPEC] 5 (fields.lisp):
;;;;
;;;;   1. reset: fbiInit1's video timing reset, fbiInit0's graphics and FIFO resets, idle,
;;;;      the resets off, idle ([V2SPEC] 5.52, 5.53)
;;;;   2. timing: hSync, vSync, backPorch, videoDimensions ([V2SPEC] 5.44-5.47), the values
;;;;      of [OPTN64] for 640 x 480 at 60 Hz
;;;;   3. the dot clock: the DAC's PLL 0 through dacData (index 4 then the PLL's M and N
;;;;      words at index 5), as [OPTN64] writes them for the ICS5342-type DAC that [86BOX]
;;;;      models. The DAC is a part of the board, not of the Voodoo: another board's DAC
;;;;      needs other writes (a gap, named here: no board's DAC is described)
;;;;   4. the tiles across (640 / 32 = 20: fbiInit1 bits 7:4 and 24, fbiInit6 bit 30 on the
;;;;      Voodoo2) with the video reset off; the buffers 150 pages of 4 KiB apart (fbiInit2)
;;;;   5. a straight gamma ramp in the 33 entries of the CLUT (clutData)
;;;;   6. VGA pass-through: fbiInit0 bit 0, the card drives the monitor
;;;;   7. both colour buffers black and the depth buffer far, by fastfillCMD
;;;;
;;;; Every write and read goes through VD-OUT and VD-IN: to the card when VD-CARD-OPEN
;;;; (host.lisp) found one, else to the reference Voodoo *VD-REF* (state.lisp, raster.lisp),
;;;; which takes the same writes. So a build with no card (and a test on any host) runs the
;;;; same steps and shows the same picture in the reference's frame buffer. The reference is
;;;; never busy: its status reads an empty FIFO and an idle engine.
;;;;
;;;; The interface (for a machine's presenter, and for the drawing that the card does for a
;;;; guest GPU):
;;;;
;;;;   (vd-display-open)          -> 1 the card, 0 the reference; the set-up above
;;;;   (vd-display-use)           the same, once: a second user (the presenter after a guest's
;;;;                                 pair, src/present/vdframe.lisp) finds it open
;;;;   (vd-out16 offset v)        a 16-bit LFB write: one pixel
;;;;   (vd-restore name)          register NAME written again with the value last written
;;;;                                 through VD-OUT (*VD-SHADOW*): a user that changed it for
;;;;                                 a while gives it back to the user that set it
;;;;   (vd-lfb-in offset)          -> a 32-bit LFB read: two pixels of lfbMode's read buffer
;;;;   (vd-lfb-in16 x y)           -> one pixel of it, 16 bits
;;;;   (vd-display-begin w h)     -> the scale (1, or 2 when W x H fits twice): LFB writes to
;;;;                                 the back buffer in RGB 565
;;;;   (vd-display-put2 x y c0 c1) two 565 pixels at (X, Y) and (X + 1, Y) of the picture, X
;;;;                                 even, scaled to the screen
;;;;   (vd-display-swap)          the back buffer shown (swapbufferCMD, no wait for the
;;;;                                 vertical retrace)
;;;;   (vd-display-close)         VGA pass-through off: the VGA card has the monitor again
;;;;
;;;; A guest GPU's drawing on the card draws into the back buffer after VD-DISPLAY-OPEN and
;;;; calls VD-DISPLAY-SWAP; it does not set up the video again.

(in-package :isa.voodoo)

(defconstant +vd-screen-w+ 640)
(defconstant +vd-screen-h+ 480)
;; the buffers' distance in 4 KiB pages: 640 x 480 pixels of 2 bytes ([V2SPEC] 5.54: "150 for 640x480")
(defconstant +vd-screen-pages+ 150)
;; BAR0's windows ([SST1] 4): registers, the LFB, texture memory
(defconstant +vd-lfb-base+ #x400000)
(defconstant +vd-tex-base+ #x800000)

(declaim (type u8 *vd-card*))
(defparameter *vd-card* 0)
(declaim (type vd *vd-ref*))
(defvar *vd-ref* (make-vd))
(declaim (type u32 *vd-scale*))
(defparameter *vd-scale* 1)
(declaim (type u8 *vd-open*))
(defparameter *vd-open* 0)
;; the last value written through VD-OUT to each register of the FBI's 256 (offsets below #x400:
;; the chip field 0), whether to the card or to the reference
(declaim (type (simple-array u32 (256)) *vd-shadow*))
(defvar *vd-shadow* (make-array 256 :element-type 'u32 :initial-element 0))

(defmacro vd-reg-at (name) `(vd-reg-address ,name))

(defun vd-out (offset v)
  "a 32-bit write at OFFSET of BAR0: to the card, or else to the reference. A 16-bit LFB format
   takes two pixels a word, the low half at the lower address ([SST1] 5.20: X in address bits
   10:1, Y in bits 20:11)"
  (declare (type u32 offset v))
  (when (< offset #x400)
    (setf (aref *vd-shadow* (ldb (byte 8 2) offset)) v))
  (if (= *vd-card* 1)
      (host-vd-write32 offset v)
      (cond ((< offset +vd-lfb-base+) (vd-write *vd-ref* offset v))
            ((< offset +vd-tex-base+)
             (let ((x (ldb (byte 10 1) offset)) (y (ldb (byte 10 11) offset)))
               (vd-lfb-write16 *vd-ref* x y (ldb (byte 16 0) v))
               (vd-lfb-write16 *vd-ref* (+ x 1) y (ldb (byte 16 16) v))))
            (t (vd-tex-write *vd-ref* offset v))))
  nil)

(defun vd-out16 (offset v)
  "a 16-bit write at OFFSET of the LFB window: the one pixel (X, Y) of a 16-bit format ([SST1]
   5.20: X in address bits 10:1, Y in bits 20:11); to the card, or else to the reference"
  (declare (type u32 offset v))
  (if (= *vd-card* 1)
      (host-vd-write16 offset v)
      (vd-lfb-write16 *vd-ref* (ldb (byte 10 1) offset) (ldb (byte 10 11) offset) (ldb (byte 16 0) v)))
  nil)

(defmacro vd-restore (name)
  "register NAME written again with the value last written to it through VD-OUT"
  `(vd-out (vd-reg-at ,name) (aref *vd-shadow* (ash (vd-reg-at ,name) -2))))

(defun vd-in (offset)
  "a 32-bit read of a register at OFFSET: from the card, or else the reference's: its status
   is an empty PCI FIFO (#x3F) and memory FIFO (#xFFFF), no vertical retrace, idle, and the
   buffer it shows ([V2SPEC] 5.1); another register reads as last written"
  (declare (type u32 offset))
  (cond ((= *vd-card* 1) (host-vd-read32 offset))
        ((= offset (vd-reg-at "status"))
         (logior #x3F (ash 1 6) (ash (vd-front *vd-ref*) 10) (ash #xFFFF 12)))
        ((= offset (vd-reg-at "fbiPixelsIn")) (logand (vd-pixels-in *vd-ref*) #xFFFFFF))
        ((= offset (vd-reg-at "fbiChromaFail")) (logand (vd-chroma-fail *vd-ref*) #xFFFFFF))
        ((= offset (vd-reg-at "fbiZfuncFail")) (logand (vd-zfunc-fail *vd-ref*) #xFFFFFF))
        ((= offset (vd-reg-at "fbiAfuncFail")) (logand (vd-afunc-fail *vd-ref*) #xFFFFFF))
        ((= offset (vd-reg-at "fbiPixelsOut")) (logand (vd-pixels-out *vd-ref*) #xFFFFFF))
        ((and (vd-has-register "fbiTrianglesOut") (= offset (with-model (voodoo) (feature-case (:setup (vd-reg-at "fbiTrianglesOut")) (t #xFFFFFFFF)))))
         (logand (vd-triangles *vd-ref*) #xFFFFFF))
        (t (aref (vd-reg *vd-ref*) (ldb (byte 8 2) offset)))))

(defun vd-lfb-in (offset)
  "a 32-bit LFB read at OFFSET of BAR0 (from +vd-lfb-base+): pixels (X, Y) in the low half and
   (X + 1, Y) in the high half of lfbMode's read buffer, 16 bits each ([SST1] 5.20: X in address
   bits 10:1, Y in bits 20:11); from the card, or else the reference's (vd-lfb-read16). Wait for
   the card to be idle first (vd-idle) to read what was drawn."
  (declare (type u32 offset))
  (if (= *vd-card* 1)
      (host-vd-read32 offset)
      (let ((x (ldb (byte 10 1) offset)) (y (ldb (byte 10 11) offset)))
        (logior (vd-lfb-read16 *vd-ref* x y) (ash (vd-lfb-read16 *vd-ref* (+ x 1) y) 16)))))

(defun vd-lfb-in16 (x y)
  "pixel (X, Y) of lfbMode's read buffer, 16 bits, through vd-lfb-in"
  (declare (type u32 x y))
  (let ((w (vd-lfb-in (+ +vd-lfb-base+ (ash (ldb (byte 10 0) y) 11) (ash (logand x #x3FE) 1)))))
    (declare (type u32 w))
    (if (logbitp 0 x) (ldb (byte 16 16) w) (ldb (byte 16 0) w))))

(defun vd-fifo-wait (n)
  "until the PCI FIFO has N free entries (N below 64: [V2SPEC] 5.1, bits 5:0)"
  (declare (type u32 n))
  (loop while (< (ldb (byte 6 0) (vd-in (vd-reg-at "status"))) n))
  nil)

(defun vd-idle ()
  "until the card is idle: a nopCMD, then the busy bit ([V2SPEC] 5.1 bit 9) clear in two reads
   in a row, as [OPTN64] waits"
  (vd-out (vd-reg-at "nopCMD") 0)
  (let ((clear 0))
    (declare (type u32 clear))
    (loop while (< clear 2)
          do (setq clear (if (logbitp 9 (vd-in (vd-reg-at "status"))) 0 (+ clear 1)))))
  nil)

(defun vd-modify (offset clear set)
  "the register at OFFSET read, the bits CLEAR off and SET on, written back"
  (declare (type u32 offset clear set))
  (vd-out offset (logior (logand (vd-in offset) (logxor clear #xFFFFFFFF)) set)))

(defun vd-display-layout (width pages)
  "rows of WIDTH pixels (a multiple of 32: the Voodoo2's tiles of 32, [V2SPEC] 5.53 fbiInit1
   bits 7:4 and 24, fbiInit6 bit 30; the SST-1's of 64, [SST1] 5.43), the video reset off; the
   buffers PAGES of 4 KiB apart (fbiInit2, [V2SPEC] 5.54). The video unit reads the shown
   buffer's rows at that width: a picture narrower than the rows is shown at their left
   (unverified on a card for rows wider than the screen)"
  (declare (type u32 width pages))
  (let* ((n (with-model (voodoo) (feature-case (:setup (floor width 32)) (t (* 2 (floor width 64))))))
         (i1 (vd-set-field fbiInit1 tiles (vd-in (vd-reg-at "fbiInit1")) (ldb (byte 4 1) n))))
    (declare (type u32 n i1))
    (with-model (voodoo)
      (feature-case
        (:setup (setq i1 (vd-set-field fbiInit1 tiles-5 i1 (ldb (byte 1 5) n)))
                (vd-out (vd-reg-at "fbiInit6")
                        (vd-set-field fbiInit6 tiles-0 (vd-in (vd-reg-at "fbiInit6")) (ldb (byte 1 0) n))))
        (t nil)))
    (vd-out (vd-reg-at "fbiInit1") (vd-set-field fbiInit1 video-reset i1 0)))
  (vd-out (vd-reg-at "fbiInit2")
          (vd-set-field fbiInit2 buffer-offset (vd-in (vd-reg-at "fbiInit2")) pages))
  nil)

(defun vd-video-setup ()
  "steps 1 to 6 of the header: reset, 640 x 480 timing, the dot clock, tiles, buffers, gamma,
   VGA pass-through"
  ;; 1. reset ([V2SPEC] 5.52 bits 1, 2; 5.53 bit 8)
  (vd-modify (vd-reg-at "fbiInit1") 0 (vd-set-field fbiInit1 video-reset 0 1))
  (vd-modify (vd-reg-at "fbiInit0") 0 6)
  (vd-idle)
  (vd-modify (vd-reg-at "fbiInit0") 7 0)
  (vd-idle)
  ;; 2. timing ([OPTN64]: sync 96 then 704, 2 then 523 lines; back porch 48 and 33)
  (vd-out (vd-reg-at "hSync") (logior 96 (ash 704 16)))
  (vd-out (vd-reg-at "vSync") (logior 2 (ash 523 16)))
  (vd-out (vd-reg-at "backPorch") (logior 48 (ash 33 16)))
  (vd-out (vd-reg-at "videoDimensions") (logior (- +vd-screen-w+ 1) (ash +vd-screen-h+ 16)))
  ;; 3. PLL 0 of the DAC: 14.318 MHz * 55 / 16 / 2 ([OPTN64])
  (vd-out (vd-reg-at "dacData") (ash 4 8))
  (vd-out (vd-reg-at "dacData") (logior (ash 5 8) #x35))
  (vd-out (vd-reg-at "dacData") (logior (ash 5 8) #x2E))
  ;; 4. tiles of 32 pixels across, the video reset off; the buffers' distance
  (vd-display-layout +vd-screen-w+ +vd-screen-pages+)
  ;; 5. gamma: entry i is i * 8, at most 255, for red, green and blue
  (dotimes (i 33)
    (let ((v (min 255 (* i 8))))
      (vd-out (vd-reg-at "clutData") (logior (ash i 24) (* v #x010101)))))
  ;; 6. the card drives the monitor
  (vd-modify (vd-reg-at "fbiInit0") 0 1)
  (vd-idle)
  nil)

(defun vd-display-clear ()
  "step 7: both colour buffers black, the depth buffer at its far value"
  (vd-fifo-wait 8)
  (vd-out (vd-reg-at "clipLeftRight") +vd-screen-w+)
  (vd-out (vd-reg-at "clipLowYHighY") +vd-screen-h+)
  (vd-out (vd-reg-at "color1") 0)
  (vd-out (vd-reg-at "zaColor") #xFFFF)
  (let ((m (vd-set-field fbzMode aux-write (vd-set-field fbzMode rgb-write 0 1) 1)))
    (declare (type u32 m))
    (vd-out (vd-reg-at "fbzMode") m)
    (vd-out (vd-reg-at "fastfillCMD") 0)
    (vd-out (vd-reg-at "fbzMode") (vd-set-field fbzMode draw-buffer m 1))
    (vd-out (vd-reg-at "fastfillCMD") 0))
  (vd-out (vd-reg-at "lfbMode") 0)
  (vd-idle)
  nil)

(defun vd-display-open ()
  "the card if there is one (else the reference), set up as the display: 1 the card, 0 the
   reference"
  (setq *vd-card* (if (= (vd-card-open) 1) 1 0))
  (when (= *vd-card* 0) (vd-reset *vd-ref*))
  (dotimes (i 256) (setf (aref *vd-shadow* i) 0))
  (vd-video-setup)
  (vd-display-clear)
  (setq *vd-open* 1)
  *vd-card*)

(defun vd-display-use ()
  "the display, opened by the first user only (VD-DISPLAY-OPEN): 1 the card, 0 the reference"
  (if (= *vd-open* 1) *vd-card* (vd-display-open)))

(defun vd-display-begin (w h)
  "a picture of W x H to come: LFB writes in RGB 565 ([SST1] 5.20 format 0) to the back
   buffer; the scale, 2 when the picture fits the screen twice, else 1"
  (declare (type u32 w h))
  (setq *vd-scale* (if (and (<= (* 2 w) +vd-screen-w+) (<= (* 2 h) +vd-screen-h+)) 2 1))
  (vd-fifo-wait 1)
  (vd-out (vd-reg-at "lfbMode") (vd-set-field lfbMode write-buffer 0 1))
  *vd-scale*)

(defun vd-display-put2 (x y c0 c1)
  "pixels (X, Y) and (X + 1, Y) of the picture (X even), RGB 565, into the back buffer at the
   scale; pixels past the screen are dropped"
  (declare (type u32 x y c0 c1))
  (if (= *vd-scale* 2)
      (let ((sx (* 2 x)) (sy (* 2 y)) (w0 (* c0 #x10001)) (w1 (* c1 #x10001)))
        (declare (type u32 sx sy w0 w1))
        (when (and (< (+ sx 3) +vd-screen-w+) (< (+ sy 1) +vd-screen-h+))
          (dotimes (r 2)
            (let ((a (+ +vd-lfb-base+ (ash (+ sy r) 11) (ash sx 1))))
              (vd-out a w0)
              (vd-out (+ a 4) w1)))))
      (when (and (< (+ x 1) +vd-screen-w+) (< y +vd-screen-h+))
        (vd-out (+ +vd-lfb-base+ (ash y 11) (ash x 1)) (logior c0 (ash c1 16)))))
  nil)

(defun vd-display-swap ()
  "the back buffer shown now (swapbufferCMD 0: no wait for the vertical retrace)"
  (vd-fifo-wait 1)
  (vd-out (vd-reg-at "swapbufferCMD") 0)
  nil)

(defun vd-display-close ()
  "VGA pass-through off: the monitor goes back to the VGA card"
  (vd-modify (vd-reg-at "fbiInit0") 1 0)
  (setq *vd-open* 0)
  nil)

(defun vd-rgb565 (rgba)
  "#xRRGGBBAA as RGB 565 (the high bits of each channel)"
  (declare (type u32 rgba))
  (logior (ash (ldb (byte 5 27) rgba) 11) (ash (ldb (byte 6 18) rgba) 5) (ldb (byte 5 11) rgba)))

;;; ---- chip-indexed register shadow, LFB I/O, and fastfill helpers --------------------------------

(declaim (type (simple-array u32 (1024)) *vd-chip-shadow*)
         (type (simple-array u8 (1024)) *vd-chip-shadow-set*))
(defvar *vd-chip-shadow* (make-array 1024 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *vd-chip-shadow-set* (make-array 1024 :element-type '(unsigned-byte 8) :initial-element 0))

(defun vd-shadow-reset ()
  "Clear chip-indexed register shadow valid bits."
  (dotimes (i 1024) (setf (aref *vd-chip-shadow-set* i) 0))
  nil)

(defun vd-shadow-write (address v chip)
  "Write register ADDRESS on CHIP through VD-OUT, record shadow, and return 1."
  (declare (type u32 address v) (type u8 chip))
  (let ((i (logand (ash (logior address (ash chip 10)) -2) 1023)))
    (setf (aref *vd-chip-shadow* i) v (aref *vd-chip-shadow-set* i) 1)
    (vd-out (logior address (ash chip 10)) v))
  1)

(defun vd-shadow-write-state (address v chip)
  "Write register ADDRESS on CHIP only when changed from shadow; return 1 if written, 0 if skipped."
  (declare (type u32 address v) (type u8 chip))
  (let ((i (logand (ash (logior address (ash chip 10)) -2) 1023)))
    (if (and (= (aref *vd-chip-shadow-set* i) 1) (= (aref *vd-chip-shadow* i) v))
        0
        (vd-shadow-write address v chip))))

(defun vd-lfb-out (x y c0 c1)
  "Write pixels (X, Y) and (X + 1, Y) (X even) through the LFB."
  (declare (type s32 x y) (type u32 c0 c1))
  (vd-out (+ +vd-lfb-base+ (ash y 11) (ash x 1)) (logior c0 (ash c1 16))))

(defun vd-lfb-out16 (x y v)
  "Write single 16-bit pixel (X, Y) through the LFB."
  (declare (type s32 x y) (type u16 v))
  (vd-out16 (+ +vd-lfb-base+ (ash y 11) (ash x 1)) v))

(defun vd-lfb-mode-val (format write-buf lanes read-buf)
  "Pack an lfbMode register value from WRITE-FORMAT, WRITE-BUFFER, LANES, and READ-BUFFER."
  (declare (type u8 format write-buf lanes read-buf))
  (logior (vd-set-field lfbMode write-format 0 format)
          (vd-set-field lfbMode write-buffer 0 write-buf)
          (vd-set-field lfbMode lanes 0 lanes)
          (vd-set-field lfbMode read-buffer 0 read-buf)))

(defun vd-shadow-clip (x0 y0 x1 y1)
  "Set clipLeftRight and clipLowYHighY via shadowed writes; return register write count."
  (declare (type s32 x0 y0 x1 y1))
  (+ (vd-shadow-write-state (vd-reg-at "clipLeftRight") (logior (ash x0 16) x1) 0)
     (vd-shadow-write-state (vd-reg-at "clipLowYHighY") (logior (ash y0 16) y1) 0)))

(defun vd-shadow-fastfill (z color-or-z buffer)
  "Set zaColor (Z=1) or color1 (Z=0) and fbzMode via shadowed writes, emit fastfillCMD, and return write count."
  (declare (type u8 z buffer) (type u32 color-or-z))
  (let ((w 0))
    (declare (type u32 w))
    (if (= z 1)
        (setq w (+ (vd-shadow-write-state (vd-reg-at "zaColor") color-or-z 0)
                   (vd-shadow-write-state (vd-reg-at "fbzMode")
                                          (logior (vd-set-field fbzMode aux-write 0 1)
                                                  (vd-set-field fbzMode draw-buffer 0 buffer)
                                                  (vd-set-field fbzMode clip 0 1))
                                          0)))
        (setq w (+ (vd-shadow-write-state (vd-reg-at "color1") color-or-z 0)
                   (vd-shadow-write-state (vd-reg-at "fbzMode")
                                          (logior (vd-set-field fbzMode rgb-write 0 1)
                                                  (vd-set-field fbzMode draw-buffer 0 buffer)
                                                  (vd-set-field fbzMode clip 0 1))
                                          0))))
    (+ w (vd-shadow-write (vd-reg-at "fastfillCMD") 0 0))))

(defmacro do-vd-lfb-read-box ((x y word x0 y0 x1 y1 down-count) &body body)
  "Read pixel pairs across [X0, X1) x [Y0, Y1) from the LFB, adding 2 per pair to DOWN-COUNT and running BODY per pixel."
  (let ((x2 (gensym "X2")) (pair (gensym "PAIR")) (i (gensym "I")))
    `(progn
       (vd-idle)
       (loop for ,y from ,y0 below ,y1 do
         (loop for ,x2 from (logand ,x0 (lognot 1)) below ,x1 by 2 do
           (let ((,pair (vd-lfb-in (+ +vd-lfb-base+ (ash ,y 11) (ash ,x2 1)))))
             (setq ,down-count (wrap 64 (+ ,down-count 2)))
             (dotimes (,i 2)
               (let ((,x (+ ,x2 ,i)))
                 (when (and (<= ,x0 ,x) (< ,x ,x1))
                   (let ((,word (ldb (byte 16 (* 16 ,i)) ,pair)))
                     (declare (type u16 ,word))
                     ,@body))))))))))

;;; ---- TMU0 upload ring, register setup, and 12.4 triangle/plane setup ----------------------------

(defconstant +vd-tex-base-idx+ 0)
(defconstant +vd-tex-w+ 1)
(defconstant +vd-tex-h+ 2)
(defconstant +vd-tex-format+ 3)
(defconstant +vd-tex-lod+ 4)
(defconstant +vd-tex-aspect+ 5)
(defconstant +vd-tex-wider+ 6)
(defconstant +vd-tex-clamp-s+ 7)
(defconstant +vd-tex-clamp-t+ 8)
(defconstant +vd-tmu-up-entries+ 64)

(declaim (type (simple-array u64 (64)) *vd-tmu-up-hash*)
         (type (simple-array u32 (64)) *vd-tmu-up-base*)
         (type (simple-array u8 (64)) *vd-tmu-up-set*)
         (type u32 *vd-tmu-next* *vd-tmu-up-round* *vd-tmu-last-texels*)
         (type u8 *vd-tmu-wrapped*))
(defvar *vd-tmu-up-hash* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))
(defvar *vd-tmu-up-base* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *vd-tmu-up-set* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defvar *vd-tmu-next* 0)
(defvar *vd-tmu-up-round* 0)
(defvar *vd-tmu-last-texels* 0)
(defvar *vd-tmu-wrapped* 0)

(defun vd-pow2 (n)
  "Smallest power of two >= N."
  (declare (type s32 n))
  (let ((w 1))
    (declare (type s32 w))
    (loop while (< w n) do (setq w (* w 2)))
    w))

(defun vd-log2 (n)
  "Floor log2 of positive integer N."
  (declare (type s32 n))
  (- (integer-length n) 1))

(defun vd-round-div (a d)
  "A / D rounded to nearest, half to even (static-subset CL ROUND)."
  (declare (type s64 a d))
  (let* ((q (floor a d)) (m (- a (* q d))))
    (declare (type s64 q m))
    (if (or (> (* 2 m) d) (and (= (* 2 m) d) (logbitp 0 q))) (+ q 1) q)))

(defun vd-tmu-reset ()
  "Clear TMU0 texture memory ring and upload deduplication cache."
  (dotimes (i +vd-tmu-up-entries+) (setf (aref *vd-tmu-up-set* i) 0))
  (setq *vd-tmu-next* 0 *vd-tmu-up-round* 0 *vd-tmu-last-texels* 0 *vd-tmu-wrapped* 0)
  nil)

(defmacro vd-tmu-regs (tex-entry persp bilinear)
  "Set TMU0 textureMode, tLOD, texBaseAddr from TEX-ENTRY via shadowed writes; return write count."
  (let ((gte (gensym "TEX-ENTRY")) (gp (gensym "PERSP")) (gb (gensym "BILINEAR"))
        (gtm (gensym "TM")) (gtl (gensym "TL")))
    `(let* ((,gte ,tex-entry) (,gp ,persp) (,gb ,bilinear)
            (,gtm (logior (vd-set-field textureMode tpersp-st 0 ,gp)
                          (vd-set-field textureMode tclamps 0 (aref ,gte +vd-tex-clamp-s+))
                          (vd-set-field textureMode tclampt 0 (aref ,gte +vd-tex-clamp-t+))
                          (vd-set-field textureMode tformat 0 (aref ,gte +vd-tex-format+))
                          (vd-set-field textureMode tminfilter 0 ,gb)
                          (vd-set-field textureMode tmagfilter 0 ,gb)
                          ;; the texture combine units pass the texel: (0 - local) ... + local
                          (vd-set-field textureMode tc-zero-other 0 1)
                          (vd-set-field textureMode tc-add-clocal 0 1)
                          (vd-set-field textureMode tca-zero-other 0 1)
                          (vd-set-field textureMode tca-add-alocal 0 1)
                          (vd-set-field textureMode seq-8-downld 0 1)))
            (,gtl (logior (vd-set-field tLOD lodmin 0 (* 4 (aref ,gte +vd-tex-lod+)))
                          (vd-set-field tLOD lodmax 0 (* 4 (aref ,gte +vd-tex-lod+)))
                          (vd-set-field tLOD lod-aspect 0 (aref ,gte +vd-tex-aspect+))
                          (vd-set-field tLOD lod-s-is-wider 0 (aref ,gte +vd-tex-wider+)))))
       (declare (type u8 ,gp ,gb))
       (+ (vd-shadow-write-state (vd-reg-at "textureMode") ,gtm 2)
          (vd-shadow-write-state (vd-reg-at "tLOD") ,gtl 2)
          (vd-shadow-write-state (vd-reg-at "texBaseAddr") (aref ,gte +vd-tex-base-idx+) 2)))))

(defun vd-tmu-lod-offset (format aspect wider lod)
  "Byte offset of level LOD from level 0 for FORMAT, ASPECT, and WIDER via *VD-REF*."
  (declare (type u8 format aspect wider lod))
  (let* ((v *vd-ref*) (tl (vd-t v 0 "tLOD")) (tm (vd-t v 0 "textureMode")) (tb (vd-t v 0 "texBaseAddr")))
    (setf (vd-t v 0 "tLOD") (logior (vd-set-field tLOD lod-aspect 0 aspect)
                                    (vd-set-field tLOD lod-s-is-wider 0 wider))
          (vd-t v 0 "textureMode") (vd-set-field textureMode tformat 0 format)
          (vd-t v 0 "texBaseAddr") 0)
    (let ((o (vd-lod-offset v 0 lod)))
      (setf (vd-t v 0 "tLOD") tl (vd-t v 0 "textureMode") tm (vd-t v 0 "texBaseAddr") tb)
      o)))

(defmacro vd-tmu-upload (tex-entry words w h format hash clamp-s clamp-t)
  "Upload W x H encoded texel words in WORDS into TMU0's memory ring (deduplicated by HASH),
   populating TEX-ENTRY. Sets *VD-TMU-WRAPPED* (1 if ring wrapped) and *VD-TMU-LAST-TEXELS*;
   returns register + texture-window write count."
  (let ((gte (gensym "TEX-ENTRY")) (gwds (gensym "WORDS"))
        (gw (gensym "W")) (gh (gensym "H")) (gf (gensym "FORMAT")) (ghash (gensym "HASH"))
        (gcs (gensym "CLAMP-S")) (gct (gensym "CLAMP-T"))
        (lw (gensym "LW")) (lh (gensym "LH")) (lod (gensym "LOD"))
        (aspect (gensym "ASPECT")) (wider (gensym "WIDER"))
        (found (gensym "FOUND")) (writes (gensym "WRITES")) (i (gensym "I"))
        (bpp (gensym "BPP")) (size (gensym "SIZE")) (before (gensym "BEFORE"))
        (at (gensym "AT")) (base (gensym "BASE")) (per (gensym "PER"))
        (v (gensym "V")) (u (gensym "U")) (data (gensym "DATA")) (slot (gensym "SLOT")))
    `(let ((,gte ,tex-entry) (,gwds ,words)
           (,gw ,w) (,gh ,h) (,gf ,format) (,ghash ,hash) (,gcs ,clamp-s) (,gct ,clamp-t))
       (declare (type s32 ,gw ,gh) (type u8 ,gf ,gcs ,gct) (type u64 ,ghash))
       (let* ((,lw (vd-log2 ,gw)) (,lh (vd-log2 ,gh)) (,lod (- 8 (max ,lw ,lh)))
              (,aspect (abs (- ,lw ,lh))) (,wider (if (>= ,gw ,gh) 1 0))
              (,found +vd-tmu-up-entries+) (,writes 0))
         (declare (type s32 ,lw ,lh) (type u8 ,lod ,aspect ,wider) (type u32 ,found ,writes))
         (setf (aref ,gte +vd-tex-w+) ,gw (aref ,gte +vd-tex-h+) ,gh
               (aref ,gte +vd-tex-format+) ,gf (aref ,gte +vd-tex-lod+) ,lod
               (aref ,gte +vd-tex-aspect+) ,aspect (aref ,gte +vd-tex-wider+) ,wider
               (aref ,gte +vd-tex-clamp-s+) ,gcs (aref ,gte +vd-tex-clamp-t+) ,gct)
         (setq *vd-tmu-wrapped* 0 *vd-tmu-last-texels* 0)
         (dotimes (,i +vd-tmu-up-entries+)
           (when (and (= ,found +vd-tmu-up-entries+) (= (aref *vd-tmu-up-set* ,i) 1) (= (aref *vd-tmu-up-hash* ,i) ,ghash))
             (setq ,found ,i)))
         (if (< ,found +vd-tmu-up-entries+)
             (setf (aref ,gte +vd-tex-base-idx+) (aref *vd-tmu-up-base* ,found))
             (let* ((,bpp (vd-tex-bpp ,gf)) (,size (+ (* ,gw ,gh ,bpp) 8)))
               (when (> (+ *vd-tmu-next* ,size 8) +vd-tex-bytes+)
                 (vd-tmu-reset)
                 (setq *vd-tmu-wrapped* 1))
               ;; texBaseAddr is level 0's address: the levels before LOD subtracted ([SST1] 8)
               (let* ((,before (vd-tmu-lod-offset ,gf ,aspect ,wider ,lod))
                      (,at (+ (max *vd-tmu-next* ,before) (mod (- ,before (max *vd-tmu-next* ,before)) 8)))
                      (,base (ldb (byte 19 0) (ash (- ,at ,before) -3))))
                 (setf (aref ,gte +vd-tex-base-idx+) ,base)
                 (setq ,writes (+ ,writes (vd-tmu-regs ,gte 0 0)))
                 (setq *vd-tmu-next* (+ ,at ,size))
                 (let ((,per (if (= ,bpp 1) 4 2)))
                   (dotimes (,v ,gh)
                     (loop for ,u from 0 below ,gw by ,per
                           do (let ((,data 0))
                                (declare (type u32 ,data))
                                (dotimes (,i ,per)
                                  (when (< (+ ,u ,i) ,gw)
                                    (setq ,data (logior ,data (ash (aref ,gwds (+ (* ,v ,gw) ,u ,i)) (* ,i 8 ,bpp))))))
                                (setq ,writes (+ ,writes 1))
                                (vd-out (logior +vd-tex-base+ (ash ,lod 17) (ash ,v 9) (ash (floor ,u ,per) 2)) ,data)))))
                 (setq *vd-tmu-last-texels* (* ,gw ,gh))
                 (let ((,slot *vd-tmu-up-round*))
                   (setq *vd-tmu-up-round* (logand (+ ,slot 1) 63))
                   (setf (aref *vd-tmu-up-set* ,slot) 1
                         (aref *vd-tmu-up-hash* ,slot) ,ghash
                         (aref *vd-tmu-up-base* ,slot) ,base)))))
         ,writes))))

(defmacro vd-swap-pair (a b)
  `(let ((tmp ,a)) (setq ,a ,b ,b tmp)))

(defmacro vd-shadow-plane (start-reg ddx-reg ddy-reg start ddx ddy &optional (chip 0))
  "Write a parameter plane's start, d/dx, d/dy registers via VD-SHADOW-WRITE; return 3."
  `(+ (vd-shadow-write (vd-reg-address ,start-reg) (logand ,start #xFFFFFFFF) ,chip)
      (vd-shadow-write (vd-reg-address ,ddx-reg) (logand ,ddx #xFFFFFFFF) ,chip)
      (vd-shadow-write (vd-reg-address ,ddy-reg) (logand ,ddy #xFFFFFFFF) ,chip)))

(defmacro vd-tri-plane-12 (start-reg ddx-reg ddy-reg a b c dx1 dy1 dx2 dy2 det)
  "Write a 12.12 parameter plane (start, d/dx, d/dy) from values A B C at sorted triangle vertices; return 3."
  `(let ((a ,a) (b ,b) (c ,c))
     (declare (type s64 a b c))
     (vd-shadow-plane ,start-reg ,ddx-reg ,ddy-reg
                      (ash a 12)
                      (truncate (* 4096 (- (* (- b a) ,dy2) (* (- c a) ,dy1))) ,det)
                      (truncate (* 4096 (- (* (- c a) ,dx1) (* (- b a) ,dx2))) ,det))))

(defun vd-tri-vertices (ax ay bx by cx cy)
  "Write 12.4 triangle vertices A B C via VD-SHADOW-WRITE; return 6."
  (declare (type s64 ax ay bx by cx cy))
  (+ (vd-shadow-write (vd-reg-at "vertexAx") (logand ax #xFFFFFFFF) 0)
     (vd-shadow-write (vd-reg-at "vertexAy") (logand ay #xFFFFFFFF) 0)
     (vd-shadow-write (vd-reg-at "vertexBx") (logand bx #xFFFFFFFF) 0)
     (vd-shadow-write (vd-reg-at "vertexBy") (logand by #xFFFFFFFF) 0)
     (vd-shadow-write (vd-reg-at "vertexCx") (logand cx #xFFFFFFFF) 0)
     (vd-shadow-write (vd-reg-at "vertexCy") (logand cy #xFFFFFFFF) 0)))

(defmacro vd-with-tri-12-4 ((ax ay bx by cx cy &optional ac bc cc)
                            (x0 y0 x1 y1 x2 y2 &optional c0 c1 c2)
                            (&key half-pixel (dx1 (gensym "DX1")) (dy1 (gensym "DY1"))
                                  (dx2 (gensym "DX2")) (dy2 (gensym "DY2")) (det (gensym "DET"))
                                  writes)
                            &body body)
  "Y-sort triangle vertices (X0 Y0) (X1 Y1) (X2 Y2) (preserving order among equal Ys), check
   non-zero area, emit 12.4 vertexAx..Cy (adding +8 half-pixel offset when HALF-PIXEL is true),
   and run BODY."
  (let ((has-c (and ac bc cc)))
    `(let ((,ax ,x0) (,ay ,y0) (,bx ,x1) (,by ,y1) (,cx ,x2) (,cy ,y2)
           ,@(when has-c `((,ac ,c0) (,bc ,c1) (,cc ,c2))))
       (declare (type s64 ,ax ,ay ,bx ,by ,cx ,cy)
                ,@(when has-c `((type u32 ,ac ,bc ,cc))))
       (when (< ,by ,ay)
         (vd-swap-pair ,ax ,bx) (vd-swap-pair ,ay ,by)
         ,@(when has-c `((vd-swap-pair ,ac ,bc))))
       (when (< ,cy ,by)
         (vd-swap-pair ,bx ,cx) (vd-swap-pair ,by ,cy)
         ,@(when has-c `((vd-swap-pair ,bc ,cc)))
         (when (< ,by ,ay)
           (vd-swap-pair ,ax ,bx) (vd-swap-pair ,ay ,by)
           ,@(when has-c `((vd-swap-pair ,ac ,bc)))))
       (let* ((,dx1 (- ,bx ,ax)) (,dy1 (- ,by ,ay))
              (,dx2 (- ,cx ,ax)) (,dy2 (- ,cy ,ay))
              (,det (- (* ,dx1 ,dy2) (* ,dx2 ,dy1))))
         (declare (type s64 ,dx1 ,dy1 ,dx2 ,dy2 ,det))
         (unless (= ,det 0)
           (let ((vw ,(if half-pixel
                          `(vd-tri-vertices (+ (* 16 ,ax) 8) (+ (* 16 ,ay) 8)
                                            (+ (* 16 ,bx) 8) (+ (* 16 ,by) 8)
                                            (+ (* 16 ,cx) 8) (+ (* 16 ,cy) 8))
                          `(vd-tri-vertices ,ax ,ay ,bx ,by ,cx ,cy))))
             ,(if writes
                  `(setq ,writes (wrap 64 (+ ,writes vw)))
                  'vw))
           ,@body)))))
