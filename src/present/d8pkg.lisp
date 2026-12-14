;;;; d8pkg.lisp - the PRESENT package of a build whose GPU host is Direct3D 8 (XSPE_GPU=dx8).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The same presenter interface as sgpkg.lisp's on the SGX, for the machines and the run layer: open, poll,
;;;; close, pictures, shots, a rasterizer's memory. Its draws are Direct3D 8 calls the shared planner finds
;;;; (src/core/callplan.lisp over src/hostisa/d3d8), its blends configurations src/isel/d3d8.lisp matches; the
;;;; dx8 resolute makes them (src/hostisa/d3d8/host.lisp).

(defpackage :present
  (:use :cl :core :hostisa.d3d8)
  (:export
    ;; the presenter (scframe.lisp)
    #:present-open #:present-close #:present-poll #:present-video-mode
    ;; pictures a machine makes itself
    #:present-picture #:present-picture-put #:present-picture-guest #:present-show #:present-show-black
    #:present-shot
    ;; a rasterizer's primitives, drawn by Direct3D 8 (d8raster.lisp)
    #:present-raster-open #:present-raster-draw #:present-raster-upload-begin #:present-raster-upload
    #:present-raster-put16 #:present-raster-get #:present-raster-show #:present-raster-read
    #:present-raster-want-x #:present-raster-want-y #:present-raster-want-w #:present-raster-want-h
    ;; the platform's screen (vdhosts.lisp)
    #:host-scr-open #:host-scr-begin #:host-scr-put #:host-scr-show #:host-scr-poll #:host-scr-dump #:host-scr-close
    ;; what the run layer's title reads (vdhosts.lisp)
    #:host-vkp-title #:host-vkp-title-fact #:*present* #:pr-open #:pr-frames))
