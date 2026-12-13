;;;; board.lisp - the XPS H266's decode: the physical map, the I/O ports, PCI configuration, the timers, the reset.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The host bus to the 82441FX ([440FX] 4.1, 4.3): a memory access goes to
;;;; the DRAM (mem.lisp's map) or to PCI; on PCI the card's BARs and ROM
;;;; answer, else the PIIX3 takes it subtractively to ISA, where the flash
;;;; answers its ranges. The local APIC (src/dev/irq/lapic, IA32_APIC_BASE's
;;;; window) is the CPU's own and answers before the bus. A memory access
;;;; nothing answers reads all ones.
;;;;
;;;; I/O: CONFADD (CF8h, 32 bits) and CONFDATA (CFCh-CFFh): configuration
;;;; mechanism #1 ([440FX] 3.1), bus 0 only: 00:00.0 the 82441FX, 00:07.0-2
;;;; the PIIX3, 00:0D.0 the VGA card. Then the card's ports, the IDE
;;;; channels, the PIIX3's own registers and the ISA devices (legacy.lisp).
;;;; A port nothing answers reads all ones: each such port is said once
;;;; (--log 2) and counted, so the BIOS's accesses to what is not described
;;;; (the Super I/O, the audio chip) show.
;;;;
;;;; PCI interrupts: the card has no INTx; the USB function's INTD# is not
;;;; raised. PIRQA-D (legacy.lisp's PIC-UPDATE) are kept for the cards a
;;;; later description adds.

(in-package :sys.xpsh266)

(declaim (type u32 *cf8* *unassigned* *mem-unassigned*)
         (type (simple-array u8 (8192)) *port-seen*))
(defparameter *cf8* 0)
(defparameter *unassigned* 0)           ; port accesses nothing answered
(defparameter *mem-unassigned* 0)       ; memory accesses nothing answered
(defparameter *port-seen* (make-array 8192 :element-type 'u8 :initial-element 0))   ; a bit a port: said once

(defun port-unassigned (port write v)
  "a port nothing answers: counted, said the first time (--log 2)"
  (declare (type u32 port write v))
  (setq *unassigned* (+ *unassigned* 1))
  (when (<= *unassigned* 4096)
    (if (= write 1)
        (say 3 "xpsh266: out " (hex port 4) " " (hex v 2) " at " (hex (aref (i386-sel *cpu*) 1) 4) ":" (hex (i386-eip *cpu*) 4))
        (say 3 "xpsh266: in " (hex port 4) " at " (hex (aref (i386-sel *cpu*) 1) 4) ":" (hex (i386-eip *cpu*) 4))))
  (let ((i (ash port -3)) (b (ash 1 (logand port 7))))
    (declare (type u32 i b))
    (when (= (logand (aref *port-seen* i) b) 0)
      (setf (aref *port-seen* i) (logior (aref *port-seen* i) b))
      (if (= write 1)
          (say 2 "xpsh266: port " (hex port 4) " written " (hex v 2) ": no device")
          (say 2 "xpsh266: port " (hex port 4) " read: no device"))))
  nil)

(defun mem-unassigned (pa write)
  (declare (type u64 pa) (type u32 write))
  (setq *mem-unassigned* (+ *mem-unassigned* 1))
  (when (<= *mem-unassigned* 32)
    (if (= write 1)
        (say 2 "xpsh266: memory write at " (hex pa 8) ": no device")
        (say 2 "xpsh266: memory read at " (hex pa 8) ": no device")))
  nil)

(defun all-ones (size) (declare (type u32 size)) (ldb (byte (* 8 size) 0) #xFFFFFFFF))

;;; ---- the local APIC ------------------------------------------------------------------------------

(declaim (type lapic *lapic*))
(defparameter *lapic* (make-lapic))

(defun lapic-at-p (pa)
  "PA is in the local APIC's window: IA32_APIC_BASE's, while its global enable (bit 11) is set"
  (declare (type u64 pa))
  (let ((b (i386-apicbase *cpu*)))
    (declare (type u64 b))
    (and (logbitp 11 b) (>= pa (logand b #xFFFFF000)) (< pa (+ (logand b #xFFFFF000) #x1000)))))

(defun lapicw-read (pa size)
  (declare (type u64 pa) (type u32 size))
  (lapic-advance *lapic* *ticks*)
  (ldb (byte (* 8 size) (* 8 (logand pa 3))) (lapic-read *lapic* (wrap 32 (logand pa #xFFC)))))

(defun lapicw-write (pa size v)
  (declare (type u64 pa) (type u32 size v) (ignorable size))
  (lapic-advance *lapic* *ticks*)
  (when (= (logand pa 3) 0) (lapic-write *lapic* (wrap 32 (logand pa #xFFC)) v))
  (lapic-take-eoi *lapic*)
  nil)

;;; ---- memory --------------------------------------------------------------------------------------

(defun pci-read (a size)
  "a memory read the 82441FX sends to PCI: the card, else the PIIX3 to ISA (the flash)"
  (declare (type u32 a size))
  (cond ((and (>= a #xA0000) (< a #xC0000)) (vgacard-window-read (- a #xA0000) size))
        ((vgacard-mem-p a) (vgacard-mem-read a size))
        ((vgacard-rom-p a) (vgacard-rom-read a size))
        ((flash-at-p a) (flash-read a size))
        (t (mem-unassigned a 0) (all-ones size))))

(defun pci-write (a size v)
  (declare (type u32 a size v))
  (cond ((and (>= a #xA0000) (< a #xC0000)) (vgacard-window-write (- a #xA0000) size v))
        ((vgacard-mem-p a) (vgacard-mem-write a size v))
        ((vgacard-rom-p a) nil)
        ((flash-at-p a) (flash-write a size v))
        (t (mem-unassigned a 1)))
  nil)

(defun dram-at-p (a)
  "A goes to the DRAM: below DRB7's top, not in the FDHC hole, and in A0000h-FFFFFh only by SMRAM and PAM"
  (declare (type u32 a))
  (cond ((>= a *dram-top*) nil)
        ((dram-hole-p a) nil)
        ((< a #xA0000) t)
        ((< a #xC0000) (smram-dram-p 0))
        ((< a #x100000) nil)
        (t t)))

(defun phys-read (pa size)
  "SIZE bytes (1, 2, 4) at physical PA, little-endian, through the whole map"
  (declare (type u64 pa) (type u32 size))
  (let ((a (wrap 32 (logand pa *a20-mask*))))
    (declare (type u32 a))
    (cond ((lapic-at-p a) (lapicw-read a size))
          ((and (>= a #xC0000) (< a #x100000))
           (if (logbitp 0 (aref *pam* (pam-segment a))) (dram-read a size) (pci-read a size)))
          ((dram-at-p a) (dram-read a size))
          (t (pci-read a size)))))

(defun phys-write (pa size v)
  (declare (type u64 pa) (type u32 size v))
  (let ((a (wrap 32 (logand pa *a20-mask*))))
    (declare (type u32 a))
    (cond ((lapic-at-p a) (lapicw-write a size v))
          ((and (>= a #xC0000) (< a #x100000))
           (if (logbitp 1 (aref *pam* (pam-segment a))) (dram-write a size v) (pci-write a size v)))
          ((dram-at-p a) (dram-write a size v))
          (t (pci-write a size v))))
  nil)

(defun code-page (pa)
  "the version of the page at physical PA for the decode cache: a DRAM page's own count with the map's, else the
   page's number with the map's"
  (declare (type u64 pa))
  (let* ((a (wrap 32 (logand pa *a20-mask*)))
         (dram (if (and (>= a #xC0000) (< a #x100000))
                   (logbitp 0 (aref *pam* (pam-segment a)))
                   (dram-at-p a)))
         (w (if dram (dram-cell a (dram-row a)) +no-cell+)))
    (declare (type u32 a) (type u64 w))
    (if (= w +no-cell+)
        (logior (ash (ash a -12) 39) (ash (logand *code-gen* #x7FFFF) 20))
        (logior (ash 1 63) (ash (ash w -12) 39) (ash (logand *code-gen* #x7FFFF) 20)
                (logand (code-version w) #xFFFFF)))))

;;; ---- PCI configuration ----------------------------------------------------------------------------

(defun cfg-read (devfn reg)
  "the configuration dword REG of bus 0's function DEVFN; all ones with no function"
  (declare (type u32 devfn reg))
  (case devfn
    (0 (pmc-cfg-read reg))
    (56 (isab-cfg-read reg))
    (57 (ide-cfg-read reg))
    (58 (usb-cfg-read reg))
    (104 (dev.video.vga:vga-cfg-read *vga* reg))
    (otherwise #xFFFFFFFF)))

(declaim (type u32 *cfg-writes*))
(defparameter *cfg-writes* 0)

(defun cfg-write (devfn reg v mask)
  (declare (type u32 devfn reg v mask))
  (setq *cfg-writes* (+ *cfg-writes* 1))
  (when (<= *cfg-writes* 1024)
    (say 3 "xpsh266: cfg " (hex devfn 2) ":" (hex reg 2) " " (hex v 8) " mask " (hex mask 8)))
  (case devfn
    (0 (pmc-cfg-write reg v mask))
    (56 (isab-cfg-write reg v mask) (pic-update))
    (57 (ide-cfg-write reg v mask))
    (58 (usb-cfg-write reg v mask))
    (104 (dev.video.vga:vga-cfg-write *vga* reg v mask) (map-changed))
    (otherwise nil))
  nil)

(defun cf8-target ()
  "CONFADD's device and function (bits 15:8) and register (7:2), or #xFFFFFFFF when not enabled or not bus 0"
  (if (and (logbitp 31 *cf8*) (= (ldb (byte 8 16) *cf8*) 0)) (logand *cf8* #xFFFC) #xFFFFFFFF))

;;; ---- I/O ----------------------------------------------------------------------------------------

(defun port-read (port size)
  "SIZE bytes (1, 2, 4) at I/O port PORT"
  (declare (type u32 port size))
  (cond ((and (= port #xCF8) (= size 4)) *cf8*)
        ((and (>= port #xCFC) (<= port #xCFF))
         (let ((tg (cf8-target)))
           (declare (type u32 tg))
           (if (= tg #xFFFFFFFF)
               (all-ones size)
               (ldb (byte (* 8 size) (* 8 (logand port 3))) (cfg-read (ash tg -8) (logand tg #xFC))))))
        ((vgacard-port-p port) (dev.video.vga:vga-port-read *vga* port size))
        ((/= (ide-reg port) #xFF) (ide-port-read (ide-reg port) size))
        ((sio-p port)
         (let ((v 0))
           (declare (type u32 v))
           (dotimes (k size) (setq v (logior v (ash (sio-read8 (+ port k)) (* 8 k)))))
           v))
        ((legacy-p port)
         (let ((v 0))
           (declare (type u32 v))
           (dotimes (k size) (setq v (logior v (ash (legacy-read8 (+ port k)) (* 8 k)))))
           v))
        (t (port-unassigned port 0 0) (all-ones size))))

(defun port-write (port size v)
  (declare (type u32 port size v))
  (cond ((and (= port #xCF8) (= size 4)) (setq *cf8* (logand v #x80FFFFFC)))
        ((and (>= port #xCFC) (<= port #xCFF))
         (let ((tg (cf8-target)))
           (declare (type u32 tg))
           (unless (= tg #xFFFFFFFF)
             (cfg-write (ash tg -8) (logand tg #xFC) (wrap 32 (ash v (* 8 (logand port 3)))) (dev-lane-mask port size)))))
        ((vgacard-port-p port) (dev.video.vga:vga-port-write *vga* port size v))
        ((/= (ide-reg port) #xFF) (ide-port-write (ide-reg port) size v))
        ((sio-p port) (dotimes (k size) (sio-write8 (+ port k) (ldb (byte 8 (* 8 k)) v))))
        ((legacy-p port) (dotimes (k size) (legacy-write8 (+ port k) (ldb (byte 8 (* 8 k)) v))))
        (t (port-unassigned port 1 v)))
  nil)

;;; ---- the timers ----------------------------------------------------------------------------------

(defun timers-sync ()
  "every timer brought to *TICKS*: the interrupts they raised since"
  (when (> (i8254-edges *pit* 0 (pit-now)) 0) (pulse 0))
  (rtc-advance *rtc* (rtc-now))
  (isa-line 8 (rtc-line *rtc*))
  (lapic-advance *lapic* *ticks*)
  nil)

(defun ticks-of (n hz)
  "N ticks of a HZ clock in CPU ticks, at least 1"
  (declare (type u64 n hz))
  (max 1 (ceiling (* n +cpu-hz+) hz)))

(defun next-event ()
  "CPU ticks from *TICKS* to the next timer event (at most +SLICE+)"
  (let ((n +slice+))
    (declare (type u64 n))
    (let ((p (i8254-next-edge *pit* 0 (pit-now))))
      (declare (type u64 p))
      (when (< p #xFFFFFFFF) (setq n (min n (ticks-of p +i8254-hz+)))))
    (let ((r (rtc-next-event *rtc*)))
      (declare (type u64 r))
      (when (< r #xFFFFFFFF) (setq n (min n (ticks-of r +rtc-hz+)))))
    (min n (max 1 (lapic-next-event *lapic*)))))

;;; ---- the reset ------------------------------------------------------------------------------------

(defun board-reset ()
  "the machine at power-on, or after a hard reset: the map, the chipset, the devices, the CPU. The DRAM's and the
   CMOS's contents stay"
  (mem-reset)
  (pmc-reset)
  (piix3-reset)
  (legacy-reset)
  (sio-reset)
  (ide-reset)
  (vgacard-reset)
  (lapic-reset *lapic* 0)
  (setq *cf8* 0 *reset-req* 0)
  (i386-reset *cpu*)
  (setf (i386-apicbase *cpu*) #xFEE00900)
  nil)

(defun cpu-init ()
  "INIT# (a soft reset: CF9h, TRC, port 92h, the i8042): the CPU only, its MSRs' MTRRs kept ([SDM3] 9.1, table 9-1)
   *(unverified: the run resets the CPU whole, the MTRRs too)*"
  (i386-reset *cpu*)
  (setf (i386-apicbase *cpu*) #xFEE00900)
  (lapic-reset *lapic* 0)
  nil)
