;;;; presentam.lisp - the PS3's RSX fragment programs on an AMD GPU (XSPE_GPU=amdgpu): rsxgrv.lisp's graphs for src/present/am3d.lisp.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Sibling of presenta8.lisp (Adreno): presentsw.lisp's pair takes the RSX's clears, draws, flips and vertex
;;;; programs as on the CPU; where the AMD GPU draws (am3d.lisp: RDNA 2 / RDNA 4 wave32 compute rasterizer over
;;;; Linux's amdgpu compute ring), these hooks supply the draw's fragment program as a grv graph
;;;; (RSXGRV-FP-GRAPH, identity RSXGRV-FP-HASH, constants RSXGRV-FP-CONSTANTS) and the varying mapping
;;;; (PS3SW-ATTR-VARYING). Any program or state am3d.lisp refuses falls back cleanly to presentsw.lisp on the CPU.

(in-package :sys.ps3.present)

(declaim (type u32 *pam-refused*))
(defparameter *pam-refused* 0 "RSX fragment programs refused by rsxgrv for amdgpu")

(defun present::present-am-fragment-hash (gfx)
  "the draw's fragment program identity (u64), or 0 when the CPU draws it"
  (declare (type gfx gfx) (ignorable gfx))
  (if (= *ps3sw-fp* 0)
      0
      (let ((h (isel::rsxgrv-fp-hash *ps3sw-fp* (ps3sw-fp-control))))
        (declare (type u64 h))
        (if (= h 0) 1 h))))

(defun present::present-am-fragment-graph (gfx)
  "build the draw's RSX fragment program as a grv graph -> 1 ok, or 0 refused"
  (declare (type gfx gfx) (ignorable gfx))
  (when (= *ps3sw-fp* 0) (return-from present::present-am-fragment-graph 0))
  (let ((g (isel::rsxgrv-fp-graph *ps3sw-fp* (ps3sw-fp-control))))
    (declare (type u32 g))
    (when (= g 0)
      (setq *pam-refused* (+ *pam-refused* 1))
      (host-write-string "present: an RSX fragment program refused for amdgpu: rsxgrv why ")
      (host-write-udec isel::*rsxgrv-why*)
      (host-write-string "; control ") (host-write-hex *ps3sw-control* 8) (host-newline))
    g))

(defun present::present-am-attr-varying (attr back)
  "software varying index (0..14) for RSX fragment attribute ATTR (1..13) on face BACK (0 front, 1 back)"
  (declare (type u32 attr back))
  (ps3sw-attr-varying attr back))

(defun present::present-am-constants (gfx banks)
  "populate BANKS (bank 1 at offset 2048) with the draw's RSX fragment program inline constants"
  (declare (type gfx gfx) (type (simple-array u32 (4096)) banks) (ignorable gfx))
  (unless (= *ps3sw-fp* 0)
    (isel::rsxgrv-fp-constants *ps3sw-fp* banks))
  nil)

(defun present::present-am-two-side ()
  "1 when two-sided lighting is enabled on the RSX, else 0"
  *ps3sw-two-side*)

(defun present::present-sw-gpu-summary ()
  "the AMD GPU 3D compute rasterizer's counts, when the presenter closes"
  (present::present-am-3d-summary)
  (when (> *pam-refused* 0)
    (host-write-string "present: RSX fragment programs refused by rsxgrv for amdgpu: ")
    (host-write-udec *pam-refused*) (host-newline))
  nil)
