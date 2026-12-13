;;;; package.lisp - the DEV.STORAGE.AHCI package: an AHCI SATA host bus adapter, its ports' devices those of src/dev/storage/ata.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.storage.ahci
  (:use :cl :core :lib :dev :dev.storage.blk :dev.storage.ata :dev.bus.pci)
  (:export
    #:ahci #:make-ahci #:ahci-reset #:ahci-set-memory #:ahci-set-high-memory #:ahci-set-drive #:ahci-set-disk #:ahci-set-overlay #:ahci-store
    #:ahci-read #:ahci-write #:ahci-cfg-read #:ahci-cfg-write #:ahci-line #:ahci-irq #:ahci-abar
    #:ahci-set-source #:ahci-port #:ahci-commands #:+ahci-ports+))
