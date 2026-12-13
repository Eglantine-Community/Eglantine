;;;; package.lisp - the DEV.STORAGE.ATA package: an ATA channel, its disk and ATAPI drive, its bus master DMA.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.storage.ata
  (:use :cl :core :lib :dev :dev.storage.blk)
  (:export
    #:ata #:make-ata #:ata-reset #:ata-set-disk #:ata-set-drive #:ata-set-overlay #:ata-store #:ata-set-memory
    #:ata-read #:ata-write #:ata-line #:ata-bm-read #:ata-bm-write
    #:ata-dma-dir #:ata-dma-left #:ata-dma-in #:ata-dma-out #:ata-kind #:ata-written #:ata-refused
    #:+ata-none+ #:+ata-disk+ #:+ata-drive+ #:+ata-dma-none+ #:+ata-dma-in+ #:+ata-dma-out+))
