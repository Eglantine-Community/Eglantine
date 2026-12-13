;;;; lower.lisp - Tegra's SPI controller and the LSM6DS3H lowered to C (lower_dev_spi): a few of dev_spi's transfers.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The controller's and the sensor's code as the kit has it, lowered by
;;;; ctil and run: WHO_AM_I unpacked, an accelerometer read packed, the
;;;; interrupt line. Expected values as in spi.lisp: WHO_AM_I 69h ([LSM6DS3]
;;;; Table 16), 1 g at +-2 g 4009h (16393, from [LSM6DS3H] Table 3's 0.061
;;;; mg/LSB), FIFO_STATUS's reset value 0040_0005h ([T210TRM] 37.3.6).

(in-package :dev.soc.tegra)

(declaim (type tegra-spi *c*) (type u32 *fails*))
(defparameter *c* (make-tegra-spi))
(defparameter *fails* 0)

(defun chk (what got want)
  (declare (type u64 got want))
  (host-write-string (if (= got want) "ok " "FAIL ")) (host-write-string what) (host-write-string ": ")
  (host-write-hex got 2)
  (unless (= got want)
    (host-write-string " want ") (host-write-hex want 2)
    (setq *fails* (+ *fails* 1)))
  (host-newline))

(defun wr (off v)
  (declare (type u32 off v))
  (tspi-write *c* off v #xFFFFFFFF))

(define-entry main "main" ()
  (tspi-reset *c*)
  (spi-attach (tspi-bus *c*) 0 +lsm6ds3h+)
  (chk "FIFO_STATUS at reset" (tspi-read *c* #x14) #x00400005)
  (wr #x0C #x20)
  (wr #x00 #x40600007)                            ; CS0 active by software
  (wr #x108 #x8F) (wr #x108 0) (wr #x24 1)
  (wr #x00 #xC0601807)
  (chk "TRANSFER_STATUS: RDY, 2 packets" (tspi-read *c* #x10) #x40FF0002)
  (chk "WHO_AM_I" (logior (ash (tspi-read *c* #x188) 8) (tspi-read *c* #x188)) #xFF69)
  (wr #x00 #x40700007)
  ;; CTRL1_XL: 104 Hz, +-2 g
  (wr #x00 #x40600007)
  (wr #x108 #x10) (wr #x108 #x40) (wr #x24 1)
  (wr #x00 #xC0601807)
  (tspi-read *c* #x188) (tspi-read *c* #x188)
  (wr #x00 #x40700007)
  ;; OUTX_L_XL .. OUTZ_H_XL, packed: 7 packets in two words
  (wr #x00 #x40600007)
  (wr #x108 #xA8) (wr #x108 0) (wr #x24 6)
  (wr #x20 #x20000000)                            ; IE_RX
  (wr #x00 #xC0601827)
  (chk "the line up at RDY" (dev-irq *c*) 1)
  (chk "packed word 0: FFh, X, Y low" (tspi-read *c* #x188) #x000000FF)
  (chk "packed word 1: Y high, Z = 4009h" (tspi-read *c* #x188) #x00400900)
  (wr #x10 #x40FF0000)
  (chk "the line down at RDY's clear" (dev-irq *c*) 0)
  (host-write-string "failures: ") (host-write-udec *fails*)
  (host-newline))

