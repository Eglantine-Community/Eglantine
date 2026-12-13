;;;; spi.lisp - tests of Tegra's SPI controller (src/dev/soc/tegra/spi.lisp) and the SPI bus with its LSM6DS3H (src/dev/bus/spi).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; No CPU: a controller is made with the six-axis sensor on its chip select
;;;; 0, as the Switch's board has it on SPI4, and reached through its read and
;;;; write functions with byte offsets. The first sequence is the one
;;;; Horizon's Bus sysmodule makes on SPI4 before a transfer (seen in its
;;;; accesses). Expected values from the documents, not from the model: the
;;;; reset values of [T210TRM] 37.3; WHO_AM_I 69h and the reset values of
;;;; [LSM6DS3] 8 Table 16; 1 g at +-2 g from [LSM6DS3H] 4.1 Table 3's 0.061
;;;; mg/LSB, computed here; 30 °C at 16 LSB/°C from 0 at 25 °C (Table 5).

(in-package :dev.soc.tegra)

(defun check (label got want)
  (if (equal got want)
      (format t "ok ~A~%" label)
      (error "FAIL ~A: got ~S, want ~S" label got want)))

(defconstant +all+ #xFFFFFFFF)

;; COMMAND as Horizon writes it: master, CS0 inactive high, chip select by software, 8-bit packets
(defconstant +cmd-cs-on+ #x40600007)      ; CS_SW_VAL 0: CS0 active
(defconstant +cmd-cs-off+ #x40700007)     ; CS_SW_VAL 1: CS0 inactive
(defconstant +txrx+ #x1800)               ; Tx_EN, Rx_EN
(defconstant +pio+ #x80000000)
(defconstant +packed+ #x20)

(defun xfer (c cmd n &rest words)
  "WORDS into the TX FIFO, then a transfer of N packets with COMMAND CMD (and PIO) -> the RX FIFO's words"
  (dolist (w words) (tspi-write c #x108 w +all+))
  (tspi-write c #x24 (- n 1) +all+)
  (tspi-write c #x00 (logior cmd +pio+) +all+)
  (loop repeat (ldb (byte 7 23) (tspi-read c #x14)) collect (tspi-read c #x188)))

(defun reg-read (c reg n)
  "N registers of the sensor from REG, one packet a byte, unpacked, CS held by software -> the bytes"
  (tspi-write c #x00 +cmd-cs-on+ +all+)
  (let ((r (apply #'xfer c (logior +cmd-cs-on+ +txrx+) (+ n 1) (logior #x80 reg) (loop repeat n collect 0))))
    (tspi-write c #x00 +cmd-cs-off+ +all+)
    (cdr r)))

(defun reg-write (c reg v)
  (tspi-write c #x00 +cmd-cs-on+ +all+)
  (xfer c (logior +cmd-cs-on+ +txrx+) 2 reg v)
  (tspi-write c #x00 +cmd-cs-off+ +all+))

(defun test-reset-and-horizon ()
  (let ((c (make-tegra-spi)))
    (tspi-reset c)
    (spi-attach (tspi-bus c) 0 +lsm6ds3h+)
    (check "spi reset: COMMAND, TIMING2, TRANSFER_STATUS, FIFO_STATUS, SPARE_CTLR ([T210TRM] 37.3)"
           (mapcar (lambda (o) (tspi-read c o)) '(#x00 #x0C #x10 #x14 #x190))
           '(#x43D00000 #x20202020 #x00FF0000 #x00400005 #x0FFF0000))
    ;; Horizon's Bus sysmodule on SPI4
    (tspi-write c #x00 #x40008000 +all+)
    (tspi-write c #x04 0 +all+)
    (tspi-write c #x08 0 +all+)
    (tspi-write c #x0C #x20 +all+)
    (tspi-write c #x10 0 +all+)
    (tspi-write c #x00 #x40408007 +all+)
    (tspi-write c #x00 #x40600007 +all+)
    (check "spi: COMMAND reads back, CS0 active by software" (list (tspi-read c 0) (spi-selected (tspi-bus c)))
           '(#x40600007 0))
    (tspi-write c #x14 #xC000 +all+)
    (check "spi: a flush of both FIFOs is done at once: flush bits 0, both FIFOs empty"
           (tspi-read c #x14) #x00400005)
    (tspi-write c #x00 +cmd-cs-off+ +all+)
    (check "spi: CS_SW_VAL at the inactive level deselects" (spi-selected (tspi-bus c)) #xFF)))

(defun test-transfers ()
  (let ((c (make-tegra-spi)))
    (tspi-reset c)
    (spi-attach (tspi-bus c) 0 +lsm6ds3h+)
    (tspi-write c #x0C #x20 +all+)
    (check "lsm6ds3h: WHO_AM_I 69h (the command byte answered FFh)"
           (progn (tspi-write c #x00 +cmd-cs-on+ +all+)
                  (prog1 (xfer c (logior +cmd-cs-on+ +txrx+) 2 #x8F 0)
                    (tspi-write c #x00 +cmd-cs-off+ +all+)))
           '(#xFF #x69))
    (check "spi: the transfer done: PIO clear, RDY, BLOCK_COUNT 2"
           (list (logbitp 31 (tspi-read c 0)) (tspi-read c #x10)) (list nil (logior #x00FF0000 #x40000000 2)))
    (tspi-write c #x10 #x40FF0000 +all+)
    (check "spi: RDY is write one to clear, BLOCK_COUNT read only" (tspi-read c #x10) #x00FF0002)
    (check "lsm6ds3h: reset values: CTRL1_XL, CTRL2_G, CTRL3_C, ..., CTRL9_XL, CTRL10_C ([LSM6DS3] Table 16)"
           (reg-read c #x10 10) '(0 0 #x04 0 0 0 0 0 #x38 #x38))
    (check "lsm6ds3h: powered down: STATUS_REG 0, the accelerometer's Z 0" (reg-read c #x1E 1) '(0))
    (check "lsm6ds3h: powered down: OUTZ_XL 0" (reg-read c #x2C 2) '(0 0))
    (reg-write c #x10 #x40)                         ; CTRL1_XL: 104 Hz, +-2 g
    (check "lsm6ds3h: CTRL1_XL written" (reg-read c #x10 1) '(#x40))
    (check "lsm6ds3h: STATUS_REG: XLDA and TDA" (reg-read c #x1E 1) '(5))
    ;; the temperature and the six outputs in one read (IF_INC): packed, four packets a word
    (let* ((one-g (round 1000000 61)) (temp (* 16 (- 30 25))))
      (tspi-write c #x00 +cmd-cs-on+ +all+)
      (check "lsm6ds3h: a packed read of OUT_TEMP and the outputs: 30 °C, no rotation, 1 g on Z at +-2 g"
             (xfer c (logior +cmd-cs-on+ +txrx+ +packed+) 15 #xA0 0 0 0)
             (list (logior #xFF (ash temp 8))
                   0
                   0
                   (logior (ash (ldb (byte 8 0) one-g) 8) (ash (ldb (byte 8 8) one-g) 16))))
      (tspi-write c #x00 +cmd-cs-off+ +all+))
    (reg-write c #x11 #x40)                         ; CTRL2_G: 104 Hz
    (check "lsm6ds3h: the gyroscope on: GDA too, its outputs 0" (reg-read c #x1E 1) '(7))
    (reg-write c #x10 #x48)                         ; +-4 g
    (check "lsm6ds3h: 1 g at +-4 g (0.122 mg/LSB)" (reg-read c #x2C 2)
           (let ((g (round 1000000 122))) (list (ldb (byte 8 0) g) (ldb (byte 8 8) g))))
    (reg-write c #x0F #x00)
    (check "lsm6ds3h: WHO_AM_I is read only" (reg-read c #x0F 1) '(#x69))
    (reg-write c #x12 #x01)
    (check "lsm6ds3h: SW_RESET: CTRL1_XL and CTRL3_C at their reset values" (reg-read c #x10 3) '(0 0 #x04))
    (reg-write c #x12 #x00)
    (check "lsm6ds3h: IF_INC clear: the address stays" (reg-read c #x0F 2) '(#x69 #x69))
    (reg-write c #x12 #x04)
    ;; a hardware chip select inactive between packets: each byte a command of its own
    (tspi-write c #x0C 0 +all+)
    (check "spi: hardware CS inactive between packets: the read byte is a new command (FFh)"
           (xfer c (logior #x40400007 +txrx+) 2 #x8F 0) '(#xFF #xFF))
    (tspi-write c #x0C #x20 +all+)
    (check "spi: hardware CS active between packets: WHO_AM_I, CS inactive after"
           (list (xfer c (logior #x40400007 +txrx+) 2 #x8F 0) (spi-selected (tspi-bus c))) '((#xFF #x69) #xFF))
    ;; the master pauses on an empty TX FIFO and goes on when it is filled
    (tspi-write c #x00 +cmd-cs-on+ +all+)
    (tspi-write c #x10 #x40FF0000 +all+)
    (tspi-write c #x108 #x8F +all+)
    (tspi-write c #x24 1 +all+)
    (tspi-write c #x00 (logior +cmd-cs-on+ +txrx+ +pio+) +all+)
    (check "spi: paused for the TX FIFO: PIO set, no RDY, one RX word"
           (list (logbitp 31 (tspi-read c 0)) (logbitp 30 (tspi-read c #x10)) (ldb (byte 7 23) (tspi-read c #x14)))
           '(t nil 1))
    (tspi-write c #x108 0 +all+)
    (check "spi: filled, the transfer ends: RDY, BLOCK_COUNT 2, WHO_AM_I received"
           (list (logbitp 31 (tspi-read c 0)) (ldb (byte 16 0) (tspi-read c #x10)) (tspi-read c #x188) (tspi-read c #x188))
           '(nil 2 #xFF #x69))
    (tspi-write c #x00 +cmd-cs-off+ +all+)))

(defun test-status-and-line ()
  (let ((c (make-tegra-spi)))
    (tspi-reset c)
    (tspi-read c #x188)
    (check "spi: a read of the empty RX FIFO: RX_FIFO_UNR and ERR" (logand (tspi-read c #x14) #x1F0) #x110)
    (tspi-write c #x14 #x110 +all+)
    (check "spi: write one to clear them" (tspi-read c #x14) #x00400005)
    (dotimes (i 64) (tspi-write c #x108 i +all+))
    (check "spi: 64 TX words: TX_FIFO_FULL, no room" (logand (tspi-read c #x14) #x7F000C) 8)
    (tspi-write c #x108 0 +all+)
    (check "spi: a 65th: TX_FIFO_OVF and ERR" (logand (tspi-read c #x14) #x1F0) #x180)
    (tspi-write c #x14 (logior #x4000 #x180) +all+)
    (check "spi: the TX flush and the clear" (tspi-read c #x14) #x00400005)
    ;; the line: RDY with IE_RX, not masked
    (tspi-write c #x20 #x20000000 +all+)
    (check "spi: RDY with IE_RX raises the line; no slave: FFh received"
           (let ((r (xfer c (logior #x40600007 #x1000) 1))) (list (dev-irq c) r)) '(1 (#xFF)))
    (tspi-write c #x18C #x20000000 +all+)
    (check "spi: INTR_MASK's RDY masks it" (dev-irq c) 0)
    (tspi-write c #x18C 0 +all+)
    (tspi-write c #x10 #x40000000 +all+)
    (check "spi: RDY cleared, the line drops" (dev-irq c) 0)))

(defun spi-main ()
  (test-reset-and-horizon) (test-transfers) (test-status-and-line)
  nil)

(spi-main)
