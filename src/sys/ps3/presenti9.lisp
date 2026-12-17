;;;; presenti9.lisp - the PS3's RSX events on an Intel GPU (XSPE_GPU=i915), present.lisp's place in that build: clears on the GPU, flips shown.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The least pair of the RSX with the i915 that draws: a clear of colour target 0 is filled by the GPU
;;;; (src/present/i9frame.lisp: a batch of MI_STORE_DATA_IMM on the render engine) and written back to RSX
;;;; local memory, where the target is; a flip shows its display buffer as the machine holds it there, as
;;;; a picture, so what the CPU writes is shown too. Draws are not
;;;; run (no 3D pipeline yet): counted. What a clear asks that the pair does not do is refused and counted:
;;;; another target than 0, a partial colour mask, a format of other than 4 bytes a pixel, a target of
;;;; more than 4096 pixels a side. A depth clear is not done (no depth buffer is read back): counted.
;;;;
;;;; A colour target's pixel in memory (rsx-surf-a8r8g8b8 and its x8 forms, src/isa/rsx/format.lisp) is
;;;; the bytes A R G B, the a8b8g8r8 forms' A B G R; the X
;;;; byte of an x8 form is written as the clear gives A.

(defpackage :sys.ps3.present
  (:use :cl :core :lib :isa.rsx)
  (:export #:ps3-present-status #:ps3-present-forget-uploads #:ps3-trace-until))

(in-package :sys.ps3.present)

(declaim (type u32 *i9-flips* *i9-shown* *i9-draws* *i9-clears* *i9-r-target* *i9-r-mask* *i9-r-format*
               *i9-r-size* *i9-depth* *i9-r-gpu*))
(defvar *i9-flips* 0 "flips seen while the presenter is open")
(defvar *i9-shown* 0 "flips shown as a picture")
(defvar *i9-draws* 0 "RSX draws, not run")
(defvar *i9-clears* 0 "colour clears filled by the GPU")
(defvar *i9-r-target* 0 "clears refused: another colour target than 0, or none")
(defvar *i9-r-mask* 0 "clears refused: a partial colour mask")
(defvar *i9-r-format* 0 "clears refused: a format of other than 4 bytes a pixel")
(defvar *i9-r-size* 0 "clears refused: a target or rectangle too large")
(defvar *i9-depth* 0 "depth clears not done")
(defvar *i9-r-gpu* 0 "clears not done: no GPU, or it failed")

(defun i9-byte (f)
  "a clear colour channel in 0..1 as a byte"
  (declare (type f32 f))
  (min 255 (max 0 (floor (+ (* 255.0 f) 0.5)))))

(defun i9-clear (rsx)
  "the clear in RSX's state: colour target 0 filled on the GPU over the clear's rectangle"
  (declare (type rsx rsx))
  (let* ((gfx (rsx-gfx rsx)) (aspects (gs clear aspects)) (colour (logand aspects 1)))
    (declare (type u8 aspects colour))
    (when (= (ldb (byte 1 1) aspects) 1) (setq *i9-depth* (wrap 32 (+ *i9-depth* 1))))
    (when (= colour 0) (return-from i9-clear nil))
    (when (= (logand (gs clear write-mask) 15) 0) (return-from i9-clear nil))
    (let* ((addr (wrap 32 (gs attachment 0 address))) (format (gs color-target 0 format))
           (tw (+ (max 0 (gs pass x)) (gs pass width))) (th (+ (max 0 (gs pass y)) (gs pass height)))
           (pitch (gs attachment 0 pitch))
           (x0 (max 0 (gs clear x))) (y0 (max 0 (gs clear y)))
           (x1 (min tw (max 0 (+ (gs clear x) (gs clear width))))) (y1 (min th (max 0 (+ (gs clear y) (gs clear height)))))
           (argb (or (= format (texfmt-code rsx-surf-a8r8g8b8)) (= format (texfmt-code rsx-surf-x8r8g8b8-z))
                     (= format (texfmt-code rsx-surf-x8r8g8b8-o))))
           (abgr (or (= format (texfmt-code rsx-surf-a8b8g8r8)) (= format (texfmt-code rsx-surf-x8b8g8r8-z))
                     (= format (texfmt-code rsx-surf-x8b8g8r8-o)))))
      (declare (type u32 addr format tw th pitch) (type s32 x0 y0 x1 y1))
      (cond ((or (/= (gs clear attachment) 0) (= addr 0)) (setq *i9-r-target* (wrap 32 (+ *i9-r-target* 1))))
            ((/= (logand (gs clear write-mask) 15) 15) (setq *i9-r-mask* (wrap 32 (+ *i9-r-mask* 1))))
            ((not (or argb abgr)) (setq *i9-r-format* (wrap 32 (+ *i9-r-format* 1))))
            ((or (> tw 4096) (> th 4096)) (setq *i9-r-size* (wrap 32 (+ *i9-r-size* 1))))
            ((or (>= x0 x1) (>= y0 y1)) nil)
            (t
             (when (= pitch 0) (setq pitch (* 4 tw)))
             (let* ((a (i9-byte (gs clear a))) (r (i9-byte (gs clear r))) (g (i9-byte (gs clear g)))
                    (b (i9-byte (gs clear b)))
                    ;; the four bytes in memory order, the first the value's low byte
                    (v (if argb
                           (logior a (ash r 8) (ash g 16) (ash b 24))
                           (logior a (ash b 8) (ash g 16) (ash r 24)))))
               (declare (type u32 a r g b v))
               (if (= (present:present-i9-fill-guest (wrap 32 (+ addr (* y0 pitch) (* x0 4))) pitch (- x1 x0) (- y1 y0) v) 1)
                   (setq *i9-clears* (wrap 32 (+ *i9-clears* 1)))
                   (setq *i9-r-gpu* (wrap 32 (+ *i9-r-gpu* 1)))))))))
  nil)

(defun i9-show-display (rsx)
  "the display buffer of the last flip as the picture; nothing for a buffer not registered"
  (declare (type rsx rsx))
  (let* ((b (ldb (byte 3 0) (rsx-flip-buffer rsx)))
         (w (aref (rsx-display-width rsx) b)) (h (aref (rsx-display-height rsx) b))
         (pitch (aref (rsx-display-pitch rsx) b))
         (base (wrap 32 (+ (rsx-local-base rsx) (aref (rsx-display-offset rsx) b)))))
    (declare (type u32 b w h pitch base))
    (when (or (= w 0) (= h 0) (>= b (max 1 (rsx-display-count rsx))))
      (return-from i9-show-display nil))
    (when (= pitch 0) (setq pitch (* 4 w)))
    (when (= (present:present-picture w h) 1)
      (dotimes (y h)
        (let ((row (wrap 32 (+ base (* y pitch)))) (i (* y w)))
          (declare (type u32 row i))
          (dotimes (x w)
            (let ((v (mem-read 32 (wrap 32 (+ row (* x 4))))))
              (declare (type u32 v))
              (present:present-picture-put (+ i x)
                                           (logior #xFF000000 (ash (ldb (byte 8 0) v) 16)
                                                   (ash (ldb (byte 8 8) v) 8) (ldb (byte 8 16) v)))))))
      (present:present-show)
      (setq *i9-shown* (wrap 32 (+ *i9-shown* 1)))))
  nil)

(defun rsx-event (rsx kind)
  "the RSX's events while the presenter is open: clears to the GPU, draws counted, a flip's display buffer shown"
  (declare (type rsx rsx) (type u8 kind))
  (when (= (present:pr-open present:*present*) 1)
    (cond ((= kind +rsx-event-clear+) (i9-clear rsx))
          ((= kind +rsx-event-draw+) (setq *i9-draws* (wrap 32 (+ *i9-draws* 1))))
          ((= kind +rsx-event-flip+)
           (setq *i9-flips* (wrap 32 (+ *i9-flips* 1)))
           (i9-show-display rsx))))
  nil)

(defun i9-say (name n)
  (declare (type u32 n))
  (host-write-string name) (host-write-udec n))

(defun ps3-present-status ()
  "the presenter's part of the control mode's status line"
  (say-on 0 " i915 flips " (udec *i9-flips*) " shown " (udec *i9-shown*) " clears " (udec *i9-clears*)
          " draws " (udec *i9-draws*)))

(defun present:present-pair-summary ()
  "the pair's counts by reason, when the presenter closes"
  (host-write-string "present: RSX on the i915:")
  (i9-say " flips " *i9-flips*) (i9-say ", shown " *i9-shown*) (i9-say ", clears on the GPU " *i9-clears*)
  (i9-say ", draws not run " *i9-draws*) (i9-say ", depth clears not done " *i9-depth*)
  (host-newline)
  (host-write-string "present: clears refused:")
  (i9-say " target " *i9-r-target*) (i9-say ", colour mask " *i9-r-mask*) (i9-say ", format " *i9-r-format*)
  (i9-say ", size " *i9-r-size*) (i9-say ", no GPU " *i9-r-gpu*)
  (host-newline))

(defun ps3-present-forget-uploads ()
  "a state was loaded: nothing of guest memory is kept on the GPU"
  nil)

(defun ps3-trace-until (frames)
  "the control mode's trace N: no draws are traced on the i915 yet"
  (declare (type u64 frames) (ignore frames))
  nil)
