;;;; i8255.lisp - unit tests for shared Intel 8255A PPI (src/dev/io/i8255).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.io.i8255)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~8,'0X want ~8,'0X~%" name got want)))

(defun run-tests ()
  (ppi-reset)
  ;; Mode 0: Port A output, Port B input, Port C output (#x82 = MSX standard)
  (ppi-write 3 #x82)
  (ppi-write 0 #xD5)
  (ppi-set-in 1 #x3C)
  (chk "porta-out" (ppi-read 0) #xD5)
  (chk "portb-in" (ppi-read 1) #x3C)
  ;; Port C BSR mode: set bit 7 (0Fh), set bit 2 (05h), clear bit 7 (0Eh)
  (ppi-write 3 #x0F)
  (chk "bsr-set7" (ppi-read 2) #x80)
  (ppi-write 3 #x05)
  (chk "bsr-set2" (ppi-read 2) #x84)
  (ppi-write 3 #x0E)
  (chk "bsr-clr7" (ppi-read 2) #x04)
  (format t "dev_i8255: ~D failures~%" *fails*))

(run-tests)
