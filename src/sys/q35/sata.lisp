;;;; sata.lisp - the glue of ICH9's AHCI controllers (src/dev/storage/ahci): the disks and the CD-ROM of the shorthands.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The attach interface of README.md: each controller a PCI function with
;;;; one memory BAR (ABAR, 4 KiB), INTA# and MSI. Its DMA is RAM's wide space
;;;; at the physical address (flat 0, every address bit, below the RAM's
;;;; top). The media are the shorthands' (docs/run.md, "Shorthands"):
;;;;
;;;;   --hda .. --hdz   hard disks: disk N (--hda 0) on controller N / 6,
;;;;                    port N mod 6. Controller 0 is the board's, at
;;;;                    00:1F.2, so --hda .. --hdf are QEMU's drive indices
;;;;                    0-5 on its ports 0-5, as QEMU's q35 places -hda ..
;;;;                    -hdd ([QEMU-PC] pc_q35.c: ide_drive_get over the six
;;;;                    ports, one unit a bus). QEMU leaves an index past 5
;;;;                    without a device; here --hdg .. --hdz are on more
;;;;                    ICH9 AHCI controllers, at 00:04.0 (--hdg .. --hdl),
;;;;                    00:05.0, 00:06.0 and 00:07.0 (--hdy, --hdz), each
;;;;                    there only when it has a disk.
;;;;   --cdrom          the ATAPI DVD-ROM drive on port 2: QEMU's -cdrom,
;;;;                    drive index 2, so not with --hdc (QEMU refuses the
;;;;                    two as well). main.lisp gives it IMAGE too.
;;;;
;;;; A command's DMA writes RAM directly, so the CPU's decode cache is told
;;;; (MAP-CHANGED) after each write to a controller that ran commands.
;;;;
;;;; A disk's image is read-only: its writes go to its overlay's file
;;;; IMAGE.xov, which later runs load, its map in the wide space, disk N's at
;;;; (N + 1) x 256 GiB; --hdX-rw writes the image in place, --commit applies
;;;; the overlays first (src/dev/storage/blk, docs/run.md "Disks"). The media
;;;; are opened once, at the first reset; a reset keeps them.

(in-package :sys.q35)

(defconstant +no-arg+ #xFFFFFFFF)          ; src/run's ARG-NONE: the option not given
(defconstant +sata-disks+ 26)              ; --hda .. --hdz
(defconstant +sata-hbas+ 5)                ; the board's and four more: 26 disks, six a controller
(defconstant +overlay-span-bits+ 38)       ; a disk's overlay and its written bits: 256 GiB of the wide space

;; the shorthands' arguments (main.lisp declares them: (:shorthand "--hda" *opt-hd* ... :through "--hdz"),
;; (:shorthand "--cdrom" *opt-cdrom* ...))
(declaim (type (simple-array u32 (26)) *opt-hd*) (type u32 *opt-cdrom* *sata-opened*))
(defparameter *opt-hd* (make-array 26 :element-type 'u32 :initial-element #xFFFFFFFF))
(declaim (type (simple-array u32 (26)) *opt-hd-rw*))
(defparameter *opt-hd-rw* (make-array 26 :element-type 'u32 :initial-element 0))  ; 1: --hdX-rw, written in place
(defparameter *opt-cdrom* #xFFFFFFFF)
(defparameter *sata-opened* 0)

(defun sata-has-disks (c)
  "T when controller C (0 the board's) has a disk given: one past the board's is there only then"
  (declare (type u32 c))
  (let ((any nil))
    (dotimes (p 6)
      (let ((k (+ (* c 6) p)))
        (when (and (< k +sata-disks+) (/= (aref *opt-hd* k) +no-arg+)) (setq any t))))
    any))

;; (define-q35-ahci NAME DEV FN C): controller C's glue, an ICH9 AHCI at 00:DEV.FN, its structure *NAME*; one past
;; the board's (C > 0) answers its configuration space only when it has a disk (SATA-HAS-DISKS)
(defmacro define-q35-ahci (name dev fn c)
  (flet ((f (suffix) (intern (format nil "~A-~A" (symbol-name name) suffix) (find-package :sys.q35))))
    (let ((var (intern (format nil "*~A*" (symbol-name name)) (find-package :sys.q35)))
          (here (if (= c 0) t `(sata-has-disks ,c))))
      `(progn
         (declaim (type dev.storage.ahci:ahci ,var))
         (defparameter ,var (dev.storage.ahci:make-ahci))
         (define-q35-pci ,name :dev ,dev :fn ,fn :mmio t)
         (defun ,(f "RESET") ()
           (when (= *sata-opened* 0)
             (setq *sata-opened* 1)
             (sata-open))
           ;; RAM is the wide space at its physical address (mem.lisp): no flat window
           (dev.storage.ahci:ahci-set-memory ,var 0 #xFFFFFFFF 0)
           (dev.storage.ahci:ahci-set-high-memory ,var 0 (ram-end))
           (dev.storage.ahci:ahci-set-source ,var ,(+ (* dev 8) fn))
           (dev.storage.ahci:ahci-reset ,var)
           nil)
         (defun ,(f "CFG-READ") (off)
           (declare (type u32 off))
           (if ,here (dev.storage.ahci:ahci-cfg-read ,var off) #xFFFFFFFF))
         (defun ,(f "CFG-WRITE") (off v mask)
           (declare (type u32 off v mask))
           (when ,here (dev.storage.ahci:ahci-cfg-write ,var off v mask))
           nil)
         (defun ,(f "LINE") () (if ,here (dev.storage.ahci:ahci-line ,var) 0))
         (defun ,(f "MMIO-P") (pa)
           (declare (type u64 pa))
           (let ((b (dev.storage.ahci:ahci-abar ,var)))
             (declare (type u64 b))
             (and ,here (/= b 0) (>= pa b) (< pa (+ b #x1000)))))
         (defun ,(f "MMIO-READ") (pa size)
           (declare (type u64 pa) (type u32 size))
           (let ((off (wrap 32 (- pa (dev.storage.ahci:ahci-abar ,var)))))
             (declare (type u32 off))
             (dev-lane-value (dev.storage.ahci:ahci-read ,var (logand off #xFFC)) off size)))
         (defun ,(f "MMIO-WRITE") (pa size v)
           (declare (type u64 pa) (type u32 size v))
           (let ((off (wrap 32 (- pa (dev.storage.ahci:ahci-abar ,var)))) (n (dev.storage.ahci:ahci-commands ,var)))
             (declare (type u32 off) (type u64 n))
             (dev.storage.ahci:ahci-write ,var (logand off #xFFC) (wrap 32 (ash v (dev-lane-shift off))) (dev-lane-mask off size))
             ;; commands ran (their DMA into RAM, at once): code the CPU decoded may be under it
             (unless (= n (dev.storage.ahci:ahci-commands ,var)) (map-changed)))
           nil)))))

(define-q35-ahci sata 31 2 0)
(define-q35-ahci sata1 4 0 1)
(define-q35-ahci sata2 5 0 2)
(define-q35-ahci sata3 6 0 3)
(define-q35-ahci sata4 7 0 4)

(defun sata-hba (c)
  (declare (type u32 c))
  (case c (0 *sata*) (1 *sata1*) (2 *sata2*) (3 *sata3*) (t *sata4*)))

(defun sata-open-disk (k)
  "disk K (--hda 0) on its controller and port, over its write overlay"
  (declare (type u32 k))
  (let* ((h (sata-hba (floor k 6))) (port (mod k 6)) (p (stage-alloc 4096)) (letter (+ p 4000))
         (n (host-arg (aref *opt-hd* k) p 4000)))
    (declare (type u32 port p letter) (type (signed-byte 32) n))
    (mem-write 8 letter (+ 97 k))           ; the option's last letter: --hdA
    (if (or (<= n 0) (= (dev.storage.ahci:ahci-set-disk h port p (wrap 32 n)) 0))
        (say 0 "q35: --hd" (text letter 1) "'s image " (text p (max n 0)) " cannot be opened: no disk there")
        (progn
          (dev.storage.ahci:ahci-set-overlay h port (ash (+ k 1) +overlay-span-bits+))
          (dev.storage.ahci:ahci-store h port k p (wrap 32 n) (aref *opt-hd-rw* k))
          (say 1 "q35: --hd" (text letter 1) " on AHCI " (udec (floor k 6)) " port " (udec port)))))
  nil)

(defun wide-reserve ()
  "the wide space reserved, once and first: RAM and its pages' versions below 256 GiB (params.lisp), the disks'
   overlays from 256 GiB to the last disk's end"
  (let ((top 0))
    (declare (type u32 top))
    (dotimes (k +sata-disks+)
      (unless (= (aref *opt-hd* k) +no-arg+) (setq top (+ k 1))))
    (host-wmem-reserve (max +wide-bits-min+ (+ +overlay-span-bits+ (integer-length (+ top 1))))))
  nil)

(defun sata-open ()
  "the shorthands' media: the disks over their overlays (the wide space reserved for them), the CD-ROM on port 2"
  (let ((top 0))
    (declare (type u32 top))
    (dotimes (k +sata-disks+)
      (unless (= (aref *opt-hd* k) +no-arg+) (setq top (+ k 1))))
    (unless (= top 0)
      ;; disk N's overlay at (N + 1) << 38 and its written bits 128 GiB above (main.lisp reserved the space to the
      ;; last disk's end before RAM was touched: WIDE-RESERVE)
      (dotimes (k +sata-disks+)
        (unless (= (aref *opt-hd* k) +no-arg+) (sata-open-disk k)))))
  (dev.storage.blk:blk-commit-check)
  (let ((arg *opt-cdrom*))
    (declare (type u32 arg))
    (unless (= arg +no-arg+)
      (let* ((p (stage-alloc 4096)) (n (host-arg arg p 4096)))
        (declare (type u32 p) (type (signed-byte 32) n))
        (if (or (<= n 0) (= (dev.storage.ahci:ahci-set-drive *sata* 2 p (wrap 32 n)) 0))
            (say 0 "q35: the CD-ROM's image cannot be opened: the drive has no disc")
            (say 1 "q35: the CD-ROM on AHCI port 2")))))
  nil)

(defun sata-port2-clash-p ()
  "T when --hdc and --cdrom are both given: both are AHCI port 2 (QEMU's drive index 2), which main.lisp refuses"
  (and (/= (aref *opt-hd* 2) +no-arg+) (/= *opt-cdrom* +no-arg+)))
