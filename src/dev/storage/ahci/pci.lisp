;;;; pci.lisp - the AHCI HBA's PCI function, as ICH9's at 00:1F.2: its configuration space, BAR5, MSI and INTA#.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The type 0 header of src/dev/bus/pci (cfg.lisp) with [QEMU-PC]'s values
;;;; for its ich9-ahci (hw/ide/ich.c, read for facts):
;;;;
;;;;   00h  8086h:2922h (the 82801IR's SATA controller in AHCI mode)
;;;;   04h  CMD: I/O space, memory space, bus master, Interrupt Disable
;;;;        written; STS: Capabilities List, IS the HBA's INTx level
;;;;   08h  revision 02h, class 010601h (mass storage, SATA, AHCI 1.0:
;;;;        [AHCI131] 2.1.6, 2.1.7)
;;;;   0Ch  Cache Line Size 08h written ([QEMU-PC]'s reset value)
;;;;   24h  BAR5, ABAR: 4 KiB of memory (32 bits, not prefetchable), the
;;;;        registers of ahci.lisp ([QEMU-PC]'s AHCI_MEM_BAR_SIZE)
;;;;   34h  80h; 3Ch Interrupt Pin 1 (INTA#)
;;;;   80h  MSI (src/dev/bus/pci): one vector, the last capability
;;;;
;;;; Not described: BAR4, the Index-Data Pair ([AHCI131] 10.14), and the
;;;; SATA capability that points to it ([QEMU-PC] has both); ICH9's
;;;; Address Map register at 90h (MSI's 24 bytes of src/dev/bus/pci reach it);
;;;; power management (no PM capability: the function is always in D0).

(in-package :dev.storage.ahci)

(defconstant +cfg-msi+ #x80)
(defconstant +cfg-msi-end+ #x98)

(defun cfg-reset (h)
  "the configuration space at reset, MSI off, no interrupt"
  (declare (type ahci h))
  (let ((c (ahci-cfg h)))
    (pci-cfg-init c #x8086 #x2922 2 #x010601 #x0407)
    (pci-cfg-bar c 5 +pci-bar-mem32+ #x1000)
    (pci-cfg-cap c +cfg-msi+)
    (pci-cfg-pin c 1)
    (pci-cfg-write c #xC 8 #xFF))
  (pci-irq-setup (ahci-irq h) 0 0 0 1)
  (pci-irq-reset (ahci-irq h))
  (setf (dev-irq h) 0)
  nil)

(defun ahci-set-source (h rid)
  "the function's requester ID: bus << 8 | device << 3 | function (00:1F.2 is 00FAh)"
  (declare (type ahci h) (type u32 rid))
  (pci-irq-set-source (ahci-irq h) rid))

(defun bar-on-p (h)
  "BAR5 answers: memory space enabled"
  (declare (type ahci h))
  (pci-cfg-mem-p (ahci-cfg h)))

(defun ahci-abar (h)
  "BAR5's address, 0 while memory space is off"
  (declare (type ahci h))
  (if (bar-on-p h) (pci-cfg-bar-base (ahci-cfg h) 5) 0))

(defun ahci-cfg-read (h off)
  "the configuration word at byte offset OFF"
  (declare (type ahci h) (type u32 off))
  (if (and (>= off +cfg-msi+) (< off +cfg-msi-end+))
      (pci-irq-msi-read (ahci-irq h) (- (logand off #xFC) +cfg-msi+) 0)
      (pci-cfg-read (ahci-cfg h) (logand off #xFFC))))

(defun ahci-cfg-write (h off v mask)
  "the configuration word at byte offset OFF written V in the byte lanes MASK"
  (declare (type ahci h) (type u32 off v mask))
  (if (and (>= off +cfg-msi+) (< off +cfg-msi-end+))
      (pci-irq-msi-write (ahci-irq h) (- (logand off #xFC) +cfg-msi+) v mask)
      (progn (pci-cfg-write (ahci-cfg h) (logand off #xFFC) v mask)
             (when (= (logand off #xFFC) 4)
               (pci-irq-command (ahci-irq h) (pci-cfg-cmd (ahci-cfg h)))
               (dotimes (p +ahci-ports+) (port-run h p)))))
  (irq-update h)
  nil)
