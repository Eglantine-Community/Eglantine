;;;; rdpvdlow.lisp - the Voodoo2 pair lowered to C: the RDP's draw cases drawn through it, as sums.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded after vdbuild.lisp, the RDP, the Voodoo, the combiner table, vdgfx.lisp, rdppair.lisp, asm.lisp
;;;; and draw.lisp: a new MAIN. The RDP *R* draws through the pair (its PAIR slot on) into
;;;; the reference Voodoo, its images written back at the end of each list (RV-SYNC-FULL).
;;;; For each case its line: the image's hash, then the pair's counts as "reason:count"
;;;; (the numbers of *RV-REASONS*). The cases' own checks expect the RDP's rasteriser: here
;;;; they only count. vd_rdp_low (the evaluator) and lower_vd_rdp (the C) must print the
;;;; same.

(in-package :isa.rdp)

;; the rdp cases' helpers (tests/isa/rdp/asm.lisp, draw.lisp) defined again for this pipeline
(declaim (notinline run-list check check-at done))
(defun run-list (rdp)
  "the list run and the pair's images written back"
  (declare (type rdp rdp))
  (dotimes (i *nwords*) (mem-write 64 (+ +list+ (* 8 i)) (aref *words* i)))
  (let ((end (+ +list+ (* 8 *nwords*))))
    (setq *nwords* 0)
    ;; the case wrote RDRAM past the bus: all of it marked as written
    (isa.voodoo::rv-rdram-written-all)
    (rdp-process rdp +list+ end 0)
    (isa.voodoo::rv-sync-full rdp)
    end))

(defun check (what got want)
  (declare (type u64 got want) (ignore what))
  (unless (= got want) (setq *bad* (+ *bad* 1)))
  nil)

(defun check-at (what x y got want)
  (declare (type u32 x y) (type u64 got want) (ignore what x y))
  (unless (= got want) (setq *bad* (+ *bad* 1)))
  nil)

(defun done (name addr bytes)
  "the case's line: its name, the hash of the image, the pair's counts"
  (host-write-string name)
  (say-hex " hash " (mem-hash *r* addr bytes) 16)
  (dotimes (i isa.voodoo::+rv-reasons+)
    (unless (= (aref isa.voodoo::*rv-count* i) 0)
      (host-write-string " ") (host-write-udec i) (host-write-string ":") (host-write-udec (aref isa.voodoo::*rv-count* i))
      (unless (= (aref isa.voodoo::*rv-count-max* i) 0)
        (host-write-string "<=") (host-write-udec (aref isa.voodoo::*rv-count-max* i)))))
  (host-newline)
  (isa.voodoo::rv-counts-reset)
  nil)

(define-entry main "main" ()
  (setq *bad* 0)
  (isa.voodoo::vd-display-open)
  (rdp-reset *r*)
  (isa.voodoo::rv-install *r*)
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
  (host-write-string "checks that differ ") (host-write-udec *bad*)
  (host-write-string "; Voodoo writes ") (host-write-udec isa.voodoo::*vdgfx-writes*)
  (host-write-string ", LFB pixels up ") (host-write-udec isa.voodoo::*vdgfx-lfb-up*)
  (host-write-string " down ") (host-write-udec isa.voodoo::*vdgfx-lfb-down*)
  (host-write-string ", texels ") (host-write-udec isa.voodoo::*vdgfx-texels*)
  (host-newline))
#-ctil (main)
