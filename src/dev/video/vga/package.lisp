;;;; package.lisp - the DEV.VIDEO.VGA package: a standard VGA with the Bochs VBE extensions, as QEMU's PCI 1234:1111.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.video.vga
  (:use :cl :core :lib :dev :dev.bus.pci)
  (:export
    #:vga #:make-vga #:vga-reset #:vga-set-vram #:vga-set-rom #:vga-port-read #:vga-port-write
    #:vga-mem-read #:vga-mem-write #:vga-lfb-read #:vga-lfb-write #:vga-mmio-read #:vga-mmio-write
    #:vga-cfg-read #:vga-cfg-write #:vga-bar0 #:vga-bar2 #:vga-lfb-p #:vga-mmio-p #:vga-rom-read #:vga-rom-p
    #:vga-size #:vga-pixel #:vga-vbe-p #:vga-text-p #:vga-vram #:+vga-vram-bytes+ #:+vga-rom-bytes+))
