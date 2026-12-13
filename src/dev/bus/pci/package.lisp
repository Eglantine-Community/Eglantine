;;;; package.lisp - the DEV.BUS.PCI package: a PCI function's interrupts, MSI, MSI-X and INTx, and the messages they send.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.bus.pci
  (:use :cl :core :lib :dev)
  (:export
    #:pci-irq #:make-pci-irq #:+pci-vectors+ #:+pci-messages+
    #:pci-irq-setup #:pci-irq-reset #:pci-irq-set-source #:pci-irq-command #:pci-irq-power
    #:pci-irq-msi-read #:pci-irq-msi-write #:pci-irq-msix-read #:pci-irq-msix-write
    #:pci-irq-table-read #:pci-irq-table-write #:pci-irq-pba-read
    #:pci-irq-levels #:pci-irq-pulse #:pci-irq-line #:pci-irq-status
    #:pci-irq-msi-enabled-p #:pci-irq-msix-enabled-p #:pci-irq-refused
    #:pci-msg-count #:pci-msg-address #:pci-msg-data #:pci-msg-source #:pci-msg-consume #:pci-msg-reset
    ;; cfg.lisp: the type 0 configuration header
    #:pci-cfg #:make-pci-cfg #:+pci-bar-none+ #:+pci-bar-mem32+ #:+pci-bar-io+ #:+pci-bar-mem64+
    #:pci-cfg-init #:pci-cfg-set #:pci-cfg-subsystem #:pci-cfg-pin #:pci-cfg-cap #:pci-cfg-bar #:pci-cfg-rom
    #:pci-cfg-read #:pci-cfg-write #:pci-cfg-word #:pci-cfg-cmd #:pci-cfg-io-p #:pci-cfg-mem-p #:pci-cfg-master-p
    #:pci-cfg-bar-base #:pci-cfg-rom-base #:pci-cfg-set-status #:pci-cfg-int-status))
