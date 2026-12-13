;;;; package.lisp - the DEV.STORAGE.BLK package: a block medium over a host image, raw or Android sparse, under a write overlay.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.storage.blk
  (:use :cl :core :lib)
  (:export
    #:blk #:make-blk #:blk-open #:blk-close #:blk-present-p #:blk-bytes #:blk-sparse #:blk-chunks #:blk-written
    #:blk-overlay #:blk-set-overlay #:blk-share #:blk-read #:blk-write #:+blk-overlay-max+))
