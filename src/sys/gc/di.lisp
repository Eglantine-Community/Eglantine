;;;; di.lisp - the disc interface: registers, cover status, disc image mounting and DMA reads.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From [DOLPHIN] Source/Core/Core/HW/DVD/DVDInterface.cpp. The registers
;;;; at 0C006000h (and 0D006000h on Wii), 32 bits each:
;;;;
;;;;   00 DISR       BRK (0), DEINTMASK (1), DEINT (2), TCINTMASK (3),
;;;;                 TCINT (4), BRKINTMASK (5), BRKINT (6); interrupt status
;;;;                 bits are cleared by writing 1
;;;;   04 DICVR      CVR (0: 1 cover open / no disc, 0 cover closed / disc
;;;;                 present, read-only), CVRINTMASK (1), CVRINT (2, W1C)
;;;;   08-10         DICMDBUF0-2 (command words, high byte of 08 is opcode)
;;;;   14 DIMAR      DMA destination physical address (32-byte aligned)
;;;;   18 DILENGTH   DMA length in bytes (32-byte aligned, 0 on completion)
;;;;   1C DICR       TSTART (0), DMA (1), RW (2)
;;;;   20 DIIMMBUF   immediate command result word
;;;;   24 DICFG      drive configuration (read-only: 1)
;;;;
;;;; When no disc is mounted (*DI-FH* < 0), the cover reads open and a command
;;;; (TSTART) is refused and stops the run. When a GameCube disc image
;;;; (.iso/.gcm) is mounted, the cover reads closed and commands execute
;;;; synchronously, raising TCINT/DEINT and PI's DI interrupt line (+INT-DI+):
;;;;   12h INQUIRY        32-byte drive info DMA (model 2001/06/08)
;;;;   A8h READ / READ_ID subcommand 00h reads bytes at DICMDBUF1 << 2 into
;;;;                      DIMAR; subcommand 40h reads the 32-byte disc header
;;;;   ABh SEEK           validates disc offset DICMDBUF1 << 2
;;;;   E0h REQUEST_ERROR  returns (status << 24) | error in DIIMMBUF and clears
;;;;                      the latched error
;;;;   E1h-E4h            audio stream/status/config and stop-motor stubs

(in-package :sys.gc)

(defconstant +di-buf-size+ 4096)
(defconstant +gcm-magic+ #xC2339F3D)

(defconstant +di-sr-brk+ #x01)
(defconstant +di-sr-de-mask+ #x02)
(defconstant +di-sr-de-int+ #x04)
(defconstant +di-sr-tc-mask+ #x08)
(defconstant +di-sr-tc-int+ #x10)
(defconstant +di-sr-brk-mask+ #x20)
(defconstant +di-sr-brk-int+ #x40)

(defconstant +di-cvr-open+ #x01)
(defconstant +di-cvr-mask+ #x02)
(defconstant +di-cvr-int+ #x04)

(defconstant +di-err-none+ #x000000)
(defconstant +di-err-invalid-cmd+ #x052000)
(defconstant +di-err-out-of-range+ #x052100)
(defconstant +di-err-invalid-field+ #x052400)

(declaim (type (simple-array (unsigned-byte 32) (10)) *di-regs*)
         (type s32 *di-fh*)
         (type u64 *di-size*)
         (type u32 *di-buf* *di-hdr-buf* *di-error*)
         (type u8 *di-said*))
(defparameter *di-regs* (make-array 10 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *di-fh* -1)                ; open host handle of the mounted disc image, or -1
(defparameter *di-size* 0)               ; size in bytes of the mounted disc image
(defparameter *di-buf* 0)                ; 4 KiB staging buffer for chunked DMA reads
(defparameter *di-hdr-buf* 0)            ; 1088-byte staging buffer for boot.bin and DOL headers
(defparameter *di-error* 0)              ; latched 24-bit drive error for REQUEST_ERROR (E0h)
(defparameter *di-said* 0)               ; 1 once an unknown DI command has been logged

(defun di-disc-present-p ()
  "is a disc image currently mounted in the drive?"
  (>= *di-fh* 0))

(defun di-update-irq ()
  "update PI's DI interrupt line from DISR and DICVR"
  (let ((sr (aref *di-regs* 0)) (cvr (aref *di-regs* 1)))
    (declare (type u32 sr cvr))
    (pi-set +int-di+
            (if (or (and (logbitp 2 sr) (logbitp 1 sr))
                    (and (logbitp 4 sr) (logbitp 3 sr))
                    (and (logbitp 6 sr) (logbitp 5 sr))
                    (and (logbitp 2 cvr) (logbitp 1 cvr)))
                1 0)))
  nil)

(defun di-reset ()
  (when (>= *di-fh* 0)
    (host-file-close (wrap 32 *di-fh*))
    (setq *di-fh* -1 *di-size* 0 *rvz-stride* 0))
  (dotimes (i 10) (setf (aref *di-regs* i) 0))
  (setf (aref *di-regs* 1) +di-cvr-open+
        (aref *di-regs* 9) 1)            ; DICFG: hardware default
  (setq *di-error* 0 *di-said* 0)
  (when (= *di-buf* 0) (setq *di-buf* (stage-alloc +di-buf-size+)))
  (when (= *di-hdr-buf* 0) (setq *di-hdr-buf* (stage-alloc #x440)))
  (pi-set +int-di+ 0)
  nil)

(defun di-unmount ()
  "eject any mounted disc image: cover reads open and CVRINT is raised"
  (when (>= *di-fh* 0)
    (host-file-close (wrap 32 *di-fh*))
    (setq *di-fh* -1 *di-size* 0 *rvz-stride* 0))
  (setf (aref *di-regs* 1) (logior (aref *di-regs* 1) +di-cvr-open+ +di-cvr-int+))
  (di-update-irq)
  nil)

(defun di-mount-handle (h size)
  "mount open host file handle H (SIZE bytes) as the inserted disc: cover reads closed"
  (declare (type s32 h) (type u64 size))
  (when (and (>= *di-fh* 0) (/= *di-fh* h))
    (host-file-close (wrap 32 *di-fh*)))
  (setq *di-fh* h *di-size* size *rvz-stride* 0 *di-error* +di-err-none+)
  (when (= *di-hdr-buf* 0) (setq *di-hdr-buf* (stage-alloc #x440)))
  (let ((hu (wrap 32 h)))
    (declare (type u32 hu))
    (when (and (= (host-file-read hu 0 *di-hdr-buf* 4) 4)
               (rvz-magic-p (mem-read 32 *di-hdr-buf*)))
      (setq *di-size* (rvz-open hu size))
      (when (= *di-size* 0)
        (di-unmount)
        (return-from di-mount-handle nil))))
  (setf (aref *di-regs* 1) (logandc2 (aref *di-regs* 1) +di-cvr-open+))
  (di-update-irq)
  t)

(defun di-image-read (h off dst len)
  (declare (type u32 h dst len) (type u64 off))
  (if (and (/= *rvz-stride* 0) (= h *di-fh*))
      (rvz-read h off dst len)
      (host-file-read h off dst len)))

(defun di-dma-read-handle (h disc-off mar len)
  "stream LEN bytes from open host file H at DISC-OFF into physical RAM at MAR -> 0 or -1"
  (declare (type u32 h mar len) (type u64 disc-off))
  (when (= *di-buf* 0) (setq *di-buf* (stage-alloc +di-buf-size+)))
  (let ((done 0))
    (declare (type u32 done))
    (loop
      (when (>= done len) (return 0))
      (let* ((chunk (min (- len done) +di-buf-size+))
             (got (di-image-read h (+ disc-off (the u64 done)) *di-buf* chunk)))
        (declare (type u32 chunk) (type s64 got))
        (when (/= got chunk) (return -1))
        (dotimes (i chunk)
          (gc-write8 (+ mar done i) (mem-read 8 (+ *di-buf* i))))
        (setq done (+ done chunk))))))

(defun di-dma-read (disc-off mar len)
  "stream LEN bytes from the mounted disc at DISC-OFF into physical RAM at MAR -> 0 or -1"
  (declare (type u64 disc-off) (type u32 mar len))
  (if (or (< *di-fh* 0) (> disc-off *di-size*) (> len (- *di-size* disc-off)))
      -1
      (di-dma-read-handle (wrap 32 *di-fh*) disc-off mar len)))

(defun di-finish-ok ()
  (setf (aref *di-regs* 7) (logandc2 (aref *di-regs* 7) 1)
        (aref *di-regs* 0) (logior (aref *di-regs* 0) +di-sr-tc-int+))
  (setq *di-error* +di-err-none+)
  (di-update-irq)
  nil)

(defun di-finish-err (err)
  (declare (type u32 err))
  (setf (aref *di-regs* 7) (logandc2 (aref *di-regs* 7) 1)
        (aref *di-regs* 0) (logior (aref *di-regs* 0) +di-sr-de-int+))
  (setq *di-error* err)
  (di-update-irq)
  nil)

(defun di-cmd-inquiry (mar dlen)
  "INQUIRY (12h): 32-byte drive info DMA into physical RAM at MAR"
  (declare (type u32 mar dlen))
  (let ((n (if (> dlen 0) (min dlen 32) 32)))
    (declare (type u32 n))
    (dotimes (i 32) (mem-write 8 (+ *di-buf* i) 0))
    (mem-write 32 *di-buf* #x00000002)         ; revision 0, device code 2
    (mem-write 32 (+ *di-buf* 4) #x20010608)   ; drive date 2001-06-08
    (dotimes (i n) (gc-write8 (+ mar i) (mem-read 8 (+ *di-buf* i))))
    (setf (aref *di-regs* 5) (wrap 32 (+ mar n))
          (aref *di-regs* 6) 0))
  (di-finish-ok))

(defun di-exec-cmd ()
  "execute the command in DICMDBUF0-2 when DICR.TSTART is written 1"
  (if (< *di-fh* 0)
      (progn
        (say 0 "di: the command " (hex (aref *di-regs* 2) 8) " " (hex (aref *di-regs* 3) 8) " "
             (hex (aref *di-regs* 4) 8) " is not described (no disc drive): the run stops (pc "
             (hex (wrap 32 (ppu-pc *cpu*)) 8) ")")
        (setq *gc-stop* 3))
      (let* ((cmd0 (aref *di-regs* 2))
             (cmd1 (aref *di-regs* 3))
             (cmd2 (aref *di-regs* 4))
             (mar-mask (if (= +gc-wii+ 1) #x1FFFFFE0 #x03FFFFE0))
             (mar (logand (aref *di-regs* 5) mar-mask))
             (dlen (aref *di-regs* 6))
             (op (ldb (byte 8 24) cmd0)))
        (declare (type u32 cmd0 cmd1 cmd2 mar-mask mar dlen) (type u8 op))
        (case op
          (#x12 (di-cmd-inquiry mar dlen))
          (#xA8
           (let ((sub (logand cmd0 #xFF)))
             (declare (type u8 sub))
             (cond ((= sub #x00)
                    (let ((disc-off (ash (the u64 cmd1) 2))
                          (n (if (> dlen 0) dlen cmd2)))
                      (declare (type u64 disc-off) (type u32 n))
                      (if (= (di-dma-read disc-off mar n) 0)
                          (progn
                            (setf (aref *di-regs* 5) (wrap 32 (+ mar n))
                                  (aref *di-regs* 6) 0)
                            (di-finish-ok))
                          (di-finish-err +di-err-out-of-range+))))
                   ((= sub #x40)
                    (let ((n (if (> dlen 0) (min dlen #x20) #x20)))
                      (declare (type u32 n))
                      (if (= (di-dma-read 0 mar n) 0)
                          (progn
                            (setf (aref *di-regs* 5) (wrap 32 (+ mar n))
                                  (aref *di-regs* 6) 0)
                            (di-finish-ok))
                          (di-finish-err +di-err-out-of-range+))))
                   (t (di-finish-err +di-err-invalid-field+)))))
          (#xAB
           (let ((disc-off (ash (the u64 cmd1) 2)))
             (declare (type u64 disc-off))
             (if (<= disc-off *di-size*)
                 (di-finish-ok)
                 (di-finish-err +di-err-out-of-range+))))
          (#xE0
           ;; status byte 0 = DVD_STATUS_READY; low 24 bits = latched error code
           (setf (aref *di-regs* 8) *di-error*)
           (di-finish-ok))
          (#xE2
           (setf (aref *di-regs* 8) 0)
           (di-finish-ok))
          ((#xE1 #xE3 #xE4)
           (di-finish-ok))
          (t
           (when (= *di-said* 0)
             (setq *di-said* 1)
             (say 1 "di: command " (hex cmd0 8) " " (hex cmd1 8) " " (hex cmd2 8)
                  " is not described, returning invalid command (pc "
                  (hex (wrap 32 (ppu-pc *cpu*)) 8) ")"))
           (di-finish-err +di-err-invalid-cmd+)))))
  nil)

(defun di-read32 (off)
  (declare (type u32 off))
  (if (and (< off #x28) (= (mod off 4) 0))
      (aref *di-regs* (ash off -2))
      (progn (io-unknown +dev-di+ off 32 0 0) 0)))

(defun di-write32 (off v)
  (declare (type u32 off v))
  (cond ((or (>= off #x28) (/= (mod off 4) 0)) (io-unknown +dev-di+ off 32 1 v))
        ((= off #x00)
         (let* ((old (aref *di-regs* 0))
                (masks (logand v (logior +di-sr-de-mask+ +di-sr-tc-mask+ +di-sr-brk-mask+)))
                (kept (logandc2 (logand old (logior +di-sr-de-int+ +di-sr-tc-int+ +di-sr-brk-int+))
                                (logand v (logior +di-sr-de-int+ +di-sr-tc-int+ +di-sr-brk-int+)))))
           (declare (type u32 old masks kept))
           (when (logbitp 0 v)
             (setq kept (logior kept +di-sr-brk-int+))
             (setf (aref *di-regs* 7) (logandc2 (aref *di-regs* 7) 1)))
           (setf (aref *di-regs* 0) (logior masks kept))
           (di-update-irq)))
        ((= off #x04)
         ;; bit 0 is read-only cover state (0 closed when disc present, 1 open); bit 1 mask; bit 2 W1C
         (let ((cover (if (di-disc-present-p) 0 +di-cvr-open+)))
           (declare (type u32 cover))
           (setf (aref *di-regs* 1)
                 (logior cover (logand v +di-cvr-mask+)
                         (logandc2 (logand (aref *di-regs* 1) +di-cvr-int+) (logand v +di-cvr-int+))))
           (di-update-irq)))
        ((= off #x14)
         (setf (aref *di-regs* 5) (logand v (if (= +gc-wii+ 1) #x1FFFFFE0 #x03FFFFE0))))
        ((= off #x18)
         (setf (aref *di-regs* 6) (logand v #xFFFFFFE0)))
        ((= off #x1C)
         (setf (aref *di-regs* 7) (logand v 7))
         (when (logbitp 0 v) (di-exec-cmd)))
        ((= off #x24) nil)               ; DICFG is read-only
        (t (setf (aref *di-regs* (ash off -2)) v)))
  nil)
