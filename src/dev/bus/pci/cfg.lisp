;;;; cfg.lisp - a PCI function's type 0 configuration header: IDs, CMD and STS, BARs, the expansion ROM, INTx.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The 256 bytes every conventional PCI function has, described once for
;;;; every PCI device of src/dev that is not a PCI Express function of its
;;;; own (src/dev/storage/nvme keeps its own). The offsets and bits are [PCIREGS]'s
;;;; and [FBSDPCI]'s (the PCI specifications are not public):
;;;;
;;;;   00h  Vendor ID, Device ID (read only)
;;;;   04h  CMD (the bits the device declares writable: I/O space 0, memory
;;;;        space 1, bus master 2, Interrupt Disable 10); STS: Capabilities
;;;;        List (4) set when the device has a capability, Interrupt Status
;;;;        (3) the device's INTx level, the error bits 15:11 and 8 cleared
;;;;        by a 1 written (PCI-CFG-SET-STATUS sets them)
;;;;   08h  Revision ID, class code (read only)
;;;;   0Ch  Cache Line Size written; Latency Timer, Header Type 00h, BIST 0
;;;;   10h  BAR0 to BAR5: a memory BAR of 32 bits, an I/O BAR, or a memory BAR
;;;;        of 64 bits over two (PCI-CFG-BAR). A BAR's address bits below
;;;;        its size read 0, so that writing FFFFFFFFh and reading it back
;;;;        gives the size; its type bits are read only. A BAR the device
;;;;        does not declare reads 0 and takes no write
;;;;   2Ch  Subsystem Vendor and Subsystem IDs (read only)
;;;;   30h  the expansion ROM BAR (PCI-CFG-ROM): bits 31:11 the address,
;;;;        bit 0 the enable
;;;;   34h  the first capability's offset
;;;;   3Ch  Interrupt Line written; Interrupt Pin (1 INTA# .. 4 INTD#, 0 none)
;;;;
;;;; Every other word holds what the device sets there (PCI-CFG-SET, its
;;;; capabilities' words and the bits a write changes). A device answers its
;;;; capabilities' live words itself (src/dev/bus/pci's MSI, say) and leaves the
;;;; rest to PCI-CFG-READ and PCI-CFG-WRITE; it reads CMD after a write to
;;;; act on it (PCI-CFG-CMD).

(in-package :dev.bus.pci)

(defconstant +pci-bar-none+ 0)
(defconstant +pci-bar-mem32+ 1)
(defconstant +pci-bar-io+ 2)
(defconstant +pci-bar-mem64+ 3)

(defstruct (pci-cfg (:conc-name pcf-))
  (w (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (64)))
  (rw (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0)   ; the bits a write sets
   :type (simple-array (unsigned-byte 32) (64)))
  (w1c (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0)  ; the bits a 1 written clears
   :type (simple-array (unsigned-byte 32) (64)))
  (kind (make-array 6 :element-type '(unsigned-byte 32) :initial-element 0)  ; each BAR's +PCI-BAR-...+
   :type (simple-array (unsigned-byte 32) (6))))

(defun pci-cfg-init (c vid did rev class cmd-rw)
  "a function's header at reset: Vendor VID, Device DID, Revision REV, the 24-bit class code CLASS, the CMD bits
   CMD-RW writable, no BAR, no capability, no interrupt pin"
  (declare (type pci-cfg c) (type u32 vid did rev class cmd-rw))
  (dotimes (k 64) (setf (aref (pcf-w c) k) 0 (aref (pcf-rw c) k) 0 (aref (pcf-w1c c) k) 0))
  (dotimes (k 6) (setf (aref (pcf-kind c) k) +pci-bar-none+))
  (setf (aref (pcf-w c) 0) (logior (logand vid #xFFFF) (ash (logand did #xFFFF) 16))
        (aref (pcf-w c) 2) (logior (logand rev #xFF) (ash (logand class #xFFFFFF) 8))
        (aref (pcf-rw c) 1) (logand cmd-rw #xFFFF)
        (aref (pcf-w1c c) 1) #xF9000000                     ; STS: the error bits 15:11, 8
        (aref (pcf-rw c) 3) #xFF                            ; Cache Line Size
        (aref (pcf-rw c) 15) #xFF)                          ; Interrupt Line
  nil)

(defun pci-cfg-set (c off v rw)
  "the word at byte OFF set to V, the bits RW writable from now on (a capability's words, a device's registers)"
  (declare (type pci-cfg c) (type u32 off v rw))
  (let ((k (logand (ash off -2) 63)))
    (setf (aref (pcf-w c) k) v (aref (pcf-rw c) k) rw))
  nil)

(defun pci-cfg-subsystem (c svid sid)
  (declare (type pci-cfg c) (type u32 svid sid))
  (setf (aref (pcf-w c) 11) (logior (logand svid #xFFFF) (ash (logand sid #xFFFF) 16)))
  nil)

(defun pci-cfg-pin (c pin)
  "the Interrupt Pin: 1 INTA# to 4 INTD#, 0 none"
  (declare (type pci-cfg c) (type u32 pin))
  (setf (aref (pcf-w c) 15) (logior (logand (aref (pcf-w c) 15) #xFF) (ash (logand pin #xFF) 8)))
  nil)

(defun pci-cfg-cap (c first)
  "the capabilities list: its first capability at byte FIRST (STS's Capabilities List set)"
  (declare (type pci-cfg c) (type u32 first))
  (setf (aref (pcf-w c) 13) (logand first #xFC)
        (aref (pcf-w c) 1) (logior (aref (pcf-w c) 1) #x100000))
  nil)

(defun pci-cfg-bar (c i kind size)
  "BAR I (0 to 5) of KIND (+pci-bar-mem32+, +pci-bar-io+, +pci-bar-mem64+: I and I + 1) and SIZE bytes, a power of 2
   (16 at least for memory, 4 for I/O)"
  (declare (type pci-cfg c) (type u32 i kind) (type u64 size))
  (let ((k (+ 4 i)) (lo (wrap 32 (lognot (- size 1)))))
    (declare (type u32 k lo))
    (setf (aref (pcf-kind c) i) kind)
    (cond ((= kind +pci-bar-io+)
           (setf (aref (pcf-w c) k) 1 (aref (pcf-rw c) k) (logand lo #xFFFFFFFC)))
          ((= kind +pci-bar-mem64+)
           (setf (aref (pcf-w c) k) 4 (aref (pcf-rw c) k) (logand lo #xFFFFFFF0)
                 (aref (pcf-w c) (+ k 1)) 0 (aref (pcf-rw c) (+ k 1)) (wrap 32 (ash (lognot (- size 1)) -32))
                 (aref (pcf-kind c) (+ i 1)) +pci-bar-none+))
          (t (setf (aref (pcf-w c) k) 0 (aref (pcf-rw c) k) (logand lo #xFFFFFFF0)))))
  nil)

(defun pci-cfg-rom (c size)
  "the expansion ROM BAR (30h) for a ROM of SIZE bytes, a power of 2 of 2 KiB at least; 0: none"
  (declare (type pci-cfg c) (type u32 size))
  (setf (aref (pcf-w c) 12) 0
        (aref (pcf-rw c) 12) (if (= size 0) 0 (logior (logand (wrap 32 (lognot (- size 1))) #xFFFFF800) 1)))
  nil)

(defun pci-cfg-read (c off)
  "the configuration word at byte OFF (above 255: 0)"
  (declare (type pci-cfg c) (type u32 off))
  (if (>= off 256) 0 (aref (pcf-w c) (ash off -2))))

(defun pci-cfg-write (c off v mask)
  "the configuration word at byte OFF written V in the byte lanes MASK: its writable bits take V, its write-one-to-clear
   bits written 1 clear"
  (declare (type pci-cfg c) (type u32 off v mask))
  (when (< off 256)
    (let* ((k (ash off -2)) (old (aref (pcf-w c) k)) (rw (aref (pcf-rw c) k)) (vm (logand v mask)))
      (declare (type u32 k old rw vm))
      (setf (aref (pcf-w c) k)
            (logand (logior (logand old (wrap 32 (lognot (logand rw mask)))) (logand vm rw))
                    (wrap 32 (lognot (logand vm (aref (pcf-w1c c) k))))))))
  nil)

(defun pci-cfg-word (c k) (declare (type pci-cfg c) (type u32 k)) (aref (pcf-w c) (logand k 63)))

(defun pci-cfg-cmd (c)
  "CMD: bit 0 I/O space, 1 memory space, 2 bus master, 10 Interrupt Disable"
  (declare (type pci-cfg c))
  (logand (aref (pcf-w c) 1) #xFFFF))

(defun pci-cfg-io-p (c) (declare (type pci-cfg c)) (logbitp 0 (pci-cfg-cmd c)))
(defun pci-cfg-mem-p (c) (declare (type pci-cfg c)) (logbitp 1 (pci-cfg-cmd c)))
(defun pci-cfg-master-p (c) (declare (type pci-cfg c)) (logbitp 2 (pci-cfg-cmd c)))

(defun pci-cfg-bar-base (c i)
  "BAR I's address as the function decodes it (a 64-bit BAR with its upper half)"
  (declare (type pci-cfg c) (type u32 i))
  (let ((kind (aref (pcf-kind c) i)) (w (aref (pcf-w c) (+ 4 i))))
    (declare (type u32 kind w))
    (cond ((= kind +pci-bar-io+) (logand w #xFFFFFFFC))
          ((= kind +pci-bar-mem64+) (logior (logand w #xFFFFFFF0) (ash (aref (pcf-w c) (+ 5 i)) 32)))
          ((= kind +pci-bar-mem32+) (logand w #xFFFFFFF0))
          (t 0))))

(defun pci-cfg-rom-base (c)
  "the expansion ROM's address while its enable and memory space are on, else 0"
  (declare (type pci-cfg c))
  (let ((w (aref (pcf-w c) 12)))
    (declare (type u32 w))
    (if (and (logbitp 0 w) (pci-cfg-mem-p c)) (logand w #xFFFFF800) 0)))

(defun pci-cfg-set-status (c bits)
  "STS's bits BITS (a 16-bit value: 3 Interrupt Status, 13 Received Master-Abort, ...) set"
  (declare (type pci-cfg c) (type u32 bits))
  (setf (aref (pcf-w c) 1) (logior (aref (pcf-w c) 1) (ash (logand bits #xFFFF) 16)))
  nil)

(defun pci-cfg-int-status (c up)
  "STS.IS (bit 3) from UP, the function's INTx level"
  (declare (type pci-cfg c) (type u32 up))
  (setf (aref (pcf-w c) 1) (if (= up 1)
                               (logior (aref (pcf-w c) 1) #x80000)
                               (logand (aref (pcf-w c) 1) (wrap 32 (lognot #x80000)))))
  nil)
