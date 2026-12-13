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

(defstruct (tegra-host1x (:include dev) (:conc-name th1x-))
  (syncpt (make-array 192 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (192))))

(defun th1x-syncpt-index (off)
  "the sync point that register OFF is, or 192 (none)"
  (declare (type u32 off))
  (if (and (>= off +host1x-syncpt0+) (< off (+ +host1x-syncpt0+ (* 4 +host1x-syncpts+))))
      (ash (- off +host1x-syncpt0+) -2)
      +host1x-syncpts+))

(defun th1x-reset (h)
  (declare (type tegra-host1x h))
  (dev-reset h)
  (dotimes (i +host1x-syncpts+) (setf (aref (th1x-syncpt h) i) 0))
  nil)

(defun th1x-incr (h n)
  "sync point N incremented by a client (an N of 192 or more: refused once)"
  (declare (type tegra-host1x h) (type u32 n))
  (if (< n +host1x-syncpts+)
      (setf (aref (th1x-syncpt h) n) (wrap 32 (+ (aref (th1x-syncpt h) n) 1)))
      (dev-refuse h 0 "tegra host1x: an increment of sync point " (udec n) ", past the 192"))
  nil)

(defun th1x-read (h off)
  (declare (type tegra-host1x h) (type u32 off))
  (let ((n (th1x-syncpt-index off)))
    (if (< n +host1x-syncpts+) (aref (th1x-syncpt h) n) (dev-read h off))))

(defun th1x-write (h off v mask)
  (declare (type tegra-host1x h) (type u32 off v mask))
  (let ((n (th1x-syncpt-index off)))
    (if (< n +host1x-syncpts+)
        (setf (aref (th1x-syncpt h) n) (dev-merge (aref (th1x-syncpt h) n) v mask))
        (dev-store h off v mask)))
  nil)
