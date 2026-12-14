;;;; host1x.lisp - Tegra's host1x: its sync points, the counters that the display and the engines increment.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Only the sync points of host1x are described ([HEKATE] bdk/soc/t210.h:
;;;; host1x at 5000_0000h, channel 0's sync block at 2100h, its sync point
;;;; registers from F80h in it; the T210 TRM "Host1x", not read here:
;;;; *unverified* beyond that use):
;;;;
;;;;   3080h + 4n SYNCPT_n (n < 192): the sync point's value, 32 bits;
;;;;   a write sets it
;;;;
;;;; A client increments a sync point (TH1X-INCR): the DC at each frame's
;;;; end while DC_CMD_CONT_SYNCPT_VSYNC enables it, and on a write of
;;;; DC_CMD_GENERAL_INCR_SYNCPT (the machine says which). The 192 sync
;;;; points are T210's count *(unverified)*. The other registers of the
;;;; window (16 KiB here: the channels, the sync block's thresholds and
;;;; interrupts) hold what is written; the command DMA (CDMA, the
;;;; channels' GATHERs) is not described: nothing that a write there asks
;;;; is done.

(in-package :dev.soc.tegra)

(defconstant +host1x-syncpts+ 192)
(defconstant +host1x-syncpt0+ #x3080)
(defconstant +host1x-thresh0+ #x3380)     ; SYNCPT_THRESH_0..191 right after SYNCPT_0..191 (UNVERIFIED)
(defconstant +host1x-int-stat0+ #x3040)   ; SYNCPT_THRESH_CPU0_INT_STATUS_0..5 (6 x 32-bit W1C words, UNVERIFIED)
(defconstant +host1x-int-mask0+ #x3058)   ; SYNCPT_THRESH_INT_MASK_0..5 (6 x 32-bit R/W enable mask, UNVERIFIED)
(defconstant +host1x-int-words+ 6)

(defstruct (tegra-host1x (:include dev) (:conc-name th1x-))
  (syncpt (make-array 192 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (192)))
  (thresh (make-array 192 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (192)))
  (thresh-en (make-array 192 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (192)))
  (thresh-hit (make-array 192 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (192))))

(defun th1x-syncpt-index (off)
  "the sync point that register OFF is, or 192 (none)"
  (declare (type u32 off))
  (if (and (>= off +host1x-syncpt0+) (< off (+ +host1x-syncpt0+ (* 4 +host1x-syncpts+))))
      (ash (- off +host1x-syncpt0+) -2)
      +host1x-syncpts+))

(defun th1x-thresh-index (off)
  "the sync point threshold register that OFF is, or 192 (none)"
  (declare (type u32 off))
  (if (and (>= off +host1x-thresh0+) (< off (+ +host1x-thresh0+ (* 4 +host1x-syncpts+))))
      (ash (- off +host1x-thresh0+) -2)
      +host1x-syncpts+))

(defun th1x-reached-p (val thr)
  "modular Host1x syncpoint comparison: VAL has reached or passed THR (signed wraparound)"
  (declare (type u32 val thr))
  (< (wrap 32 (- val thr)) #x80000000))

(defun th1x-update-irq (h)
  "assert DEV-IRQ when any enabled syncpoint threshold has hit"
  (declare (type tegra-host1x h))
  (let ((up 0))
    (declare (type u32 up))
    (dotimes (i +host1x-syncpts+)
      (when (and (= (aref (th1x-thresh-en h) i) 1) (= (aref (th1x-thresh-hit h) i) 1))
        (setq up 1)
        (return)))
    (setf (dev-irq h) up))
  nil)

(defun th1x-check-thresh (h n)
  "latch TH1X-THRESH-HIT for syncpoint N when enabled and reached; update IRQ"
  (declare (type tegra-host1x h) (type u32 n))
  (when (< n +host1x-syncpts+)
    (when (and (= (aref (th1x-thresh-en h) n) 1)
               (th1x-reached-p (aref (th1x-syncpt h) n) (aref (th1x-thresh h) n)))
      (setf (aref (th1x-thresh-hit h) n) 1))
    (th1x-update-irq h))
  nil)

(defun th1x-thresh-enable (h n en)
  "enable or disable threshold monitoring for syncpoint N"
  (declare (type tegra-host1x h) (type u32 n en))
  (when (< n +host1x-syncpts+)
    (setf (aref (th1x-thresh-en h) n) (if (/= en 0) 1 0))
    (if (= en 0)
        (progn (setf (aref (th1x-thresh-hit h) n) 0) (th1x-update-irq h))
        (th1x-check-thresh h n)))
  nil)

(defun th1x-thresh-ack (h n)
  "clear latched threshold hit for syncpoint N and update IRQ"
  (declare (type tegra-host1x h) (type u32 n))
  (when (< n +host1x-syncpts+)
    (setf (aref (th1x-thresh-hit h) n) 0)
    (th1x-update-irq h))
  nil)

(defun th1x-reset (h)
  (declare (type tegra-host1x h))
  (dev-reset h)
  (dotimes (i +host1x-syncpts+)
    (setf (aref (th1x-syncpt h) i) 0
          (aref (th1x-thresh h) i) 0
          (aref (th1x-thresh-en h) i) 0
          (aref (th1x-thresh-hit h) i) 0))
  (setf (dev-irq h) 0)
  nil)

(defun th1x-incr (h n)
  "sync point N incremented by a client (an N of 192 or more: refused once)"
  (declare (type tegra-host1x h) (type u32 n))
  (if (< n +host1x-syncpts+)
      (progn
        (setf (aref (th1x-syncpt h) n) (wrap 32 (+ (aref (th1x-syncpt h) n) 1)))
        (th1x-check-thresh h n))
      (dev-refuse h 0 "tegra host1x: an increment of sync point " (udec n) ", past the 192"))
  nil)

(defun th1x-word-index (off base)
  "the 32-bit word index (0..5) for OFF in a 6-word Host1x syncpt bitmask bank, or 6 if outside"
  (declare (type u32 off base))
  (if (and (>= off base) (< off (+ base (* 4 +host1x-int-words+))))
      (ash (- off base) -2)
      +host1x-int-words+))

(defun th1x-pack-bits (arr w)
  "pack 32 flags from byte array ARR starting at word W into a 32-bit mask"
  (declare (type (simple-array (unsigned-byte 8) (192)) arr) (type u32 w))
  (let ((v 0) (base (* w 32)))
    (declare (type u32 v base))
    (dotimes (b 32 v)
      (when (= (aref arr (+ base b)) 1)
        (setq v (logior v (ash 1 b)))))))

(defun th1x-read (h off)
  (declare (type tegra-host1x h) (type u32 off))
  (let ((n (th1x-syncpt-index off))
        (tn (th1x-thresh-index off))
        (sw (th1x-word-index off +host1x-int-stat0+))
        (mw (th1x-word-index off +host1x-int-mask0+)))
    (cond ((< n +host1x-syncpts+) (aref (th1x-syncpt h) n))
          ((< tn +host1x-syncpts+) (aref (th1x-thresh h) tn))
          ((< sw +host1x-int-words+) (th1x-pack-bits (th1x-thresh-hit h) sw))
          ((< mw +host1x-int-words+) (th1x-pack-bits (th1x-thresh-en h) mw))
          (t (dev-read h off)))))

(defun th1x-write (h off v mask)
  (declare (type tegra-host1x h) (type u32 off v mask))
  (let ((n (th1x-syncpt-index off))
        (tn (th1x-thresh-index off))
        (sw (th1x-word-index off +host1x-int-stat0+))
        (mw (th1x-word-index off +host1x-int-mask0+)))
    (cond ((< n +host1x-syncpts+)
           (setf (aref (th1x-syncpt h) n) (dev-merge (aref (th1x-syncpt h) n) v mask))
           (th1x-check-thresh h n))
          ((< tn +host1x-syncpts+)
           (setf (aref (th1x-thresh h) tn) (dev-merge (aref (th1x-thresh h) tn) v mask))
           (th1x-check-thresh h tn))
          ((< sw +host1x-int-words+)
           (let ((w (logand v mask)) (base (* sw 32)))
             (declare (type u32 w base))
             (dotimes (b 32)
               (when (logbitp b w) (th1x-thresh-ack h (+ base b))))))
          ((< mw +host1x-int-words+)
           (let ((w (dev-merge (th1x-pack-bits (th1x-thresh-en h) mw) v mask))
                 (base (* mw 32)))
             (declare (type u32 w base))
             (dotimes (b 32)
               (th1x-thresh-enable h (+ base b) (if (logbitp b w) 1 0)))))
          (t (dev-store h off v mask))))
  nil)
