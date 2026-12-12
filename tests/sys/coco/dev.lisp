;;;; dev.lisp - TRS-80 Color Computer unit tests: SAM, MC6847 VDG, dual PIAs, 6-bit DAC.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.coco)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~8,'0X want ~8,'0X~%" name got want)))

(defun run-tests ()
  (coco-power-on 1)
  ;; SAM video base F=3 -> 0600h (FFC7 sets F0, FFC9 sets F1)
  (coco-bus-write8 #xFFC7 0)
  (coco-bus-write8 #xFFC9 0)
  (chk "sam-vbase" *sam-vbase* #x0600)
  ;; PIA1 Port B -> VDG CG6 mode (E0h: A/G=1, GM=110, CSS=0)
  (coco-bus-write8 #xFF23 #x00) (coco-bus-write8 #xFF22 #xF8)
  (coco-bus-write8 #xFF23 #x3C) (coco-bus-write8 #xFF22 #xE0)
  ;; Write CG6 byte 1Bh (00, 01, 10, 11 -> Green, Yellow, Blue, Red)
  (coco-bus-write8 #x0600 #x1B)
  (chk "cg6-g" (screen-pixel 0 0) #x00FF00)
  (chk "cg6-y" (screen-pixel 2 0) #xFFFF00)
  (chk "cg6-b" (screen-pixel 4 0) #x0000FF)
  (chk "cg6-r" (screen-pixel 6 0) #xFF0000)
  ;; PIA0 FS CB1 falling-edge IRQ wired to 6809 IRQ
  (coco-bus-write8 #xFF03 #x05)
  (pia-cb1-edge *pia0* 1)
  (pia-cb1-edge *pia0* 0)
  (coco-update-irqs)
  (chk "fs-irq" (m6809-irq *cpu*) 1)
  (coco-bus-read8 #xFF02)
  (chk "fs-clr" (m6809-irq *cpu*) 0)
  (format t "coco_dev: ~D failures~%" *fails*))

(run-tests)
