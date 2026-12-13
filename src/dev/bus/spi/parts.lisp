;;;; parts.lisp - the SPI parts of the Switch's board, each a kind of the register-addressed slave.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each part is the baseline slave (spi.lisp) with what it adds: the values
;;;; its registers hold after reset, the registers it does not let a master
;;;; write, and the registers that do something.

(in-package :dev.bus.spi)

;;; ---- LSM6DS3H: the console's six-axis sensor -----------------------------------------------------
;;; ST's LSM6DS3H, an accelerometer and gyroscope; the Switch's calibration
;;; names it (CAL0's ConsoleSixAxisSensorModuleType 1, [SWITCHBREW]
;;; "Calibration"). Its datasheet ([LSM6DS3H], DocID028370 Rev 4) was read
;;; only in part (its first 26 pages: the sensitivities of 4.1 Table 3 and
;;; the temperature sensor of 4.3 Table 5); its registers are the
;;; LSM6DS3's ([LSM6DS3], DocID026899 Rev 10, 8 Table 16 and 9), which the
;;; LSM6DS3H shares as far as [LINUXLSM6DSX] drives both (WHO_AM_I 69h, the
;;; CTRL1_XL, CTRL2_G and CTRL3_C fields): that the two maps are the same
;;; beyond that is *(unverified)*. The registers:
;;;
;;;   0Fh WHO_AM_I 69h; 10h CTRL1_XL: ODR_XL (7:4, 0 power-down), FS_XL
;;;       (3:2: 00 +-2 g, 01 +-16 g, 10 +-4 g, 11 +-8 g); 11h CTRL2_G:
;;;       ODR_G (7:4), FS_G (3:2), FS_125 (1); 12h CTRL3_C, reset 04h:
;;;       BOOT (7), BDU (6), IF_INC (2: the address advances in a multiple
;;;       byte access), BLE (1: the MSB at the lower address), SW_RESET (0);
;;;       18h CTRL9_XL and 19h CTRL10_C, reset 38h: the X, Y and Z axes
;;;       enabled (3, 4, 5) of the accelerometer and the gyroscope;
;;;   1Eh STATUS_REG: XLDA (0), GDA (1), TDA (2) new data;
;;;   20h-21h OUT_TEMP, 22h-27h the gyroscope's X, Y, Z, 28h-2Dh the
;;;       accelerometer's: two's complement, the low byte first (BLE 0);
;;;   3Ah-3Dh FIFO_STATUS1-4: FIFO_STATUS2's FIFO_EMPTY is bit 4;
;;;   writable (r/w in Table 16): 01h, 04h, 06h-0Bh, 0Dh, 0Eh, 10h-1Ah, 42h,
;;;       58h-5Fh; a write to any other register is dropped.
;;;
;;; The model's console lies at rest: 1 g on its Z axis, positive, none on
;;; X and Y *(the board's axes are unverified: a console flat on a table is
;;; the model's choice)*, no rotation, 30 °C (TMP451's board temperature,
;;; parts of src/dev/bus/i2c). Sensitivity ([LSM6DS3H] Table 3, LA_So): 0.061,
;;; 0.122, 0.244, 0.488 mg/LSB at +-2, 4, 8, 16 g, so 1 g reads 16393,
;;; 8197, 4098, 2049; the temperature 0 LSB at 25 °C, 16 LSB/°C (Table 5).
;;; No time passes in the part: while a sensor runs (its ODR not 0) its
;;; outputs hold the console's values and STATUS_REG says new data at every
;;; read; a sensor powered down, or an axis disabled, reads 0. SW_RESET
;;; restores every register's reset value and reads 0 again, BOOT reads 0
;;; at once (no trim to reload). Not modelled: the FIFO (it stays empty:
;;; FIFO_STATUS2 10h, FIFO_DATA_OUT 0), the embedded functions' register
;;; bank (FUNC_CFG_ACCESS), BDU's latching, the interrupt pins.

(defconstant +lsm-who-am-i+ #x0F)
(defconstant +lsm-ctrl1-xl+ #x10)
(defconstant +lsm-ctrl2-g+ #x11)
(defconstant +lsm-ctrl3-c+ #x12)
(defconstant +lsm-ctrl9-xl+ #x18)
(defconstant +lsm-ctrl10-c+ #x19)
(defconstant +lsm-status+ #x1E)
(defconstant +lsm-temp-c+ 30)            ; the model's temperature, °C

(defun lsm6ds3h-reset (bus i)
  (declare (type spi-bus bus) (type u32 i))
  (dotimes (k 128) (setf (spi-reg8 bus i k) 0))
  (setf (spi-reg8 bus i +lsm-who-am-i+) #x69
        (spi-reg8 bus i +lsm-ctrl3-c+) #x04
        (spi-reg8 bus i +lsm-ctrl9-xl+) #x38
        (spi-reg8 bus i +lsm-ctrl10-c+) #x38)
  (lsm6ds3h-update bus i)
  nil)

(defun lsm6ds3h-writable-p (reg)
  (declare (type u32 reg))
  (or (= reg #x01) (= reg #x04) (and (>= reg #x06) (<= reg #x0B)) (= reg #x0D) (= reg #x0E)
      (and (>= reg #x10) (<= reg #x1A)) (= reg #x42) (and (>= reg #x58) (<= reg #x5F))))

(defun lsm6ds3h-put16 (bus i reg v)
  "the 16-bit output V at REG and REG + 1, the low byte first unless CTRL3_C's BLE"
  (declare (type spi-bus bus) (type u32 i reg v))
  (let ((ble (logbitp 1 (spi-reg8 bus i +lsm-ctrl3-c+))))
    (setf (spi-reg8 bus i reg) (if ble (ldb (byte 8 8) v) (ldb (byte 8 0) v))
          (spi-reg8 bus i (+ reg 1)) (if ble (ldb (byte 8 0) v) (ldb (byte 8 8) v))))
  nil)

(defun lsm6ds3h-one-g (fs)
  "1 g in LSB at the accelerometer's full scale FS_XL"
  (declare (type u32 fs))
  (cond ((= fs 0) 16393) ((= fs 1) 2049) ((= fs 2) 8197) (t 4098)))

(defun lsm6ds3h-update (bus i)
  "the outputs and STATUS_REG as the controls leave them"
  (declare (type spi-bus bus) (type u32 i))
  (let* ((c1 (spi-reg8 bus i +lsm-ctrl1-xl+)) (c2 (spi-reg8 bus i +lsm-ctrl2-g+))
         (xl (/= (ldb (byte 4 4) c1) 0)) (g (/= (ldb (byte 4 4) c2) 0))
         (en-xl (spi-reg8 bus i +lsm-ctrl9-xl+)))
    (lsm6ds3h-put16 bus i #x20 (if (or xl g) (wrap 16 (* 16 (- +lsm-temp-c+ 25))) 0))
    ;; the gyroscope: no rotation on any axis
    (lsm6ds3h-put16 bus i #x22 0) (lsm6ds3h-put16 bus i #x24 0) (lsm6ds3h-put16 bus i #x26 0)
    ;; the accelerometer: 1 g on Z
    (lsm6ds3h-put16 bus i #x28 0) (lsm6ds3h-put16 bus i #x2A 0)
    (lsm6ds3h-put16 bus i #x2C (if (and xl (logbitp 5 en-xl)) (lsm6ds3h-one-g (ldb (byte 2 2) c1)) 0))
    (setf (spi-reg8 bus i +lsm-status+) (logior (if xl 1 0) (if g 2 0) (if (or xl g) 4 0))
          (spi-reg8 bus i #x3B) #x10))
  nil)

(defun lsm6ds3h-write (bus i reg v)
  (declare (type spi-bus bus) (type u32 i reg v))
  (when (lsm6ds3h-writable-p reg)
    (if (and (= reg +lsm-ctrl3-c+) (logbitp 0 v))
        (lsm6ds3h-reset bus i)
        (progn
          (setf (spi-reg8 bus i reg) (if (= reg +lsm-ctrl3-c+) (logand v #x7E) v))
          (lsm6ds3h-update bus i))))
  nil)

(defun lsm6ds3h-inc (bus i)
  "CTRL3_C's IF_INC"
  (declare (type spi-bus bus) (type u32 i))
  (if (logbitp 2 (spi-reg8 bus i +lsm-ctrl3-c+)) 1 0))
