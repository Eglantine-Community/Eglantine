;;;; dev.lisp - Odyssey 2 unit tests: Intel 8244 VDC grid/char/sprite, 128 B XRAM & audio.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.odyssey2)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~8,'0X want ~8,'0X~%" name got want)))

(defun run-tests ()
  (o2-power-on 1)
  ;; Select VDC (P1.3=0)
  (isa.mcs48::mcs48-io-write8 1 #xF7)
  (isa.mcs48::mcs48-xram-write8 #xA3 #x19) ; bg=blue(1), grid=cyan(3)
  (isa.mcs48::mcs48-xram-write8 #xC0 #x01) ; horizontal grid bar col 0 row 0 at x=8..23, y=12..13
  ;; Sprite 0: solid 8x8 at (40,40), bright white (attr=38h)
  (dotimes (i 8) (isa.mcs48::mcs48-xram-write8 (+ #x80 i) #xFF))
  (isa.mcs48::mcs48-xram-write8 #x00 40)
  (isa.mcs48::mcs48-xram-write8 #x01 40)
  (isa.mcs48::mcs48-xram-write8 #x02 #x38)
  (isa.mcs48::mcs48-xram-write8 #xA0 #x28) ; grid + foreground enable
  (o2-vdc-render)
  (chk "bg-blue"   (o2-pixel 0 0) #x0000AA)
  (chk "grid-cyan" (o2-pixel 10 12) #x00AAAA)
  (chk "spr-white" (o2-pixel 42 42) #xFFFFFF)
  ;; Select 128 B XRAM (P1.4=0)
  (isa.mcs48::mcs48-io-write8 1 #xEF)
  (isa.mcs48::mcs48-xram-write8 #x05 #xA5)
  (chk "xram-rd" (isa.mcs48::mcs48-xram-read8 #x05) #xA5)
  (format t "odyssey2_dev: ~D failures~%" *fails*))

(run-tests)
