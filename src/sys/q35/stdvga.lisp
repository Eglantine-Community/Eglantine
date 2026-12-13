;;;; stdvga.lisp - the glue of the std VGA (src/dev/video/vga) at 00:01.0: its memory, option ROM, ports and picture.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The attach interface of README.md: a PCI function as QEMU's q35 has
;;;; it with -vga std (1234h:1111h at 00:01.0), its BARs (the frame
;;;; buffer, the MMIO registers) and expansion ROM, the legacy window
;;;; A0000h-BFFFFh and the ports 1CEh-1D0h (VBE) and 3B0h-3DFh. Its 16 MiB
;;;; of memory are staging space, taken at the first reset; the option ROM
;;;; is the shorthand --vgabios's file (QEMU's romfile=), by default QEMU's
;;;; vgabios-stdvga.bin where its package installs it (FreeBSD's, then
;;;; Debian's share/qemu), read at run time (never in git); without one the
;;;; BIOS finds no video ROM.
;;;;
;;;; The picture: Q35-SHOW (a DEFINE-PICTURE-SHOW over VGA-SIZE and
;;;; VGA-PIXEL) and Q35-PICTURE-SIZE, for main.lisp's frame and --shot.

(in-package :sys.q35)

;; --vgabios's argument (main.lisp declares it: (:shorthand "--vgabios" *opt-vgabios* ...))
(declaim (type u32 *opt-vgabios*))
(defparameter *opt-vgabios* #xFFFFFFFF)

(declaim (type dev.video.vga:vga *vga*) (type u32 *vga-ready*))
(defparameter *vga* (dev.video.vga:make-vga))
(defparameter *vga-ready* 0)

(define-q35-pci stdvga :dev 1 :fn 0 :mmio t :rom t :vga t)
(define-q35-ports stdvga (#x1CE #x1D0) (#x3B0 #x3DF))

(defun stdvga-load-rom ()
  "--vgabios's file, else QEMU's vgabios-stdvga.bin, into the staging space, as the device's option ROM"
  (let* ((p (stage-alloc 4096))
         (n (arg-path *opt-vgabios* p 4000 "/usr/local/share/qemu/vgabios-stdvga.bin" "/usr/share/qemu/vgabios-stdvga.bin"))
         (h (if (< n 0) -1 (host-file-open p (wrap 32 n)))))
    (declare (type u32 p) (type (signed-byte 32) n h))
    (cond ((< n 0)
           (say 0 "q35: no VGA BIOS: QEMU's vgabios-stdvga.bin is in neither /usr/local/share/qemu nor /usr/share/qemu;"
                " --vgabios FILE names one. The BIOS finds no video ROM"))
          ((< h 0)
           (say 0 "q35: the VGA BIOS " (text p n) " cannot be opened: no video ROM"))
          (t
           (let ((size (host-file-size h)))
             (declare (type (signed-byte 64) size))
             (if (or (<= size 0) (> size dev.video.vga:+vga-rom-bytes+))
                 (say 0 "q35: the VGA BIOS " (text p n) " is " (dec size) " bytes: at most 64 KiB is taken")
                 (let ((ea (stage-alloc (wrap 32 size))))
                   (declare (type u32 ea))
                   (host-file-read h 0 ea (wrap 32 size))
                   (dev.video.vga:vga-set-rom *vga* ea (wrap 32 size))
                   (say 1 "q35: the VGA BIOS " (text p n) ", " (dec size) " bytes")))
             (host-file-close h)))))
  nil)

(defun stdvga-reset ()
  (when (= *vga-ready* 0)
    (setq *vga-ready* 1)
    (dev.video.vga:vga-set-vram *vga* (stage-alloc dev.video.vga:+vga-vram-bytes+) dev.video.vga:+vga-vram-bytes+)
    (stdvga-load-rom))
  (dev.video.vga:vga-reset *vga*)
  nil)

(defun stdvga-cfg-read (off) (declare (type u32 off)) (dev.video.vga:vga-cfg-read *vga* off))
(defun stdvga-cfg-write (off v mask) (declare (type u32 off v mask)) (dev.video.vga:vga-cfg-write *vga* off v mask))
(defun stdvga-line () 0)

(defun stdvga-mmio-p (pa)
  (declare (type u64 pa))
  (or (dev.video.vga:vga-lfb-p *vga* pa) (dev.video.vga:vga-mmio-p *vga* pa)))

(defun stdvga-mmio-read (pa size)
  (declare (type u64 pa) (type u32 size))
  (if (dev.video.vga:vga-lfb-p *vga* pa)
      (dev.video.vga:vga-lfb-read *vga* (wrap 32 (- pa (dev.video.vga:vga-bar0 *vga*))) size)
      (dev.video.vga:vga-mmio-read *vga* (wrap 32 (- pa (dev.video.vga:vga-bar2 *vga*))) size)))

(defun stdvga-mmio-write (pa size v)
  (declare (type u64 pa) (type u32 size v))
  (if (dev.video.vga:vga-lfb-p *vga* pa)
      (dev.video.vga:vga-lfb-write *vga* (wrap 32 (- pa (dev.video.vga:vga-bar0 *vga*))) size v)
      (dev.video.vga:vga-mmio-write *vga* (wrap 32 (- pa (dev.video.vga:vga-bar2 *vga*))) size v))
  nil)

(defun stdvga-rom-read (off) (declare (type u32 off)) (dev.video.vga:vga-rom-read *vga* off))
(defun stdvga-rom-size () dev.video.vga:+vga-rom-bytes+)

(defun stdvga-vga-read (off size)
  "SIZE bytes of the window at A0000h + OFF, the lowest first"
  (declare (type u32 off size))
  (let ((v 0))
    (declare (type u32 v))
    (dotimes (i size) (setq v (logior v (ash (dev.video.vga:vga-mem-read *vga* (+ off i)) (* 8 i)))))
    v))

(defun stdvga-vga-write (off size v)
  (declare (type u32 off size v))
  (dotimes (i size) (dev.video.vga:vga-mem-write *vga* (+ off i) (ldb (byte 8 (* 8 i)) v)))
  nil)

(defun stdvga-port-read (port size)
  (declare (type u32 port size))
  (dev.video.vga:vga-port-read *vga* port size))

(defun stdvga-port-write (port size v)
  (declare (type u32 port size v))
  (dev.video.vga:vga-port-write *vga* port size v))

;;; the picture
(defun q35-picture-size ()
  "the picture's size, width + 65536 x height (0 while the VGA has shown nothing)"
  (dev.video.vga:vga-size *vga*))
(define-picture-hash q35-picture-hash (dev.video.vga:vga-size *vga*) (x y) (dev.video.vga:vga-pixel *vga* x y))

;; the picture through the presenter: show.lisp defines it again where the presenter is loaded
(declaim (notinline q35-show))
(defun q35-show () nil)
