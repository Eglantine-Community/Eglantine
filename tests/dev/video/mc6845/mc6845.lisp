;;;; mc6845.lisp - unit tests for shared Motorola MC6845 CRTC (src/dev/video/mc6845).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.video.mc6845)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~8,'0X want ~8,'0X~%" name got want)))

(defun wr (r v) (crtc-write-addr r) (crtc-write-data v))
(defun rd (r) (crtc-write-addr r) (crtc-read-data))

(defun run-tests ()
  (crtc-reset)
  ;; R12/R13 start address (14-bit) & readback
  (wr 12 #xFF) (wr 13 #x5A)
  (chk "r12-mask" (rd 12) #x3F)
  (chk "start-addr" (crtc-start-addr) #x3F5A)
  ;; R14/R15 cursor address & readback
  (wr 14 #x12) (wr 15 #x34)
  (chk "cursor-addr" (crtc-cursor-addr) #x1234)
  ;; R16/R17 light pen read-only latch
  (crtc-latch-lp #x2BCD)
  (chk "lp-hi" (rd 16) #x2B)
  (chk "lp-lo" (rd 17) #xCD)
  (wr 16 #x00)
  (chk "lp-ro" (rd 16) #x2B)
  ;; Program compact 4-row frame (R1=40, R3=28h VSync=2, R4=3, R5=1, R6=2, R7=2, R9=1 -> 4*2 + 1 = 9 lines)
  (wr 1 40) (wr 3 #x28) (wr 4 3) (wr 5 1) (wr 6 2) (wr 7 2) (wr 9 1)
  (wr 12 #x01) (wr 13 #x00)
  (setq *crtc-vc* 0 *crtc-ra* 0 *crtc-in-adj* 0 *crtc-ma* #x0100 *crtc-vsync* 0)
  (chk "disp-row0" (crtc-disp-p) 1)
  (let ((wraps 0) (vsync-lines 0))
    (dotimes (i 9)
      (when (= (crtc-step-line) 1) (setq wraps (+ wraps 1)))
      (when (= (crtc-vsync-p) 1) (setq vsync-lines (+ vsync-lines 1))))
    (chk "frame-wrap" wraps 1)
    (chk "vsync-len" vsync-lines 2)
    (chk "ma-reload" *crtc-ma* #x0100))
  (format t "dev_mc6845: ~D failures~%" *fails*))

(run-tests)
