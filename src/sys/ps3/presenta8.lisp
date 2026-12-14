;;;; presenta8.lisp - the RSX's fragment programs as ir3 for the Adreno's draws (XSPE_GPU=adreno): rsxgrv.lisp's graphs through grvadreno.lisp's fragment stage, for src/present/a8raster.lisp.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; presentsw.lisp's pair takes the draw's state as on the CPU; where the Adreno draws, a8raster.lisp asks these
;;;; hooks for the fragment program. The program is RSXGRV-FP-GRAPH's graph (as presentswgrv.lisp's on x86-64),
;;;; compiled by GRVADRENO-COMPILE-FS, its identity RSXGRV-FP-HASH; its constants bank 1 (RSXGRV-FP-CONSTANTS).
;;;;
;;;; The draw's varyings, in a fixed order: the software varyings 0, 1, 4, 5 and 6 to 14 (13 of the 15 the draw
;;;; takes); an input attribute's components at its varying's slot (*AD-INLOC*), by the pair's one table
;;;; (PS3SW-ATTR-VARYING, presentsw.lisp: FP-RUN's and the CPU's lanes' too). The
;;;; window position (attribute 0) and the facing (14) have no varying here: a program that reads them is refused
;;;; (grvadreno's why 9) and the CPU draws it; so does a two-sided one (its back faces' colours) and one that writes
;;;; depth.

(in-package :sys.ps3.present)

(declaim (type (simple-array u32 (4096)) *pa8-banks*) (type u32 *pa8-compiled* *pa8-refused*))
(defvar *pa8-banks* (make-array 4096 :element-type 'u32 :initial-element 0))
(defparameter *pa8-compiled* 0)
(defparameter *pa8-refused* 0)

;; the RSX's surfaces drawn in place, in its local memory (its base and size: presenta8mem.lisp, after LV2)
(defun present::present-a8-guest-argb (code)
  "1 for the RSX's 32-bit surfaces, A8R8G8B8 and X8R8G8B8: bytes A (or X) R G B in its memory"
  (declare (type u32 code))
  (if (or (= code (texfmt-code rsx-surf-a8r8g8b8)) (= code (texfmt-code rsx-surf-x8r8g8b8-z))
          (= code (texfmt-code rsx-surf-x8r8g8b8-o)))
      1 0))

(defun present::present-a8-varying (slot)
  "the software varying at the draw's varying SLOT, or 255 past the last"
  (declare (type u32 slot))
  (case slot (0 0) (1 1) (2 4) (3 5) (4 6) (5 7) (6 8) (7 9) (8 10) (9 11) (10 12) (11 13) (12 14)
    ;; the vertex's clip w (a8raster's 16), interpolated with perspective: WPOS.w is its reciprocal (rsxgrv.lisp)
    (13 16) (otherwise 255)))


(defun pa8-varying-slot (v)
  "software varying V's slot in the draw, or 255"
  (declare (type u32 v))
  (case v (0 0) (1 1) (4 2) (5 3) (6 4) (7 5) (8 6) (9 7) (10 8) (11 9) (12 10) (13 11) (14 12) (otherwise 255)))

(defun present::present-a8-fragment-hash (gfx)
  "the draw's fragment program's identity, or 0 when the CPU draws it (none, two-sided, depth written)"
  (declare (type gfx gfx) (ignorable gfx))
  (if (or (= *ps3sw-fp* 0) (= *ps3sw-two-side* 1) (logtest *ps3sw-control* #x0E))
      0
      (let ((h (isel::rsxgrv-fp-hash *ps3sw-fp* (ps3sw-fp-control))))
        (declare (type u64 h))
        (if (= h 0) 1 h))))

(defun present::present-a8-fragment-compile (gfx)
  "the draw's fragment program as ir3 (isel::*ad-code*) -> its instructions, or 0 refused"
  (declare (type gfx gfx) (ignorable gfx))
  ;; attribute a's component c at its varying's slot, 4 slot + c
  (dotimes (k 64)
    (let* ((v (ps3sw-attr-varying (ash k -2) 0)) (s (if (= v 255) 255 (pa8-varying-slot v))))
      (declare (type u32 v s))
      (setf (aref isel::*ad-inloc* k) (if (= s 255) isel::+ad-no-inloc+ (+ (* 4 s) (logand k 3))))))
  ;; input 63 (no RSX attribute's) is slot 13's clip w
  (setf (aref isel::*ad-inloc* 63) (* 4 13))
  (setq isel::*rsxgrv-wpos-w-input* 63)
  (let* ((g (isel::rsxgrv-fp-graph *ps3sw-fp* (ps3sw-fp-control))) (n (if (= g 1) (isel::grvadreno-compile-fs) 0)))
    (declare (type u32 g n))
    (setq isel::*rsxgrv-wpos-w-input* 0)
    (dotimes (k 64) (setf (aref isel::*ad-inloc* k) k))
    (if (= n 0)
        (progn
          (setq *pa8-refused* (+ *pa8-refused* 1))
          ;; each refusal once (a8raster keeps it): why the CPU draws this program
          (host-write-string "present: an RSX fragment program refused for the Adreno: ")
          (if (= g 0)
              (progn (host-write-string "rsxgrv's why ") (host-write-udec isel::*rsxgrv-why*))
              (progn (host-write-string "grvadreno's why ") (host-write-udec isel::*grvadreno-why*)
                     (host-write-string ", node kind ") (host-write-udec isel::*grvadreno-why-kind*)))
          (host-write-string "; control ") (host-write-hex *ps3sw-control* 8) (host-newline))
        (setq *pa8-compiled* (+ *pa8-compiled* 1)))
    n))

(defun present::present-a8-constants (gfx key)
  "KEY #xFFFFFFFF: the draw's constants made (bank 1); else the word KEY names (bank << 16 | index)"
  (declare (type gfx gfx) (type u32 key) (ignorable gfx))
  (if (= key #xFFFFFFFF)
      (progn (unless (= *ps3sw-fp* 0) (isel::rsxgrv-fp-constants *ps3sw-fp* *pa8-banks*)) 0)
      (aref *pa8-banks* (+ (* 2048 (logand (ash key -16) 1)) (logand key 2047)))))

(defun present::present-sw-gpu-summary ()
  "the Adreno's draws and the fragment programs it compiled, when the presenter closes"
  (present::present-a8-summary)
  (host-write-string "present: RSX fragment programs as ir3: ") (host-write-udec *pa8-compiled*)
  (host-write-string " compiled, ") (host-write-udec *pa8-refused*) (host-write-string " refused (the CPU drew them)")
  (host-newline)
  nil)
