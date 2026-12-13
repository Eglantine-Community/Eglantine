;;;; pci.lisp - the std VGA's PCI function: its configuration space, the frame buffer and MMIO BARs, the option ROM.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The type 0 header of src/dev/bus/pci (cfg.lisp) with [QEMU-PC]'s values for
;;;; its "VGA" device (hw/display/vga-pci.c, read for facts; the IDs and BARs
;;;; as QEMU 11.1.2's `info pci' shows them):
;;;;
;;;;   00h  1234h:1111h; subsystem 1AF4h:1100h (QEMU's default)
;;;;   04h  CMD: I/O space, memory space, bus master, Interrupt Disable written
;;;;   08h  revision 00h, class 030000h (display, VGA compatible)
;;;;   10h  BAR0: the memory (16 MiB), 32 bits, prefetchable
;;;;   18h  BAR2: 4 KiB of memory, the MMIO registers of vga.lisp
;;;;   30h  the expansion ROM: 64 KiB, vgabios-stdvga.bin given at run time
;;;;   3Ch  no interrupt pin
;;;;
;;;; The legacy ports (3B0h-3DFh, 1CEh-1D0h) and the window A0000h-BFFFFh
;;;; answer whatever the command register says, as QEMU's do. Not
;;;; described: the EDID block at BAR2 000h-3FFh (it reads 0, so a driver
;;;; finds no EDID header and keeps its default modes).

(in-package :dev.video.vga)

(defun cfg-reset (v c)
  "the configuration space at reset"
  (declare (type vga v) (type pci-cfg c))
  (pci-cfg-init c #x1234 #x1111 0 #x030000 #x0407)
  (pci-cfg-subsystem c #x1AF4 #x1100)
  (pci-cfg-bar c 0 +pci-bar-mem32+ (vga-vsize v))
  (pci-cfg-set c #x10 8 (wrap 32 (logand (lognot (- (vga-vsize v) 1)) #xFFFFFFF0)))  ; prefetchable
  (pci-cfg-bar c 2 +pci-bar-mem32+ #x1000)
  (pci-cfg-rom c +vga-rom-bytes+)
  nil)

(defun vga-reset (v)
  "power-on ([QEMU-PC] vga_common_reset): every register 0, VBE off with the ID B0C5h; the memory kept"
  (declare (type vga v))
  (dev-reset v)
  (setf (vga-misc v) 0 (vga-st01 v) 0 (vga-fcr v) 0 (vga-sri v) 0 (vga-gri v) 0 (vga-ari v) 0 (vga-flip v) 0
        (vga-cri v) 0 (vga-dri v) 0 (vga-dwi v) 0 (vga-dsub v) 0 (vga-dstate v) 0 (vga-dcache v) 0
        (vga-latch v) 0 (vga-bank v) 0 (vga-vbei v) 0 (vga-vline v) 0 (vga-vstart v) 0 (vga-dac8 v) 0
        (vga-lastsize v) 0 (vga-writes v) 0)
  (setf (vbe v +vbe-id+) #xB0C5)
  (cfg-reset v (vga-cfg v))
  nil)

(defun vga-cfg-read (v off)
  "the configuration word at byte offset OFF"
  (declare (type vga v) (type u32 off))
  (pci-cfg-read (vga-cfg v) (logand off #xFFC)))

(defun vga-cfg-write (v off val mask)
  "the configuration word at byte offset OFF written VAL in the byte lanes MASK"
  (declare (type vga v) (type u32 off val mask))
  (pci-cfg-write (vga-cfg v) (logand off #xFFC) val mask)
  nil)

(defun vga-bar0 (v)
  "the frame buffer's address, 0 while memory space is off"
  (declare (type vga v))
  (if (pci-cfg-mem-p (vga-cfg v)) (pci-cfg-bar-base (vga-cfg v) 0) 0))

(defun vga-bar2 (v)
  "the MMIO registers' address, 0 while memory space is off"
  (declare (type vga v))
  (if (pci-cfg-mem-p (vga-cfg v)) (pci-cfg-bar-base (vga-cfg v) 2) 0))

(defun vga-lfb-p (v pa)
  "PA is in the frame buffer's BAR"
  (declare (type vga v) (type u64 pa))
  (let ((b (vga-bar0 v)))
    (declare (type u64 b))
    (and (/= b 0) (>= pa b) (< pa (+ b (vga-vsize v))))))

(defun vga-mmio-p (v pa)
  "PA is in the MMIO BAR"
  (declare (type vga v) (type u64 pa))
  (let ((b (vga-bar2 v)))
    (declare (type u64 b))
    (and (/= b 0) (>= pa b) (< pa (+ b #x1000)))))

(defun vga-rom-p (v pa)
  "PA is in the expansion ROM while its BAR is enabled"
  (declare (type vga v) (type u64 pa))
  (let ((b (pci-cfg-rom-base (vga-cfg v))))
    (declare (type u64 b))
    (and (/= b 0) (/= (vga-romlen v) 0) (>= pa b) (< pa (+ b +vga-rom-bytes+)))))

(defun vga-rom-read (v off)
  "the option ROM's byte OFF: 0 past the image"
  (declare (type vga v) (type u32 off))
  (if (< off (vga-romlen v)) (mem-read 8 (+ (vga-rom v) off)) 0))
