;;;; package.lisp - the DEV.STORAGE.NVME package: an NVM Express controller on PCI Express, its namespace over a block medium.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.storage.nvme
  (:use :cl :core :lib :dev :dev.bus.pci :dev.storage.blk)
  (:export
    #:nvme #:make-nvme #:nvme-reset #:nvme-set-memory #:nvme-set-ids #:nvme-set-namespace #:nvme-set-overlay
    #:nvme-set-uuid #:nvme-set-eui64 #:nvme-read #:nvme-write #:nvme-cfg-read #:nvme-cfg-write
    #:nvme-irq #:nvme-blocks #:nvme-written #:nvme-unknown
    #:+nvme-queues+ #:+nvme-vectors+))
