;;;; main.lisp - the XPS H266 as a program: the firmware loaded, the machine run, a frame each 1/60 s of its time.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The XPS H266's part of the binary of XSPE_MACHINE=xpsh266 (README.md);
;;;; the shared options, the run loop and save states are the run
;;;; interface's (src/run/machine.lisp). The firmware is --bios's image, the
;;;; flash's contents: the whole 256 KiB, or an update of fewer bytes (Dell's
;;;; A03 is 232 KiB) with its records put in the flash's order (cpu.lisp,
;;;; "The update's order"), the rest erased (FFh). The media are the shorthands'
;;;; (ide.lisp); IMAGE, which may be left out, is --hda's. -m chooses the
;;;; SIMMs from the board's table (mem.lisp). A frame: the host's keyboard
;;;; and pointer read into the i8042, the VGA's picture shown.

(defpackage :sys.xpsh266.main
  (:use :cl :core :lib :isa.i386 :sys.xpsh266 :run))

(in-package :sys.xpsh266.main)

(declaim (type u32 sys.xpsh266:*opt-bios* *frames*) (type u64 *next-frame*))
(defparameter sys.xpsh266:*opt-bios* arg-none)
(defparameter *frames* 0)
(defparameter *next-frame* 0)

(defconstant +frame-ticks+ (floor +cpu-hz+ 60))

(define-machine-options "IMAGE: a hard disk's image, as --hda; or none: the firmware runs with no medium"
  (:path "--bios" sys.xpsh266:*opt-bios* "FILE" "the flash's contents (Dell's BIOS: the whole 256 KiB, or the update's 232 KiB)")
  (:shorthand "--hda" sys.xpsh266:*opt-hd* "FILE" "a hard disk's image, read-only, its writes in its overlay IMAGE.xov that later runs load (docs/run.md, \"Disks\"): --hda, --hdb the primary IDE channel's master and slave, --hdc, --hdd the secondary's" :through "--hdd" :rw sys.xpsh266:*opt-hd-rw*)
  (:shorthand "--cdrom" sys.xpsh266:*opt-cdrom* "FILE" "the CD-ROM's image (an ISO): an ATAPI drive, the secondary channel's master")
  (:shorthand "--vgabios" sys.xpsh266:*opt-vgabios* "FILE" "the VGA card's option ROM (default: QEMU's vgabios-stdvga.bin in /usr/local/share/qemu, else /usr/share/qemu)")
  (:shorthand "-m" sys.xpsh266:*opt-mem* "SIZE" "the DRAM (default 64 MiB), one of the board's: 8, 16, 24, 32, 40, 48, 64, 72, 80, 96, 128 MiB" :mib (8 128)
   :banks (:simms 2 :bits 32 :table sys.xpsh266::+simm-table+)))

(defun machine-image-optional-p () t)

(defun machine-options-check ()
  (when (/= *opt-image* arg-none)
    (when (/= (aref sys.xpsh266::*opt-hd* 0) arg-none)
      (option-error (host-write-string "IMAGE and --hda both name the primary master's image: give one"))
      (return-from machine-options-check -1))
    (setf (aref sys.xpsh266::*opt-hd* 0) *opt-image*))
  (cond ((and (/= (aref sys.xpsh266::*opt-hd* 2) arg-none) (/= sys.xpsh266:*opt-cdrom* arg-none))
         (option-error (host-write-string "--hdc and --cdrom are both the secondary channel's master: give one"))
         -1)
        ((not (sys.xpsh266::mem-size-p sys.xpsh266:*opt-mem*))
         (option-error (host-write-string "-m: the board takes 8, 16, 24, 32, 40, 48, 64, 72, 80, 96 or 128 MiB"))
         -1)
        ((= sys.xpsh266:*opt-bios* arg-none)
         (option-error (host-write-string "no firmware: give --bios FILE (the flash's contents: Dell's BIOS for the XPS H266)"))
         -1)
        (t 0)))

;; the frame clock is the run loop's (this package): in the state, or a loaded state waits until the frame it was
;; saved at, its clock still the run's
(define-state :packages (:sys.xpsh266) :variables (*frames* *next-frame*))

(defun apply-options () (setq *fmt-verbose* (min *opt-log* 3)))

(defun machine-size ()
  (let ((s (sys.xpsh266::picture-size))) (if (= s 0) (+ 640 (* 65536 480)) s)))
(defun machine-open () (present:present-video-mode 640 480 4 3) 0)
(define-machine-counters :frames *frames* :insns *insns* :clock (floor *ticks* (floor +cpu-hz+ 1000000))
                         :loaded ((apply-options) (isa.i386:i386-cache-flush)))
(defun machine-peek (address) (declare (type u32 address)) (phys-read address 4))

(defun load-bios ()
  "--bios's image into the flash (the staging area): its first bytes, the rest erased -> 0, or an error (said)"
  (let* ((p (stage-alloc 4096)) (n (host-arg sys.xpsh266:*opt-bios* p 4096))
         (h (if (<= n 0) -1 (host-file-open p (wrap 32 n)))))
    (declare (type (signed-byte 64) n) (type (signed-byte 32) h))
    (when (< h 0)
      (say 0 "xpsh266: the BIOS image cannot be opened")
      (return-from load-bios fmt-e-io))
    (let ((size (host-file-size h)) (ea (stage-alloc sys.xpsh266::+flash-bytes+)))
      (declare (type (signed-byte 64) size) (type u32 ea))
      (unless (or (= size #x3A000) (= size sys.xpsh266::+flash-bytes+))
        (say 0 "xpsh266: the BIOS image is " (dec size) " bytes: the flash's 256 KiB, or an update of 232 KiB, is taken")
        (host-file-close h)
        (return-from load-bios fmt-e-io))
      (dotimes (k sys.xpsh266::+flash-bytes+) (mem-write 8 (+ ea k) #xFF))
      (if (= size #x3A000)
          (progn
            ;; the update's records to the flash at 10000h, 0, 30000h, 20000h (cpu.lisp, "The update's order")
            (host-file-read h 0 (+ ea #x10000) #x10000)
            (host-file-read h #x10000 ea #x10000)
            (host-file-read h #x20000 (+ ea #x30000) #x10000)
            (host-file-read h #x30000 (+ ea #x20000) #xA000)
            (say 1 "xpsh266: the flash from the 232 KiB update, its records in the flash's order"))
          (progn
            (host-file-read h 0 ea (wrap 32 size))
            (say 1 "xpsh266: the flash from a " (udec (floor size 1024)) " KiB image")))
      (host-file-close h)
      (dev.storage.pflash:pflash-attach sys.xpsh266::*flash* ea sys.xpsh266::+flash-bytes+ 0)))
  0)

(defun machine-boot ()
  (apply-options)
  (stage-reset)
  (sys.xpsh266::wide-reserve)
  (sys.xpsh266::simms-fill sys.xpsh266:*opt-mem*)
  (let ((r (load-bios)))
    (declare (type (signed-byte 32) r))
    (unless (= r 0) (return-from machine-boot r)))
  (board-reset)
  (setq *frames* 0 *next-frame* +frame-ticks+ *ticks* 0 *insns* 0)
  (say 1 "xpsh266: " (udec sys.xpsh266:*opt-mem*) " MiB of EDO DRAM; the CPU at " (hex (aref (i386-sel *cpu*) 1) 4) ":"
       (hex (i386-eip *cpu*) 8))
  0)

(defun machine-run (until)
  "the machine to the next frame (1/60 s of its time)"
  (declare (type u64 until) (ignorable until))
  (let ((r (cpu-run *next-frame*)))
    (when (= r +cpu-go+)
      (setq *frames* (+ *frames* 1) *next-frame* (+ *next-frame* +frame-ticks+))
      (dev.input.ps2:kbc-host-keys sys.xpsh266::*kbc*)
      (sys.xpsh266::i8042-sync))
    (sys.xpsh266::xpsh-show)
    (if (= r +cpu-go+) +run-go+ +run-fault+)))

(defun machine-status ()
  "the control mode's status: its line, then the CPU's registers, CS:EIP with its base among them (cpu.lisp's)"
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*) " eip " (hex (i386-eip *cpu*) 8))
  (sys.xpsh266::say-cpu))

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (when (>= *fmt-verbose* 2) (say-cpu) (sys.xpsh266::say-posts))
  (say 1 "run: POST code " (hex sys.xpsh266::*post* 2) " (" (udec sys.xpsh266::*posts*) " written), exceptions "
       (udec *i386-exceptions*) ", interrupts " (udec sys.xpsh266::*intrs*) ", SMIs " (udec sys.xpsh266::*smis*)
       ", resets " (udec sys.xpsh266::*resets*) ", INITs " (udec sys.xpsh266::*inits*)
       ", unassigned ports " (udec sys.xpsh266::*unassigned*) ", memory " (udec sys.xpsh266::*mem-unassigned*)
       ", microcode updates " (udec isa.i386::*i386-ucode-trigs*))
  (say 0 "run: instructions " (udec *insns*) ", frames " (udec *frames*) ", virtual "
       (udec (floor *ticks* (floor +cpu-hz+ 1000))) " ms, real " (udec (floor real-us 1000)) " ms"))

(define-machine-entry)
