;;;; scframe.lisp - the presenter of a GPU host that draws a rasterizer's memory: pictures to the platform's screen.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A build with XSPE_GPU=sgx or dx8 (src/present/README.md, "On the SGX"). A picture a machine makes
;;;; itself is a scan-out, not a draw: it goes to the platform's screen (vdhosts.lisp: a window, or
;;;; offscreen for --shot and --dump-frames), as a Vita's display shows a frame buffer
;;;; (sceDisplaySetFrameBuf, [VITAHEADERS psp2/display.h]; that resolute is not written). A rasterizer's
;;;; memory is the GPU host's (sgraster.lisp: a colour surface in the SGX's device memory; d8raster.lisp:
;;;; a Direct3D 8 render target), shown the same way. The raster file says what the host is when the
;;;; presenter opens (PRESENT-RASTER-SAID) and what it did when it closes (PRESENT-RASTER-CLOSED).
;;;;
;;;;   (present-open w h mode)       -> 0, or negative (the screen's: -5 a display and no window)
;;;;   (present-picture w h)         -> 1: then PRESENT-PICTURE-PUT each pixel, PRESENT-SHOW
;;;;   (present-show-black)          a black picture of the size shown last
;;;;   (present-shot path)           the picture shown last as a PPM -> 0, or negative

(in-package :present)

(declaim (type u8 *sp-open* *sp-screen*) (type u32 *sp-pic-w* *sp-pic-h* *sp-shown-w* *sp-shown-h*)
         (type u64 *sp-frames*))
(defparameter *sp-open* 0)
(defparameter *sp-screen* 0)
(defparameter *sp-pic-w* 0)
(defparameter *sp-pic-h* 0)
(defparameter *sp-shown-w* 640)
(defparameter *sp-shown-h* 480)
(defparameter *sp-frames* 0)

(declaim (type (simple-array u32 (1048576)) *sp-pic*))
(defvar *sp-pic* (make-array 1048576 :element-type 'u32 :initial-element 0))

(defun present-open (width height mode)
  "the platform's screen: MODE 0 a window if there is a display, 1 a window, 2 offscreen -> 0, or negative"
  (declare (type u32 width height mode))
  (when (= *sp-open* 1)
    (return-from present-open 0))
  (let ((r (host-scr-open width height (logand mode 3))))
    (declare (type s32 r))
    (unless (= r 0)
      (return-from present-open r)))
  (setq *sp-open* 1 *sp-screen* 1 *sp-frames* 0)
  (setf (pr-open *present*) 1 (pr-frames *present*) 0)
  (present-raster-said)
  0)

(defun present-video-mode (width height aspect-w aspect-h)
  "the console's output mode: the screen takes each picture's size (no place of the mode's shape yet)"
  (declare (type u32 width height aspect-w aspect-h) (ignore width height aspect-w aspect-h))
  nil)

(defun present-poll ()
  "1 once the window was asked to close"
  (if (= *sp-screen* 1) (if (= (host-scr-poll) 1) 1 0) 0))

(defun present-picture (width height)
  "begin a WIDTH x HEIGHT picture -> 1, or 0 when the presenter is closed or the picture is empty or
   larger than 1024 x 1024"
  (declare (type u32 width height))
  (if (or (= *sp-open* 0) (= width 0) (= height 0) (> width 1024) (> height 1024))
      0
      (progn (setq *sp-pic-w* width *sp-pic-h* height) 1)))

(defmacro present-picture-put (i rgba)
  "pixel I of the picture (rows packed): R in the low byte, alpha in the top"
  `(setf (aref *sp-pic* ,i) (wrap 32 ,rgba)))

(defun present-picture-guest (ea)
  "the picture's pixels from guest memory at EA, R G B A bytes, rows packed"
  (declare (type u32 ea))
  (dotimes (i (* *sp-pic-w* *sp-pic-h*))
    (setf (aref *sp-pic* i) (mem-read 32 (wrap 32 (+ ea (* 4 i))) :le)))
  nil)

(defun sp-screen-show (w h)
  "the W x H pixels given to the screen (HOST-SCR-PUT) shown"
  (declare (type u32 w h))
  (setq *sp-shown-w* w *sp-shown-h* h *sp-frames* (+ *sp-frames* 1))
  (setf (pr-frames *present*) *sp-frames*)
  (when (= *sp-screen* 1)
    (host-scr-show w h))
  nil)

(defun present-show ()
  "the picture to the screen"
  (when (= *sp-open* 1)
    (host-scr-begin *sp-pic-w* *sp-pic-h*)
    (dotimes (i (* *sp-pic-w* *sp-pic-h*))
      (host-scr-put i (aref *sp-pic* i)))
    (sp-screen-show *sp-pic-w* *sp-pic-h*))
  nil)

(defun present-show-black ()
  "a black picture of the size shown last (a display turned off)"
  (when (= *sp-open* 1)
    (host-scr-begin *sp-shown-w* *sp-shown-h*)
    (dotimes (i (* *sp-shown-w* *sp-shown-h*))
      (host-scr-put i #xFF000000))
    (sp-screen-show *sp-shown-w* *sp-shown-h*))
  nil)

(defun present-shot (path)
  "the picture shown last as a PPM file at PATH -> 0, or negative"
  (declare (type string path))
  (cond ((= *sp-open* 0) -1)
        ((= *sp-screen* 0) -2)
        ((= (host-scr-dump path) 0) 0)
        (t -2)))

(defun present-close ()
  "the summary; the screen closed"
  (when (= *sp-open* 1)
    (present-raster-closed *sp-frames*)
    (when (= *sp-screen* 1) (host-scr-close))
    (setq *sp-open* 0 *sp-screen* 0)
    (setf (pr-open *present*) 0))
  nil)
