;;;; pci.lisp - the NVMe controller's PCI Express function: its configuration space and interrupts, through src/dev/bus/pci.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [NVME14] 2 gives the configuration space of an NVMe controller on PCI
;;;; Express; its MSI-X capability, table and PBA, and INTA#, are
;;;; src/dev/bus/pci's (the controller's PCI-IRQ, NVME-IRQ).
;;;;
;;;; The configuration space's 256 bytes (NVME-CFG-READ, NVME-CFG-WRITE: a
;;;; word's byte offset and the byte lanes a write touches; the extended
;;;; space above reads 0: no extended capability):
;;;;
;;;;   00h  ID: the machine's Vendor and Device IDs (NVME-SET-IDS), RO
;;;;   04h  CMD: IOSE, MSE, BME, SEE, ID written (2.1.2); STS: CL 1, IS the
;;;;        interrupt status, RMA set by a master abort and cleared by a 1
;;;;   08h  RID 0, CC 010802h: mass storage, NVM, NVM Express I/O (2.1.5)
;;;;   0Ch  CLS written; MLT, HTYPE (single function), BIST 0
;;;;   10h  MLBAR: BAR0, 16 KiB anywhere in 64 bits (BA 31:14 written, TP 10b)
;;;;   14h  MUBAR: its upper 32 bits, written
;;;;   2Ch  SS: the machine's Subsystem IDs
;;;;   34h  CAP 40h; 3Ch INTR: ILINE written, IPIN 1 (INTA#)
;;;;   40h  PMCAP (2.2): version 3 (PCI PM 1.2, [QEMU]'s value for it), no
;;;;        D1, D2 or PME; PMCS: PS written D0 or D3hot, NSFRST 1 (D3hot to
;;;;        D0 resets nothing). D1 and D2 (not supported) are refused, the
;;;;        state kept, said once. In D3hot BAR0 is off and interrupts are
;;;;        blocked (2.2.3)
;;;;   50h  MSI-X (2.4, src/dev/bus/pci): 17 vectors, the table at BAR0 2000h,
;;;;        the PBA at BAR0 3000h
;;;;   60h  PCI Express (2.5): version 2, an endpoint; PXDCAP FLRC and RER,
;;;;        128-byte payloads; PXDC's MRRS (reset 512 bytes), ENS, ERO
;;;;        (reset 1: both resets left to the implementation, this
;;;;        description's choice) and the error reporting enables written,
;;;;        IFLR written 1 a Function Level Reset (reads 0); PXLCAP and PXLS
;;;;        one 2.5 GT/s lane; PXLC's ECPM, ES, CCC, RCB and ASPMC written;
;;;;        PXDCAP2 CTDS; PXDC2's LTRME and CTD written. No MSI or AER
;;;;        capability.
;;;;
;;;; - A Function Level Reset is a Controller Level Reset ([NVME14] 7.3.2)
;;;;   with the configuration space, the MSI-X table and AQA, ASQ and ACQ
;;;;   at their reset values.
;;;; - Interrupts (7.5). The controller's interrupt status IS has a bit for
;;;;   each vector whose completion queues (interrupts enabled) hold entries
;;;;   the host has not acknowledged with a head doorbell, its INTMS bit
;;;;   clear (7.5.1). With MSI-X disabled IS is the PCI-IRQ's levels: INTA#
;;;;   (the baseline's line 0, DEV-IRQ) is its bit 0 while CMD.ID is clear
;;;;   and the function in D0, and STS.IS shows it. With MSI-X enabled
;;;;   each completion posted to a queue with interrupts enabled is a pulse
;;;;   of its vector (7.5.2): its message, or a pending bit while masked,
;;;;   bus mastering is off or the function is in D3hot; the machine takes
;;;;   the messages from src/dev/bus/pci's queue (PCI-MSG-*).
;;;; - Interrupt coalescing (5.21.1.8) is kept and read back, and every
;;;;   interrupt is sent at once: "an implementation may ignore these
;;;;   fields" (7.5).

(in-package :dev.storage.nvme)

(defconstant +cfg-cmd-rw+ #x0507)        ; IOSE, MSE, BME, SEE, ID
(defconstant +sts-is+ #x80000)
(defconstant +sts-rma+ #x20000000)
(defconstant +cfg-msix+ #x50)            ; the MSI-X capability's offset, src/dev/bus/pci's words
(defconstant +cfg-msix-end+ #x5C)

(defun cfg-rw (w)
  "the bits of configuration word W that a write sets"
  (declare (type u32 w))
  (case w
    (1 +cfg-cmd-rw+)
    (3 #xFF)                              ; CLS
    (4 #xFFFFC000)                        ; MLBAR's BA: 16 KiB
    (5 #xFFFFFFFF)                        ; MUBAR
    (15 #xFF)                             ; ILINE
    (17 #x3)                              ; PMCS.PS
    (26 #x781F)                           ; PXDC: MRRS, ENS, ERO, URRE, FERE, NFERE, CERE
    (28 #x01CB)                           ; PXLC: ECPM, ES, CCC, RCB, ASPMC
    (34 #x0410)                           ; PXDC2: LTRME, CTD
    (t 0)))

(defun cfg-reset (o)
  "the configuration space, the MSI-X table and PBA at their reset values; no interrupt"
  (declare (type nvme o))
  (let ((c (nvme-cfg o)))
    (dotimes (k 64) (setf (aref c k) 0))
    (setf (aref c 0) (logior (nvme-vid o) (ash (nvme-did o) 16))
          (aref c 1) #x00100000               ; STS.CL
          (aref c 2) #x01080200               ; class 01h, subclass 08h, interface 02h
          (aref c 4) #x00000004               ; a 64-bit memory BAR
          (aref c 11) (logior (nvme-ssvid o) (ash (nvme-ssid o) 16))
          (aref c 13) #x40
          (aref c 15) #x0100                  ; IPIN INTA#
          (aref c 16) #x00035001              ; PMCAP: next 50h, version 3
          (aref c 17) #x0008                  ; PMCS: NSFRST
          (aref c 24) #x00020010              ; PCI Express: version 2, an endpoint
          (aref c 25) #x10008000              ; PXDCAP: FLRC, RER
          (aref c 26) #x2010                  ; PXDC: MRRS 512 bytes, ERO
          (aref c 27) #x00000011              ; PXLCAP: 2.5 GT/s, x1
          (aref c 28) #x00110000              ; PXLS: 2.5 GT/s, x1
          (aref c 33) #x10))                  ; PXDCAP2: CTDS
  (pci-irq-setup (nvme-irq o) +nvme-vectors+ +r-msix+ +r-pba+ 0)
  (pci-irq-reset (nvme-irq o))
  (setf (dev-irq o) 0)
  nil)

(defun nvme-cfg-read (o off)
  "the configuration word at byte offset OFF"
  (declare (type nvme o) (type u32 off))
  (cond ((>= off 256) 0)
        ((and (>= off +cfg-msix+) (< off +cfg-msix-end+)) (pci-irq-msix-read (nvme-irq o) (- off +cfg-msix+) #x60))
        (t (aref (nvme-cfg o) (ash off -2)))))

(defun nvme-cfg-write (o off v mask)
  "the configuration word at byte offset OFF written V in the byte lanes MASK"
  (declare (type nvme o) (type u32 off v mask))
  (when (< off 256)
    (let* ((w (ash off -2)) (c (nvme-cfg o)) (old (aref c w)) (rw (cfg-rw w))
           (new (logior (logand old (wrap 32 (lognot rw))) (logand (dev-merge old v mask) rw))))
      (declare (type u32 w old rw new))
      (cond ((= w 1)
             ;; STS.RMA: a 1 written clears it
             (setq new (logand new (wrap 32 (lognot (logand (logand v mask) +sts-rma+)))))
             (setf (aref c 1) new)
             (pci-irq-command (nvme-irq o) (logand new #xFFFF))
             (irq-update o)
             (when (and (logbitp 2 new) (not (logbitp 2 old)))
               (run-all o)))
            ((= w 17)
             (let ((ps (ldb (byte 2 0) new)))
               (declare (type u32 ps))
               (if (or (= ps 1) (= ps 2))
                   (dev-refuse o +rf-power-state+ "nvme: PMCS.PS written D" (udec ps)
                               ", not supported (D1S, D2S 0): it stays D" (udec (ldb (byte 2 0) old)))
                   (progn (setf (aref c 17) new)
                          (pci-irq-power (nvme-irq o) ps)
                          (irq-update o)))))
            ((and (>= off +cfg-msix+) (< off +cfg-msix-end+))
             (pci-irq-msix-write (nvme-irq o) (- (logand off #xFC) +cfg-msix+) v mask)
             (irq-update o))
            ((= w 26)
             (if (and (logbitp 15 v) (logbitp 15 mask))
                 (function-reset o)
                 (setf (aref c 26) new)))
            (t (setf (aref c w) new)))))
  nil)

(defun function-reset (o)
  "a Function Level Reset ([NVME14] 2.5.4, 7.3.2): unlike a Controller Reset, AQA, ASQ and ACQ reset too"
  (declare (type nvme o))
  (cfg-reset o)
  (controller-reset o)
  (dotimes (k 5) (setf (breg o (+ +r-aqa+ (* 4 k))) 0))
  nil)

(defun bar-on-p (o)
  "BAR0 answers: memory space enabled, the function in D0"
  (declare (type nvme o))
  (and (logbitp 1 (aref (nvme-cfg o) 1)) (= (ldb (byte 2 0) (aref (nvme-cfg o) 17)) 0)))

(defun msix-enabled-p (o) (declare (type nvme o)) (pci-irq-msix-enabled-p (nvme-irq o)))

(defun signal-vector (o v)
  "a completion posted to a queue of vector V with interrupts enabled: MSI-X's pulse, or IS again"
  (declare (type nvme o) (type u32 v))
  (if (msix-enabled-p o)
      (pci-irq-pulse (nvme-irq o) v)
      (irq-update o))
  nil)

(defun irq-update (o)
  "IS from the completion queues' unacknowledged entries ([NVME14] 7.5.1), the levels of INTA# with MSI-X off;
   STS.IS and the baseline's line 0 from it"
  (declare (type nvme o))
  (let ((c (nvme-cfg o)) (q (nvme-irq o)))
    (unless (msix-enabled-p o)
      (let ((is 0))
        (declare (type u32 is))
        (dotimes (k +nvme-queues+)
          (when (and (logbitp k (nvme-cqs o)) (= (aref (nvme-cq-ien o) k) 1)
                     (/= (aref (nvme-cq-head o) k) (aref (nvme-cq-tail o) k)))
            (setq is (logior is (ash 1 (aref (nvme-cq-iv o) k))))))
        (pci-irq-levels q (logand is (wrap 32 (lognot (nvme-intm o)))))))
    (setf (aref c 1) (if (= (pci-irq-status q) 1)
                         (logior (aref c 1) +sts-is+)
                         (logand (aref c 1) (wrap 32 (lognot +sts-is+))))
          (dev-irq o) (pci-irq-line q)))
  nil)
