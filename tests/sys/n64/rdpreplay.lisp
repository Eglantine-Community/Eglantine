;;;; rdpreplay.lisp - a game's recorded RDP lists replayed through the Voodoo pair or the RDP's rasteriser, frames as PPM.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Input: a recording of the binary's lists (--rdp-record FILE, --rdp-frames A-B,
;;;; src/sys/n64/dp.lisp), loaded after this file: (r KIND A B) forms, RDRAM's and DMEM's
;;;; changes, then each list. *RR-PAIR* t: the lists' drawing goes to the reference Voodoo
;;;; through the Voodoo2 presenter (src/present/vdgfx.lisp, src/sys/n64/rdppair.lisp); nil: the RDP's own rasteriser. At the end of each
;;;; VI frame: <*RR-DIR*>/<*RR-NAME*>-NNNNN.ppm, the last colour image drawn (16-bit RGBA, its
;;;; width, *RR-HEIGHT* rows), and with the pair its counts and its work on the card. By hand,
;;;; not a ctest (a game's lists are not in git):
;;;;   ctil --eval <core> tests/isa/rdp/vdbuild.lisp <rdp> <voodoo> \
;;;;        src/present/vdgfx.lisp src/sys/n64/rdppair.lisp <settings> tests/sys/n64/rdpreplay.lisp game.rec
;;;; <settings>: a file setting *RR-PAIR*, *RR-DIR*, *RR-NAME* before this one.

(in-package :isa.voodoo)

(defvar *rr-pair* t)
(defvar *rr-dir* ".")
(defvar *rr-name* "frame")
(defvar *rr-height* 240)
(defvar *rr-rdp* (isa.rdp::make-rdp))
(defvar *rr-lists* 0)
(defvar *rr-ci* nil "(address width) of the last 16-bit colour image drawn, 256 pixels wide or more")

(isa.rdp::rdp-reset *rr-rdp*)
(when *rr-pair*
  (vd-display-open)
  (rv-install *rr-rdp*))

(defun isa.rdp::rdp-sync-full ()
  (when *rr-pair* (rv-sync-full *rr-rdp*))
  nil)

(defun rr-ppm (path)
  (destructuring-bind (addr width) *rr-ci*
    (with-open-file (o path :direction :output :if-exists :supersede)
      (format o "P3~%~D ~D~%255~%" width *rr-height*)
      (dotimes (y *rr-height*)
        (dotimes (x width)
          (let ((v (mem-read 16 (logand (+ addr (* 2 (+ (* y width) x))) #xFFFFFF))))
            (format o "~D ~D ~D " (isa.rdp::expand5 (ldb (byte 5 11) v)) (isa.rdp::expand5 (ldb (byte 5 6) v))
                    (isa.rdp::expand5 (ldb (byte 5 1) v)))))
        (terpri o)))))

(defun rr-frame (n)
  (when *rr-pair* (rv-flush *rr-rdp*))
  (when *rr-ci*
    (rr-ppm (format nil "~A/~A-~5,'0D.ppm" *rr-dir* *rr-name* n)))
  (format t "frame ~D: ~D lists~@[; Voodoo writes ~D, LFB pixels up ~D down ~D, texels ~D~]~%" n *rr-lists*
          (and *rr-pair* *vdgfx-writes*) *vdgfx-lfb-up* *vdgfx-lfb-down* *vdgfx-texels*)
  (when *rr-pair*
    (let ((kinds (list :mapped 0 :approx 0 :refused 0)))
      (dolist (c (rv-counts)) (incf (getf kinds (car (car c))) (cdr c)))
      (format t "  mapped ~D, approximated ~D, refused ~D~%" (getf kinds :mapped) (getf kinds :approx) (getf kinds :refused)))
    (dolist (c (sort (rv-counts) #'> :key #'cdr))
      (format t "  ~(~A~) ~A: ~D~%" (car (car c)) (cdr (car c)) (cdr c)))
    (rv-counts-reset) (rv-totals-reset))
  (setq *rr-lists* 0))

(defun rr (kind a b)
  (case kind
    (1 (mem-write 32 a b) (rv-rdram-written a))
    (2 (mem-write 32 (+ isa.rdp:+rdp-hidden-base+ a) b))
    (4 (mem-write 32 (+ #x04000000 a) b))
    (3 (incf *rr-lists*)
       (isa.rdp::rdp-process *rr-rdp* a (logand b #x7FFFFFFF) (ldb (byte 1 31) b))
       (let ((r *rr-rdp*))
         (when (and (= (isa.rdp::rdp-ci-size r) isa.rdp::+siz-16+) (>= (isa.rdp::rdp-ci-width r) 256)
                    (/= (isa.rdp::rdp-ci-addr r) (isa.rdp::rdp-z-image r)))
           (setq *rr-ci* (list (isa.rdp::rdp-ci-addr r) (isa.rdp::rdp-ci-width r))))))
    (5 (rr-frame a)))
  nil)

(defun cl-user::r (kind a b) (rr kind a b))
(defun r (kind a b) (rr kind a b))
