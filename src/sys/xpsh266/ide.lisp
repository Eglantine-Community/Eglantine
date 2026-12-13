;;;; ide.lisp - the PIIX3's two IDE channels (src/dev/storage/ata) at the legacy ports, and the media of the shorthands.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [PIIX3] 3.5.1: the primary channel's command block at 1F0h-1F7h and
;;;; its control block at 3F4h-3F7h (3F6h Alternate Status and Device
;;;; Control; 3F7h goes on to ISA, the floppy's), the secondary's at
;;;; 170h-177h and 374h-377h, each decoded while IDETIM's IDE bit (15) and
;;;; function 1's I/O enable are set (piix3.lisp, IDE-DECODE-P); else the
;;;; ports go to ISA, where nothing answers. The channels' INTRQs are ISA
;;;; IRQ 14 and 15 (legacy mode, class 010180h).
;;;;
;;;; The media (docs/run.md, "Shorthands"): --hda and --hdb the primary's
;;;; master and slave, --hdc and --hdd the secondary's; --cdrom an ATAPI drive
;;;; as the secondary's master (QEMU's -cdrom, drive index 2), so not with
;;;; --hdc. IMAGE is --hda's. A disk's image is read-only: its writes go to
;;;; its overlay's file IMAGE.xov, which later runs load, its map in the wide
;;;; space, disk N's at (N + 1) x 256 GiB; --hdX-rw writes the image in place,
;;;; --commit applies the overlays first (src/dev/storage/blk, docs/run.md
;;;; "Disks"). The bus master's DMA is not described (piix3.lisp).

(in-package :sys.xpsh266)

(defconstant +no-arg+ #xFFFFFFFF)
(defconstant +overlay-span-bits+ 38)

(declaim (type (simple-array u32 (4)) *opt-hd*) (type u32 *opt-cdrom* *ide-opened* *ide-lines*)
         (type dev.storage.ata:ata *ata0* *ata1*))
(defparameter *opt-hd* (make-array 4 :element-type 'u32 :initial-element #xFFFFFFFF))
(declaim (type (simple-array u32 (4)) *opt-hd-rw*))
(defparameter *opt-hd-rw* (make-array 4 :element-type 'u32 :initial-element 0))   ; 1: --hdX-rw, written in place
(defparameter *opt-cdrom* #xFFFFFFFF)
(defparameter *ide-opened* 0)
(defparameter *ide-lines* 0)          ; the INTRQs as the 8259s last saw them: bit 0 IRQ14, bit 1 IRQ15
(defparameter *ata0* (dev.storage.ata:make-ata))
(defparameter *ata1* (dev.storage.ata:make-ata))

(defun ide-chan (ch) (declare (type u32 ch)) (if (= ch 0) *ata0* *ata1*))

(defun wide-reserve ()
  "the wide space reserved, once and first: the DRAM rows and their pages' versions below 2 GiB (params.lisp), the
   disks' overlays from 256 GiB to the last disk's end"
  (let ((top 0))
    (declare (type u32 top))
    (dotimes (k 4) (unless (= (aref *opt-hd* k) +no-arg+) (setq top (+ k 1))))
    (host-wmem-reserve (max 32 (+ +overlay-span-bits+ (integer-length (+ top 1))))))
  nil)

(defun ide-open-disk (k)
  "disk K (--hda 0) on its channel and unit, over its write overlay"
  (declare (type u32 k))
  (let* ((c (ide-chan (ash k -1))) (u (logand k 1)) (p (stage-alloc 4096)) (letter (+ p 4000))
         (n (host-arg (aref *opt-hd* k) p 4000)))
    (declare (type u32 u p letter) (type (signed-byte 32) n))
    (mem-write 8 letter (+ 97 k))
    (if (or (<= n 0) (= (dev.storage.ata:ata-set-disk c u p (wrap 32 n)) 0))
        (say 0 "xpsh266: --hd" (text letter 1) "'s image " (text p (max n 0)) " cannot be opened: no disk there")
        (progn
          (dev.storage.ata:ata-set-overlay c u (ash (+ k 1) +overlay-span-bits+))
          (dev.storage.ata:ata-store c u k p (wrap 32 n) (aref *opt-hd-rw* k))
          (say 1 "xpsh266: --hd" (text letter 1) " on IDE channel " (udec (ash k -1)) " unit " (udec u)))))
  nil)

(defun ide-open ()
  (dotimes (k 4) (unless (= (aref *opt-hd* k) +no-arg+) (ide-open-disk k)))
  (dev.storage.blk:blk-commit-check)
  (unless (= *opt-cdrom* +no-arg+)
    (let* ((p (stage-alloc 4096)) (n (host-arg *opt-cdrom* p 4096)))
      (declare (type u32 p) (type (signed-byte 32) n))
      (if (or (<= n 0) (= (dev.storage.ata:ata-set-drive *ata1* 0 p (wrap 32 n)) 0))
          (say 0 "xpsh266: the CD-ROM's image cannot be opened: the drive has no disc")
          (say 1 "xpsh266: the CD-ROM as the secondary channel's master"))))
  nil)

(defun ide-reset ()
  (when (= *ide-opened* 0)
    (setq *ide-opened* 1)
    (ide-open))
  (dev.storage.ata:ata-reset *ata0*)
  (dev.storage.ata:ata-reset *ata1*)
  (setq *ide-lines* 0)
  nil)

(defun ide-sync ()
  "the channels' INTRQs to ISA IRQ 14 and 15"
  (let ((l (logior (dev.storage.ata:ata-line *ata0*) (ash (dev.storage.ata:ata-line *ata1*) 1))))
    (declare (type u32 l))
    (unless (= l *ide-lines*)
      (unless (= (logand (logxor l *ide-lines*) 1) 0) (isa-line 14 (logand l 1)))
      (unless (= (logand (logxor l *ide-lines*) 2) 0) (isa-line 15 (ash l -1)))
      (setq *ide-lines* l)))
  nil)

(defun ide-reg (port)
  "PORT's channel (bits 7:4) and register offset (3:0) of dev.storage.ata, or #xFF when it is not an IDE port decoded now"
  (declare (type u32 port))
  (let ((ch (cond ((or (and (>= port #x1F0) (<= port #x1F7)) (= port #x3F6)) 0)
                  ((or (and (>= port #x170) (<= port #x177)) (= port #x376)) 1)
                  (t 2))))
    (declare (type u32 ch))
    (cond ((= ch 2) #xFF)
          ((not (ide-decode-p ch)) #xFF)
          ((>= port #x376) (logior (ash ch 4) 8))
          (t (logior (ash ch 4) (logand port 7))))))

(defun ide-port-read (r size)
  (declare (type u32 r size))
  (prog1 (dev.storage.ata:ata-read (ide-chan (ash r -4)) (logand r 15) size) (ide-sync)))

(defun ide-port-write (r size v)
  (declare (type u32 r size v))
  (when (= (logand r 15) 7)                 ; --log 3: each command, with the task file (registers 2-6 read no state)
    (let ((c (ide-chan (ash r -4))))
      (say 3 "xpsh266: ide " (udec (ash r -4)) " command " (hex v 2) " count " (hex (dev.storage.ata:ata-read c 2 1) 2)
           " lba " (hex (dev.storage.ata:ata-read c 5 1) 2) (hex (dev.storage.ata:ata-read c 4 1) 2)
           (hex (dev.storage.ata:ata-read c 3 1) 2) " device " (hex (dev.storage.ata:ata-read c 6 1) 2)
           " at " (hex (aref (i386-sel *cpu*) 1) 4) ":" (hex (i386-eip *cpu*) 4))))
  (dev.storage.ata:ata-write (ide-chan (ash r -4)) (logand r 15) size v)
  (ide-sync)
  nil)
