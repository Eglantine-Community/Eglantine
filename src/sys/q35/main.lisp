;;;; main.lisp - the Q35 machine as a program: the firmware loaded, the machine run, a frame each 1/60 s of its time.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The Q35's part of the emulator binary of XSPE_MACHINE=q35 (README.md);
;;;; the shared options, the run loop and save states are the run
;;;; interface's (src/run/machine.lisp). The firmware is --bios's image
;;;; (SeaBIOS's bios-256k.bin); the media are the shorthands' (--hda..--hdz,
;;;; --cdrom: sata.lisp), IMAGE, which may be left out, the CD-ROM's as
;;;; --cdrom. A frame is 1/60 s of the machine's time: the host's keyboard
;;;; and pointer read into the i8042, the std VGA's picture shown.

(defpackage :sys.q35.main
  (:use :cl :core :lib :isa.i386 :sys.q35 :run))

(in-package :sys.q35.main)

(declaim (type u32 sys.q35:*opt-bios* sys.q35:*opt-ovmf-code* sys.q35:*opt-ovmf-vars* sys.q35:*opt-mem* *frames*)
         (type u64 *next-frame*))
(defparameter sys.q35:*opt-bios* arg-none)
(defparameter sys.q35:*opt-ovmf-code* arg-none)
(defparameter sys.q35:*opt-ovmf-vars* arg-none)
(defparameter sys.q35:*opt-mem* 128)
(defparameter *frames* 0)
(defparameter *next-frame* 0)

(defconstant +frame-ticks+ (floor +cpu-hz+ 60))

(define-machine-options "IMAGE: a CD-ROM image (an ISO), as --cdrom; or none: the firmware boots with no medium"
  (:path "--bios" sys.q35:*opt-bios* "FILE" "the BIOS image (SeaBIOS's bios-256k.bin), at the top of 4 GiB and its last 128 KiB below 1 MiB")
  (:shorthand "--hda" sys.q35:*opt-hd* "FILE" "a hard disk's image, raw or Android sparse, read-only, its writes in its overlay IMAGE.xov that later runs load (docs/run.md, \"Disks\"): --hda..--hdf ICH9 AHCI ports 0-5, --hdg..--hdz more AHCIs at 00:04.0-00:07.0" :through "--hdz" :rw sys.q35:*opt-hd-rw*)
  (:shorthand "--cdrom" sys.q35:*opt-cdrom* "FILE" "the CD-ROM's image (an ISO): the ATAPI drive on AHCI port 2")
  (:shorthand "--vgabios" sys.q35:*opt-vgabios* "FILE" "the std VGA's option ROM (default: QEMU's vgabios-stdvga.bin in /usr/local/share/qemu, else /usr/share/qemu)")
  (:paths "--ovmf" (sys.q35:*opt-ovmf-code* sys.q35:*opt-ovmf-vars*) "CODE VARS"
          "OVMF's code (as --bios) and its variable store, a flash below it whose writes stay for the run")
  (:shorthand "-m" sys.q35:*opt-mem* "SIZE" "the RAM (default 128 MiB): below 4 GiB to 2816 MiB, else 2 GiB there and the rest from 4 GiB, as QEMU's q35" :mib (16 129024))
  (:device "-device" "DRIVER[,PROP=VALUE]..." "an ISA card on the LPC's ISA side (isa.lisp); given again, its new values"
   (("sb16" sys.q35:*opt-sb16* "a Sound Blaster 16: DSP 4.05, the CT1745 mixer, an OPL3, an MPU-401 UART"
     (("iobase" sys.q35:*opt-sb-iobase* "its base (default 0x220)" :one-of (#x220 #x240 #x260 #x280))
      ("irq" sys.q35:*opt-sb-irq* "its IRQ (default 5)" :one-of (2 5 7 10))
      ("dma" sys.q35:*opt-sb-dma* "its 8-bit DMA channel (default 1)" :one-of (0 1 3))
      ("dma16" sys.q35:*opt-sb-dma16* "its 16-bit DMA channel (default 5)" :one-of (5 6 7))
      ("mpu" sys.q35:*opt-sb-mpu* "its MPU-401's base (default 0x330)" :one-of (#x300 #x330))))
    ("sbpro2" sys.q35:*opt-sbpro2* "a Sound Blaster Pro 2: DSP 3.02, the CT1345 mixer, an OPL3"
     (("iobase" sys.q35:*opt-sb-iobase* "its base (default 0x220)" :one-of (#x220 #x240))
      ("irq" sys.q35:*opt-sb-irq* "its IRQ (default 5)" :one-of (2 5 7 10))
      ("dma" sys.q35:*opt-sb-dma* "its DMA channel (default 1)" :one-of (0 1 3))))
    ("sbpro" sys.q35:*opt-sbpro* "a Sound Blaster Pro: DSP 3.00, the CT1345 mixer, its left OPL2"
     (("iobase" sys.q35:*opt-sb-iobase* "its base (default 0x220)" :one-of (#x220 #x240))
      ("irq" sys.q35:*opt-sb-irq* "its IRQ (default 5)" :one-of (2 5 7 10))
      ("dma" sys.q35:*opt-sb-dma* "its DMA channel (default 1)" :one-of (0 1 3))))
    ("sb2" sys.q35:*opt-sb2* "a Sound Blaster 2.0: DSP 2.01, an OPL2"
     (("iobase" sys.q35:*opt-sb-iobase* "its base (default 0x220)" :one-of (#x220 #x240))
      ("irq" sys.q35:*opt-sb-irq* "its IRQ (default 5)" :one-of (2 3 5 7))
      ("dma" sys.q35:*opt-sb-dma* "its DMA channel (default 1)" :one-of (0 1 3))))
    ("sb1" sys.q35:*opt-sb1* "a Sound Blaster 1.x: DSP 1.05, an OPL2"
     (("iobase" sys.q35:*opt-sb-iobase* "its base (default 0x220)" :one-of (#x210 #x220 #x230 #x240 #x250 #x260))
      ("irq" sys.q35:*opt-sb-irq* "its IRQ (default 5)" :one-of (2 3 5 7))
      ("dma" sys.q35:*opt-sb-dma* "its DMA channel (default 1)" :one-of (1))))
    ("gus" sys.q35:*opt-gus* "a Gravis UltraSound: the GF1's 32 voices over its DRAM"
     (("iobase" sys.q35:*opt-gus-iobase* "its base (default 0x240)" :one-of (#x210 #x220 #x230 #x240 #x250 #x260))
      ("irq" sys.q35:*opt-gus-irq* "its IRQ (default 11)" :one-of (2 3 5 7 11 12 15))
      ("dma" sys.q35:*opt-gus-dma* "its DMA channel (default 1)" :one-of (1 3 5 6 7))
      ("ram" sys.q35:*opt-gus-ram* "its DRAM in KiB (default 1024)" :one-of (256 512 768 1024))))
    ("adlib" sys.q35:*opt-adlib* "an AdLib: a YM3812 (OPL2)"
     (("iobase" sys.q35:*opt-adlib-iobase* "its base (default 0x388)" :one-of (#x388)))))))

(defun machine-image-optional-p () t)

(defun machine-options-check ()
  (cond ((and (/= sys.q35:*opt-ovmf-code* arg-none) (/= sys.q35:*opt-bios* arg-none))
         (option-error (host-write-string "--bios and --ovmf both name the firmware: give one"))
         -1)
        ((and (/= *opt-image* arg-none) (/= sys.q35:*opt-cdrom* arg-none))
         (option-error (host-write-string "IMAGE and --cdrom both name the CD-ROM's image: give one"))
         -1)
        (t
         ;; IMAGE is the CD-ROM's, as --cdrom
         (when (/= *opt-image* arg-none) (setq sys.q35:*opt-cdrom* *opt-image*))
         (cond ((sys.q35::sata-port2-clash-p)
                (option-error (host-write-string "--hdc and --cdrom (or IMAGE) are both AHCI port 2, QEMU's drive index 2: give one"))
                -1)
               ((and (= sys.q35:*opt-bios* arg-none) (= sys.q35:*opt-ovmf-code* arg-none))
                (option-error (host-write-string "no firmware: give --bios FILE (SeaBIOS's bios-256k.bin; QEMU installs one in share/qemu) or --ovmf CODE VARS"))
                -1)
               (t 0)))))

;; the frame clock is the run loop's (this package): in the state, or a loaded state waits until the frame it was
;; saved at, its clock still the run's
(define-state :packages (:sys.q35) :variables (*frames* *next-frame*))

(defun apply-options () (setq *fmt-verbose* (min *opt-log* 3)))

(defun machine-size ()
  "the std VGA's mode, 640 x 480 before it has one"
  (let ((s (sys.q35::q35-picture-size))) (if (= s 0) (+ 640 (* 65536 480)) s)))
(defun machine-open () (present:present-video-mode 640 480 4 3) 0)
(define-machine-counters :frames *frames* :insns *insns* :clock (floor *ticks* (floor +cpu-hz+ 1000000))
                         :loaded ((apply-options) (isa.i386:i386-cache-flush)))
(defun machine-peek (address) (declare (type u32 address)) (q35-phys-read address 4))

(defmacro say-image (kind &rest items)
  "ITEMS said after the name of image KIND (0 the BIOS image, 1 OVMF's code, 2 OVMF's variable store)"
  `(cond ((= ,kind 0) (say 0 "q35: the BIOS image" ,@items))
         ((= ,kind 1) (say 0 "q35: OVMF's code" ,@items))
         (t (say 0 "q35: OVMF's variable store" ,@items))))

(defun load-image (arg kind)
  "the image ARG names into the staging area -> its address, its size in the high 32 bits; 0 when it cannot be
   opened or is not a multiple of 4 KiB from 64 KiB to 4 MiB (said)"
  (declare (type u32 arg) (type u8 kind))
  (let* ((p (stage-alloc 4096)) (n (host-arg arg p 4096)) (h (if (<= n 0) -1 (host-file-open p (wrap 32 n)))))
    (declare (type (signed-byte 64) n) (type (signed-byte 32) h))
    (when (< h 0)
      (say-image kind " cannot be opened")
      (return-from load-image 0))
    (let ((size (host-file-size h)))
      (declare (type (signed-byte 64) size))
      (when (or (< size #x10000) (> size +bios-max+) (/= (logand size #xFFF) 0))
        (say-image kind " is " (dec size) " bytes: a multiple of 4 KiB from 64 KiB to 4 MiB is taken")
        (host-file-close h)
        (return-from load-image 0))
      (let ((ea (stage-alloc (wrap 32 size))))
        (declare (type u32 ea))
        (host-file-read h 0 ea (wrap 32 size))
        (host-file-close h)
        (logior ea (ash size 32))))))

(defun load-bios ()
  "the firmware into the staging area: --bios's image, or --ovmf's code at its place and its variable store as
   a flash below -> 0, or an error (said)"
  (let ((ovmf (/= sys.q35:*opt-ovmf-code* arg-none)))
    (let ((c (load-image (if ovmf sys.q35:*opt-ovmf-code* sys.q35:*opt-bios*) (if ovmf 1 0))))
      (declare (type u64 c))
      (when (= c 0) (return-from load-bios fmt-e-io))
      (setq *bios-ea* (wrap 32 c) *bios-size* (ash c -32)))
    (when ovmf
      (let ((v (load-image sys.q35:*opt-ovmf-vars* 2)))
        (declare (type u64 v))
        (when (= v 0) (return-from load-bios fmt-e-io))
        (dev.storage.pflash:pflash-attach sys.q35::*vars* (wrap 32 v) (ash v -32) 0)
        (setq sys.q35::*vars-base* (- #x100000000 *bios-size* (ash v -32)))
        (say 1 "q35: OVMF variable store " (udec (floor (ash v -32) 1024)) " KiB at " (hex sys.q35::*vars-base* 8)))))
  (if (/= sys.q35:*opt-ovmf-code* arg-none)
      (say 1 "q35: OVMF code " (udec (floor *bios-size* 1024)) " KiB at " (hex (- #x100000000 *bios-size*) 8))
      (say 1 "q35: BIOS " (udec (floor *bios-size* 1024)) " KiB at " (hex (- #x100000000 *bios-size*) 8)))
  0)

(defun machine-boot ()
  (apply-options)
  (stage-reset)
  (sys.q35::wide-reserve)
  (ram-split sys.q35:*opt-mem*)
  ;; an IMAGE named and not there: the run does not boot (as every machine's), before the firmware is read
  (unless (= *opt-image* arg-none)
    (let* ((p (stage-alloc 4096)) (n (host-arg *opt-image* p 4096)))
      (declare (type u32 p) (type (signed-byte 32) n))
      (let ((h (if (<= n 0) -1 (host-file-open p (wrap 32 n)))))
        (declare (type (signed-byte 32) h))
        (when (< h 0) (return-from machine-boot -1))
        (host-file-close h))))
  (let ((r (load-bios)))
    (declare (type (signed-byte 32) r))
    (unless (= r 0) (return-from machine-boot r)))
  (sys.q35::fwcfg-items)
  (sys.q35::acpi-items)
  (sys.q35::say-devices)
  (q35-reset)
  (setq *frames* 0 *next-frame* +frame-ticks+ *ticks* 0 *insns* 0)
  (say 1 "q35: " (udec sys.q35:*opt-mem*) " MiB of RAM, to " (hex *ram-top* 8) " and from 4 GiB to " (hex *ram-high* 10)
       "; the CPU at " (hex (i386-eip *cpu*) 8))
  0)

(defun machine-run (until)
  "the machine to the next frame (1/60 s of its time)"
  (declare (type u64 until) (ignorable until))
  (let ((r (cpu-run *next-frame*)))
    (when (= r +cpu-go+)
      (setq *frames* (+ *frames* 1) *next-frame* (+ *next-frame* +frame-ticks+))
      ;; the host's keyboard and pointer into the i8042
      (sys.q35::i8042-frame))
    ;; the std VGA's picture out, also when the CPU stopped within the frame
    (sys.q35::q35-show)
    (cond ((= r +cpu-go+) +run-go+)
          ((= r +cpu-off+) +run-exit+)
          (t +run-fault+))))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*) " eip " (hex (i386-eip *cpu*) 8)))

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (when (>= *fmt-verbose* 2) (say-cpu))
  (say 1 "run: POST code " (hex sys.q35::*post* 2) ", exceptions " (udec (+ *i386-exceptions* isa.i386::*lm-exceptions*)) ", interrupts " (udec sys.q35::*intrs*) " (HPET " (udec sys.q35::*hpet-fires*) ")" ", resets "
       (udec sys.q35::*resets*) ", unassigned accesses " (udec sys.q35::*unassigned*)
       ", debugcon bytes " (udec sys.q35::*debugcon*) ", serial bytes " (udec (dev.io.uart:uart-chars sys.q35::*uart*)))
  (say 0 "run: instructions " (udec *insns*) ", frames " (udec *frames*) ", virtual "
       (udec (floor *ticks* (floor +cpu-hz+ 1000))) " ms, real " (udec (floor real-us 1000)) " ms"))

(define-machine-entry)
