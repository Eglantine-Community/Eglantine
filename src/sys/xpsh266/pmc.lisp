;;;; pmc.lisp - the 82441FX PCI and Memory Controller's configuration space (00:00.0), and the byte registers the board's functions share.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [440FX] Table 1 and 3.2: each register at its offset, its default and
;;;; the bits a write changes; a reserved byte reads 0 and takes no write.
;;;;
;;;;   00h  VID 8086h, DID 1237h          08h  RID *(unverified: 02h, the
;;;;   04h  PCICMD 0006h (SERRE 8 and          revision QEMU's i440FX gives;
;;;;        PERRE 6 written)                    [440FX] refers to its
;;;;   06h  PCISTS 0280h (15:12 cleared         specification update)*
;;;;        by a 1)                        09h  class 060000h (host bridge)
;;;;   0Dh  MLT (7:3)                      50h  PMCCFG: WPE 15, EPTE 6, DDIM
;;;;   52h-58h  DETURBO, DBC (80h), AXC,        5:4 written; HFS 9:8 10b (66
;;;;        DRT, DRAMC (01h), DRAMT (10h)       MHz), IOQD 2 set (the A7#
;;;;   59h-5Fh  PAM0-6 (mem.lisp)               strap: depth 4) *(the
;;;;   60h-67h  DRB0-7 (mem.lisp)               straps: this description's
;;;;   68h  FDHC (7:6, mem.lisp)                choice)*
;;;;   70h  MTT, 71h CLT (10h)             72h  SMRAM (mem.lisp)
;;;;   90h  ERRCMD, 91h ERRSTS (a 1 clears) 93h  TRC: RCPU (2) from 0 to 1
;;;;                                            resets the CPU: hard with
;;;;                                            SHRE (1), else INIT
;;;;
;;;; The DRAM's timing, row types and data integrity modes change nothing:
;;;; xspe's DRAM has no timing, and its SIMMs no parity bits (no parity or
;;;; ECC error is ever logged *(a gap: the BIOS's 64- or 72-bit test of
;;;; [440FX] 4.3.5.1 finds 72-bit SIMMs)*).

(in-package :sys.xpsh266)

;;; ---- byte registers: a function's 256 bytes and the bits a write changes -------------------------------

(defstruct (cfg8 (:conc-name c8-))
  (v (make-array 256 :element-type 'u8 :initial-element 0) :type (simple-array u8 (256)))
  (rw (make-array 256 :element-type 'u8 :initial-element 0) :type (simple-array u8 (256)))     ; bits a write sets
  (w1c (make-array 256 :element-type 'u8 :initial-element 0) :type (simple-array u8 (256))))   ; bits a 1 clears

(defun c8-clear (c)
  (declare (type cfg8 c))
  (dotimes (k 256) (setf (aref (c8-v c) k) 0 (aref (c8-rw c) k) 0 (aref (c8-w1c c) k) 0))
  nil)

(defun c8-set (c off n v rw)
  "N bytes at OFF: the value V at reset, RW the bits a write changes"
  (declare (type cfg8 c) (type u32 off n v rw))
  (dotimes (k n)
    (setf (aref (c8-v c) (+ off k)) (ldb (byte 8 (* 8 k)) v) (aref (c8-rw c) (+ off k)) (ldb (byte 8 (* 8 k)) rw)))
  nil)

(defun c8-w1c-set (c off n bits)
  (declare (type cfg8 c) (type u32 off n bits))
  (dotimes (k n) (setf (aref (c8-w1c c) (+ off k)) (ldb (byte 8 (* 8 k)) bits)))
  nil)

(defun c8-ids (c vid did rid class header)
  "the header's read-only words: IDs, revision, class code, header type"
  (declare (type cfg8 c) (type u32 vid did rid class header))
  (c8-set c 0 2 vid 0) (c8-set c 2 2 did 0) (c8-set c 8 1 rid 0) (c8-set c 9 3 class 0) (c8-set c #xE 1 header 0)
  nil)

(defun c8-read (c reg)
  "the dword at REG (aligned)"
  (declare (type cfg8 c) (type u32 reg))
  (logior (aref (c8-v c) reg) (ash (aref (c8-v c) (+ reg 1)) 8)
          (ash (aref (c8-v c) (+ reg 2)) 16) (ash (aref (c8-v c) (+ reg 3)) 24)))

(defun c8-byte (c off) (declare (type cfg8 c) (type u32 off)) (aref (c8-v c) (logand off 255)))

(defun c8-put (c off b)
  "byte OFF written B: its writable bits set, its write-1-to-clear bits cleared by a 1"
  (declare (type cfg8 c) (type u32 off b))
  (let ((old (aref (c8-v c) off)) (rw (aref (c8-rw c) off)) (w1c (aref (c8-w1c c) off)))
    (declare (type u32 old rw w1c))
    (setf (aref (c8-v c) off)
          (logand #xFF (logior (logand old (lognot rw) (lognot (logand w1c b))) (logand b rw)))))
  nil)

;;; ---- the 82441FX --------------------------------------------------------------------------------

(declaim (type cfg8 *pmc*) (type u32 *reset-req*))
(defparameter *pmc* (make-cfg8))
;; a reset the program asked for: 0 none, 1 hard (the machine), 2 INIT (the CPU only)
(defparameter *reset-req* 0)

(defun pmc-reset ()
  (let ((c *pmc*))
    (c8-clear c)
    (c8-ids c #x8086 #x1237 #x02 #x060000 0)
    (c8-set c 4 2 #x0006 #x0140)
    (c8-set c 6 2 #x0280 0) (c8-w1c-set c 6 2 #xF000)
    (c8-set c #xD 1 0 #xF8)
    (c8-set c #x50 2 #x0204 #x8070)
    (c8-set c #x52 1 0 #xFF) (c8-set c #x53 1 #x80 #xFF) (c8-set c #x54 1 0 #xFF)
    (c8-set c #x55 2 0 #xFFFF) (c8-set c #x57 1 #x01 #xFF) (c8-set c #x58 1 #x10 #xFF)
    (c8-set c #x70 1 0 #xFF) (c8-set c #x71 1 #x10 #xFF)
    (c8-set c #x90 1 0 #xFF) (c8-set c #x91 1 0 0) (c8-w1c-set c #x91 1 #xFF)
    (c8-set c #x93 1 0 #x0B))
  nil)

(defun pmc-cfg-read (reg)
  "the dword at REG: the live registers from the memory map's state"
  (declare (type u32 reg))
  (cond ((= reg #x58) (logior (c8-byte *pmc* #x58) (ash (pam-get 0) 8) (ash (pam-get 1) 16) (ash (pam-get 2) 24)))
        ((= reg #x5C) (logior (pam-get 3) (ash (pam-get 4) 8) (ash (pam-get 5) 16) (ash (pam-get 6) 24)))
        ((= reg #x60) (logior (aref *drb* 0) (ash (aref *drb* 1) 8) (ash (aref *drb* 2) 16) (ash (aref *drb* 3) 24)))
        ((= reg #x64) (logior (aref *drb* 4) (ash (aref *drb* 5) 8) (ash (aref *drb* 6) 16) (ash (aref *drb* 7) 24)))
        ((= reg #x68) (logand *fdhc* #xC0))
        ((= reg #x70) (logior (c8-byte *pmc* #x70) (ash (c8-byte *pmc* #x71) 8) (ash *smram* 16)))
        (t (c8-read *pmc* reg))))

(defun pmc-put (off b)
  "byte OFF of the 82441FX written B"
  (declare (type u32 off b))
  (cond ((and (>= off #x59) (<= off #x5F)) (pam-set (- off #x59) b))
        ((and (>= off #x60) (<= off #x67)) (drb-set (- off #x60) b))
        ((= off #x68) (setq *fdhc* (logand b #xC0)) (map-changed))
        ((= off #x72) (smram-set b))
        ((= off #x93)
         (let ((old (c8-byte *pmc* #x93)))
           (declare (type u32 old))
           (c8-put *pmc* off b)
           ;; RCPU from 0 to 1 ([440FX] 3.2.26): SHRE says hard, else INIT
           (when (and (not (logbitp 2 old)) (logbitp 2 b))
             (setq *reset-req* (if (logbitp 1 b) 1 2)))))
        (t (c8-put *pmc* off b)))
  nil)

(defun pmc-cfg-write (reg v mask)
  "the dword at REG written V in the byte lanes MASK (dev-lane-mask: FFh a byte)"
  (declare (type u32 reg v mask))
  (dotimes (k 4)
    (when (logbitp (* 8 k) mask) (pmc-put (+ reg k) (ldb (byte 8 (* 8 k)) v))))
  nil)
