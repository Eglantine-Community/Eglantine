;;;; rdpvd.lisp - the RDP's command lists drawn by the Voodoo pair, against the RDP's own rasteriser.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded after the RDP (an hle build with the voodoo switch), the Voodoo, vdgfx.lisp and rdppair.lisp, and
;;;; tests/isa/rdp/asm.lisp and draw.lisp (their cases are the command lists). Each list the
;;;; cases run (RUN-LIST) goes to two RDPs: *R*, the RDP's rasteriser, and *RV*, whose drawing
;;;; goes to the reference Voodoo (src/isa/voodoo/raster.lisp) through the pair, its images
;;;; written back at the end (RV-SYNC-FULL). The 64 x 16 colour image at +FB+ and the Z image
;;;; at +ZB+ are compared: for each case, the 16-bit pixels that differ, the largest difference
;;;; of a colour channel (in its five-bit steps), the coverage bits that differ, the largest
;;;; depth difference (18-bit units); then the pair's counts. The memory is left as the RDP's
;;;; rasteriser drew it, so the cases' own checks hold.

(in-package :isa.rdp)

(defvar *rv* (make-rdp))
(isa.voodoo::vd-display-open)
(isa.voodoo::rv-install *rv*)

(defconstant +cmp-bytes+ (* 64 16 4))
(defvar *stats* (list 0 0 0 0 0 0 0) "pixels, differing, colour steps, coverage bits, depth, lists, drawn by one")

(defun snap (addr bytes)
  (let ((v (make-array (+ bytes (ash bytes -1)) :element-type '(unsigned-byte 8))))
    (dotimes (i bytes) (setf (aref v i) (mem-read 8 (+ addr i))))
    (dotimes (i (ash bytes -1)) (setf (aref v (+ bytes i)) (rdp-hidden-ref *r* (+ addr (* 2 i)))))
    v))

(defun unsnap (addr bytes v)
  (dotimes (i bytes) (mem-write 8 (+ addr i) (aref v i)))
  (dotimes (i (ash bytes -1)) (rdp-hidden-set *r* (+ addr (* 2 i)) (aref v (+ bytes i)))))

(defun word16 (v i) (logior (ash (aref v (* 2 i)) 8) (aref v (+ (* 2 i) 1))))

(defun compare (fb0 fb-soft z-soft)
  "the pair's images against the rasteriser's: a pixel only one of them changed from FB0 counts
   as drawn by one (an edge), else its colour steps and coverage bits"
  (let ((fb (snap +fb+ +cmp-bytes+)) (zb (snap +zb+ (* 64 16 2))) (st *stats*))
    (dotimes (i (ash +cmp-bytes+ -1))
      (let* ((a (word16 fb-soft i)) (b (word16 fb i)) (o (word16 fb0 i))
             (ha (aref fb-soft (+ +cmp-bytes+ i))) (hb (aref fb (+ +cmp-bytes+ i))) (ho (aref fb0 (+ +cmp-bytes+ i))))
        (incf (first st))
        (unless (and (= a b) (= ha hb))
          (incf (second st))
          (if (not (eq (and (= a o) (= ha ho)) (and (= b o) (= hb ho))))
              (incf (seventh st))
              (progn
                (setf (third st) (max (third st) (abs (- (ldb (byte 5 11) a) (ldb (byte 5 11) b)))
                                      (abs (- (ldb (byte 5 6) a) (ldb (byte 5 6) b))) (abs (- (ldb (byte 5 1) a) (ldb (byte 5 1) b)))))
                (unless (and (= (logand a 1) (logand b 1)) (= ha hb))
                  (incf (fourth st))))))))
    (dotimes (i (* 64 16))
      (let ((a (word16 z-soft i)) (b (word16 zb i)))
        (unless (= a b)
          (setf (fifth st) (max (fifth st) (abs (- (z-decompress a) (z-decompress b))))))))
    (incf (sixth st))))

;; the rdp cases' helpers (tests/isa/rdp/asm.lisp, draw.lisp) defined again for this pipeline
(declaim (notinline run-list done check check-at setup))
(defun run-list (rdp)
  "the list on both RDPs; the memory left as *R* drew it"
  (declare (ignore rdp))
  (dotimes (i *nwords*) (mem-write 64 (+ +list+ (* 8 i)) (aref *words* i)))
  (let ((end (+ +list+ (* 8 *nwords*)))
        (fb0 (snap +fb+ +cmp-bytes+)) (zb0 (snap +zb+ (* 64 16 2))))
    (setq *nwords* 0)
    (rdp-process *r* +list+ end 0)
    (let ((fb1 (snap +fb+ +cmp-bytes+)) (zb1 (snap +zb+ (* 64 16 2))))
      (unsnap +fb+ +cmp-bytes+ fb0) (unsnap +zb+ (* 64 16 2) zb0)
      ;; the case wrote RDRAM past the bus: all of it marked as written
      (isa.voodoo::rv-rdram-written-all)
      (rdp-process *rv* +list+ end 0)
      (isa.voodoo::rv-sync-full *rv*)
      (compare fb0 fb1 zb1)
      (unsnap +fb+ +cmp-bytes+ fb1) (unsnap +zb+ (* 64 16 2) zb1)
      end)))

(defun done (name addr bytes)
  "the case's line: its name, the comparison, the pair's counts"
  (declare (ignore addr bytes))
  (destructuring-bind (pixels differ steps cvg depth lists one) *stats*
    (format t "~A: ~D lists, ~D of ~D pixels differ: ~D drawn by one, colour within ~D, coverage bits ~D; depth within ~D~%"
            name lists differ pixels one steps cvg depth))
  (dolist (c (isa.voodoo::rv-counts))
    (format t "  ~(~A~) ~A: ~D~%" (car (car c)) (cdr (car c)) (cdr c)))
  (setq *stats* (list 0 0 0 0 0 0 0))
  (isa.voodoo::rv-counts-reset)
  nil)

(setq *bad* 0)
(rdp-reset *r*)
(rdp-reset *rv*)
(case-fill)
(case-rect)
(case-shaded)
(case-unshaded)
(case-formats)
(case-copy)
(case-blend)
(case-z)
(case-wrap)
(case-2cycle)
(case-dither)
(case-fill-triangle)
(format t "failed checks ~D; Voodoo writes ~D, LFB pixels up ~D down ~D, texels ~D~%"
        *bad* isa.voodoo::*vdgfx-writes* isa.voodoo::*vdgfx-lfb-up* isa.voodoo::*vdgfx-lfb-down* isa.voodoo::*vdgfx-texels*)

;;; The cases again with their colour images in 16-bit RGBA, the Voodoo's: the pair against the
;;; rasteriser only (the cases' own checks expect their own images)
(defvar *checked* *bad*)
(defun check-at (what x y got want) (declare (ignore what x y got want)) nil)
(defun check (what got want) (declare (ignore what got want)) nil)
(defun setup (fmt size width modes)
  (declare (ignore size))
  (clear-mem *r* +fb+ (* width 16 2))
  (emit (c-color-image fmt +siz-16+ width +fb+))
  (emit (c-scissor 0 0 (* 4 64) (* 4 16)))
  (emit (c-other-modes modes)))
(format t "-- as 16-bit RGBA~%")
(case-shaded)
(case-formats)
(case-blend)
(case-z)
(case-2cycle)
(case-fill-triangle)

(defun case-image-texture ()
  "a rectangle drawn into the image, then (no Sync Full between) loaded from it as a
   texture and copied 8 pixels across: the pair writes back what it drew before the load"
  (setup +fmt-rgba+ +siz-16+ 32 +mode-fill+)
  (emit (c-fill-color #xF83FF83F))
  (emit (c-fill-rect 0 0 (* 4 3) (* 4 1)))
  (emit (c-other-modes +mode-copy+))
  (emit (c-tex-image +fmt-rgba+ +siz-16+ 32 +fb+))
  (emit (c-set-tile +fmt-rgba+ +siz-16+ 1 0 7 0 0 0 0 0))
  (emit (c-tile-cmd #x34 7 0 0 12 4))
  (emit (c-set-tile +fmt-rgba+ +siz-16+ 1 0 0 0 0 0 0 0))
  (emit (c-tile-cmd #x32 0 0 0 12 4))
  (emit (c-tex-rect 0 (* 4 8) 0 (* 4 11) (* 4 1) 0))
  (emit (c-tex-coords 0 0 #x1000 #x400))
  (emit (c-sync-full))
  (run-list *r*)
  (done "an image loaded as a texture in its list" +fb+ (* 32 6 2)))
(case-image-texture)
(unless (and (= (rdp-rgb565-to-rgba5551 (rdp-rgba5551-to-rgb565 #xF83F) 1) #xF83F)
             (= (rdp-rgba5551-to-rgb24 #xF801) #xFF0000)
             (= (z14-to-z16 (z16-to-z14 #x1230)) #x1230)
             (= (isa.voodoo:vd-texel-encode 10 #xFF0000FF) #xF800)
             (= (isa.voodoo:vd-texel-encode 12 #xF0F0F0F0) #xFFFF)
             (= (isa.voodoo:vd-pow2 5) 8)
             (= (isa.voodoo:vd-log2 8) 3)
             (= (isa.voodoo:vd-round-div 3 2) 2))
  (error "rdpvd: format conversion check failed"))
(setq *bad* *checked*)
