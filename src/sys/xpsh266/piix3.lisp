;;;; piix3.lisp - the 82371SB PIIX3's PCI functions: the ISA bridge (00:07.0), IDE (00:07.1), USB (00:07.2).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [PIIX3] Tables 2-4 and 2.2-2.4; the revisions are the B-0 stepping's
;;;; ([PIIX3UPD] documentation change 1: 01h, 00h, 01h). The device number 7
;;;; is *this description's choice (unverified: the board's IDSEL wiring)*.
;;;;
;;;; Function 0, the PCI-to-ISA bridge (VID 8086h, DID 7000h, class 060100h,
;;;; a multi-function header 80h):
;;;;   4Ch IORT (4Dh)       4Eh XBCS (0003h; mem.lisp's *XBCS*: the RTC and
;;;;   60h-63h PIRQRC A-D        the i8042 chip selects, the BIOS decode and
;;;;        (80h: bit 7          its write protect, the IRQ12 mouse function)
;;;;        disables, 3:0 the   69h TOM (02h)   6Ah MSTAT   70h MBIRQ0 (80h)
;;;;        IRQ, board.lisp)    76h-77h MBDMA (0Ch)   78h PCSC (0002h)
;;;;   80h APICBASE   82h DLC   A0h SMICNTL (08h)   A2h SMIEN   A4h SEE
;;;;   A8h FTMR   AAh SMIREQ   ACh CTLTMR   AEh CTHTMR
;;;; An APMC write (B2h, legacy.lisp) sets SMIREQ's APM bit (7) and, with
;;;; SMIEN bit 7 and the SMI# gate (SMICNTL bit 0), asserts SMI#. The other
;;;; SMI sources (the Fast Off timer, IRQs, EXTSMI#) are kept as written:
;;;; none of their events is described *(a gap, said once when one is
;;;; enabled)*.
;;;;
;;;; Function 1, IDE (DID 7010h, class 010180h: legacy mode, bus master):
;;;; BMIBA (20h, 16 bytes of I/O), IDETIM (40h primary, 42h secondary: bit 15
;;;; decodes the channel's command block 1F0h/170h and control block
;;;; 3F4h/374h while PCICMD's I/O enable is on, [PIIX3] 3.5.1), SIDETIM
;;;; (44h). The bus master's registers are not described: BMIBA's range is
;;;; not decoded *(a gap: a driver that uses DMA is refused at its first
;;;; access)*.
;;;;
;;;; Function 2, USB (DID 7020h, class 0C0300h: UHCI): BASEADD (20h, 32
;;;; bytes of I/O), IL, INTRP (04h: INTD#), SBRNUM (10h), LEGSUP (C0h, 2000h).
;;;; The UHCI's registers are not described *(a gap: an access to BASEADD's
;;;; range reads all ones, said once)*.

(in-package :sys.xpsh266)

(declaim (type cfg8 *isab* *ide* *usb*) (type u32 *smi-pending* *smi-gaps*))
(defparameter *isab* (make-cfg8))
(defparameter *ide* (make-cfg8))
(defparameter *usb* (make-cfg8))
(defparameter *smi-pending* 0)        ; 1: SMI# asserted, for the next instruction boundary
(defparameter *smi-gaps* 0)           ; the SMIEN bits said once (sources not described)

(defun piix3-reset ()
  (let ((c *isab*))
    (c8-clear c)
    (c8-ids c #x8086 #x7000 #x01 #x060100 #x80)
    (c8-set c 4 2 #x0007 #x0148) (c8-set c 6 2 #x0200 0) (c8-w1c-set c 6 2 #xF900)
    (c8-set c #x4C 1 #x4D #xFF)
    (c8-set c #x4E 2 #x0003 #x01F7)
    (c8-set c #x60 4 #x80808080 #x8F8F8F8F)
    (c8-set c #x69 1 #x02 #xFF) (c8-set c #x6A 2 0 #xFFFF)
    (c8-set c #x70 1 #x80 #xCF)
    (c8-set c #x76 2 #x0C0C #x8787) (c8-set c #x78 2 #x0002 #xFFFF)
    (c8-set c #x80 1 0 #x3F) (c8-set c #x82 1 0 #x0F)
    (c8-set c #xA0 1 #x08 #x1F) (c8-set c #xA2 2 0 #x01FF) (c8-set c #xA4 4 0 #xFFFFFFFF)
    (c8-set c #xA8 1 #x0F #xFF) (c8-set c #xAA 2 0 #x01FF) (c8-set c #xAC 1 0 #xFF) (c8-set c #xAE 1 0 #xFF))
  (let ((c *ide*))
    (c8-clear c)
    (c8-ids c #x8086 #x7010 #x00 #x010180 0)
    (c8-set c 4 2 0 #x0005) (c8-set c 6 2 #x0280 0) (c8-w1c-set c 6 2 #x3800)
    (c8-set c #xD 1 0 #xF0)
    (c8-set c #x20 4 1 #xFFF0)
    (c8-set c #x40 4 0 #xF377F377) (c8-set c #x44 1 0 #xFF))
  (let ((c *usb*))
    (c8-clear c)
    (c8-ids c #x8086 #x7020 #x01 #x0C0300 0)
    (c8-set c 4 2 0 #x0005) (c8-set c 6 2 #x0280 0) (c8-w1c-set c 6 2 #x3800)
    (c8-set c #xD 1 0 #xF0)
    (c8-set c #x20 4 1 #xFFE0)
    (c8-set c #x3C 1 0 #xFF) (c8-set c #x3D 1 4 0)
    (c8-set c #x60 1 #x10 0)
    (c8-set c #xC0 2 #x2000 #xBFFF))
  (setq *xbcs* 3 *smi-pending* 0)
  nil)

(defun isab-put (off b)
  (declare (type u32 off b))
  (c8-put *isab* off b)
  (when (or (= off #x4E) (= off #x4F))
    (setq *xbcs* (logior (c8-byte *isab* #x4E) (ash (c8-byte *isab* #x4F) 8)))
    (map-changed))
  (when (or (= off #xA2) (= off #xA3))
    (let ((gaps (logand (logior (c8-byte *isab* #xA2) (ash (c8-byte *isab* #xA3) 8)) #x17F)))
      (declare (type u32 gaps))
      (unless (= (logand gaps (lognot *smi-gaps*)) 0)
        (setq *smi-gaps* (logior *smi-gaps* gaps))
        (say 1 "xpsh266: SMIEN enables SMI sources " (hex gaps 4)
             " whose events are not described (only the APMC write's is): they raise no SMI"))))
  nil)

(defun isab-cfg-read (reg) (declare (type u32 reg)) (c8-read *isab* reg))
(defun isab-cfg-write (reg v mask)
  (declare (type u32 reg v mask))
  (dotimes (k 4) (when (logbitp (* 8 k) mask) (isab-put (+ reg k) (ldb (byte 8 (* 8 k)) v))))
  nil)

(defun pirq-route (n)
  "PIRQ N's IRQ (PIRQRC 60h + N, [PIIX3] 2.2.10), or 16 while its routing is disabled or reserved"
  (declare (type u32 n))
  (let* ((v (c8-byte *isab* (+ #x60 n))) (i (logand v 15)))
    (declare (type u32 v i))
    (if (or (logbitp 7 v) (< i 3) (= i 8) (= i 13)) 16 i)))

(defun apmc-written ()
  "an APMC write ([PIIX3] 2.6.1, 2.2.19, 2.2.22): SMIREQ's APM bit set, SMI# with SMIEN bit 7 and the SMI# gate"
  (setf (aref (c8-v *isab*) #xAA) (logior (c8-byte *isab* #xAA) #x80))
  (when (and (logbitp 7 (c8-byte *isab* #xA2)) (logbitp 0 (c8-byte *isab* #xA0)))
    (setq *smi-pending* 1))
  nil)

;;; IDE: the configuration and the decode enables

(defun ide-cfg-read (reg) (declare (type u32 reg)) (c8-read *ide* reg))
(defun ide-cfg-write (reg v mask)
  (declare (type u32 reg v mask))
  (dotimes (k 4) (when (logbitp (* 8 k) mask) (c8-put *ide* (+ reg k) (ldb (byte 8 (* 8 k)) v))))
  nil)

(defun ide-decode-p (ch)
  "channel CH's (0 primary, 1 secondary) legacy ports are decoded: PCICMD's I/O enable and IDETIM's bit 15"
  (declare (type u32 ch))
  (and (logbitp 0 (c8-byte *ide* 4)) (logbitp 7 (c8-byte *ide* (+ #x41 (* 2 ch))))))

;;; USB: the configuration only

(defun usb-cfg-read (reg) (declare (type u32 reg)) (c8-read *usb* reg))
(defun usb-cfg-write (reg v mask)
  (declare (type u32 reg v mask))
  (dotimes (k 4) (when (logbitp (* 8 k) mask) (c8-put *usb* (+ reg k) (ldb (byte 8 (* 8 k)) v))))
  nil)

(defun usb-io-p (port)
  "PORT is in the UHCI's I/O range (BASEADD, PCICMD's I/O enable)"
  (declare (type u32 port))
  (let ((base (logand (c8-read *usb* #x20) #xFFE0)))
    (declare (type u32 base))
    (and (logbitp 0 (c8-byte *usb* 4)) (/= base 0) (>= port base) (< port (+ base 32)))))
