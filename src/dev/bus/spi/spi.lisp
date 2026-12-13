;;;; spi.lisp - an SPI bus of register-addressed slaves: chip select, a command byte, data bytes, chip deselect.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; SPI is a full-duplex shift register between a master and the slave
;;;; whose chip select (CS) it holds active: each clock moves a bit out on
;;;; MOSI and one in on MISO, so each byte the master sends is answered by
;;;; one the slave sends ([T210TRM] 37.1, "Master Mode Port Configuration").
;;;; What the bytes mean is the slave's: SPI has no addresses of its own.
;;;;
;;;; The slaves of this bus are register-addressed in the way ST's MEMS
;;;; sensors are ([LSM6DS3] 6.2, "SPI bus interface"), the baseline slave:
;;;; the first byte after CS goes active is a command, its bit 7 RW (1 a
;;;; read) and bits 6:0 a register address; each byte after it writes the
;;;; register at the address (a write) or is answered with it (a read),
;;;; the address then advancing when the part says so (a part's
;;;; auto-increment bit); CS going inactive ends the command. While the
;;;; command byte is sent the slave does not drive MISO yet ("the chip will
;;;; drive SDO at the start of bit 8"), nor during a write: the master then
;;;; reads FFh, a line left high *(unverified: the level of an undriven
;;;; MISO is the board's)*. A chip select with no slave reads FFh too.
;;;;
;;;; A part (a sensor) is a kind of this slave: its reset values, its
;;;; registers that cannot be written, its registers that do something when
;;;; written (parts.lisp). Each slave has 128 registers of 8 bits. The bus
;;;; has four chip selects, the most Tegra's controller drives ([T210TRM]
;;;; 37.1: "Maximum 4-chip support"). Time on the bus is the controller's to
;;;; describe. With --log 2 each command is said when CS goes inactive: the
;;;; chip select, the command and the first 8 data bytes.

(in-package :dev.bus.spi)

(defconstant +spi-slaves+ 4)

;; the parts: which baseline slave a slave is a kind of
(defconstant +spi-none+ 0)               ; nothing on this chip select
(defconstant +spi-generic+ 1)            ; 8-bit registers, nothing else
(defconstant +lsm6ds3h+ 2)               ; ST LSM6DS3H: an accelerometer and gyroscope

(defstruct (spi-bus (:conc-name spi-))
  (kind (make-array +spi-slaves+ :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (4)))
  (mem (make-array (* +spi-slaves+ 128) :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (512)))         ; each slave's registers
  (ptr (make-array +spi-slaves+ :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (4)))           ; its register address
  (selected #xFF :type (unsigned-byte 8))                ; the chip select active, #xFF none
  (first 0 :type (unsigned-byte 8))                      ; 1 while the next byte is the command
  (dir 0 :type (unsigned-byte 8))                        ; the command's: 0 write, 1 read
  ;; the command as --log 2 says it: its command byte, the data bytes' count, the first 8
  (log-cmd 0 :type (unsigned-byte 32))
  (log-n 0 :type (unsigned-byte 32))
  (log-bytes 0 :type (unsigned-byte 64)))

(defmacro spi-reg8 (bus i reg)
  "8-bit register REG of the slave on chip select I (a place)"
  `(aref (spi-mem ,bus) (+ (* ,i 128) (logand ,reg #x7F))))

(defun spi-attach (bus cs kind)
  "a slave of KIND on chip select CS (0-3) of BUS, at its reset values"
  (declare (type spi-bus bus) (type u32 cs kind))
  (when (< cs +spi-slaves+)
    (setf (aref (spi-kind bus) cs) kind (aref (spi-ptr bus) cs) 0)
    (dotimes (k 128) (setf (spi-reg8 bus cs k) 0))
    (spi-slave-reset bus cs kind))
  nil)

(defun spi-slave-reset (bus i kind)
  (declare (type spi-bus bus) (type u32 i kind))
  (when (= kind +lsm6ds3h+) (lsm6ds3h-reset bus i))
  nil)

(defun spi-log-flush (bus)
  "with --log 2: the command that ends (its first 8 data bytes, the first in bits 7:0)"
  (declare (type spi-bus bus))
  (when (and (/= (spi-selected bus) #xFF) (= (spi-first bus) 0))
    (if (= (spi-dir bus) 1)
        (say 2 "spi: cs" (udec (spi-selected bus)) " read " (hex (logand (spi-log-cmd bus) #x7F) 2) "h, "
             (udec (spi-log-n bus)) " bytes " (hex (spi-log-bytes bus) 16))
        (say 2 "spi: cs" (udec (spi-selected bus)) " write " (hex (logand (spi-log-cmd bus) #x7F) 2) "h, "
             (udec (spi-log-n bus)) " bytes " (hex (spi-log-bytes bus) 16))))
  (setf (spi-log-n bus) 0 (spi-log-bytes bus) 0)
  nil)

(defun spi-select (bus cs)
  "chip select CS (0-3) goes active: a command begins (one already active ends first)"
  (declare (type spi-bus bus) (type u32 cs))
  (unless (= (spi-selected bus) cs)
    (spi-deselect bus)
    (when (< cs +spi-slaves+)
      (setf (spi-selected bus) cs (spi-first bus) 1)))
  nil)

(defun spi-deselect (bus)
  "the active chip select goes inactive: the command ends"
  (declare (type spi-bus bus))
  (when (>= *fmt-verbose* 2) (spi-log-flush bus))
  (setf (spi-selected bus) #xFF (spi-first bus) 0)
  nil)

(defun spi-xfer (bus b)
  "a byte shifted out to the active slave (MOSI) -> the byte shifted in from it (MISO)"
  (declare (type spi-bus bus) (type u32 b))
  (let ((i (spi-selected bus)))
    (if (or (= i #xFF) (= (aref (spi-kind bus) i) +spi-none+))
        #xFF
        (let ((kind (aref (spi-kind bus) i)))
          (if (= (spi-first bus) 1)
              (progn
                (setf (spi-first bus) 0 (spi-dir bus) (if (logbitp 7 b) 1 0)
                      (aref (spi-ptr bus) i) (logand b #x7F) (spi-log-cmd bus) (logand b #xFF))
                #xFF)
              (let* ((reg (aref (spi-ptr bus) i))
                     (r (if (= (spi-dir bus) 1)
                            (spi-reg8 bus i reg)
                            (progn (spi-slave-write bus i kind reg (logand b #xFF)) #xFF))))
                (when (>= *fmt-verbose* 2)
                  (when (< (spi-log-n bus) 8)
                    (setf (spi-log-bytes bus)
                          (logior (spi-log-bytes bus)
                                  (ash (if (= (spi-dir bus) 1) r (logand b #xFF)) (* 8 (spi-log-n bus))))))
                  (setf (spi-log-n bus) (+ (spi-log-n bus) 1)))
                (when (= (spi-slave-inc bus i kind) 1)
                  (setf (aref (spi-ptr bus) i) (logand (+ reg 1) #x7F)))
                r))))))

(defun spi-slave-write (bus i kind reg v)
  "register REG of slave I, of KIND, written with V: what the part keeps and does"
  (declare (type spi-bus bus) (type u32 i kind reg v))
  (if (= kind +lsm6ds3h+)
      (lsm6ds3h-write bus i reg v)
      (setf (spi-reg8 bus i reg) v))
  nil)

(defun spi-slave-inc (bus i kind)
  "1 when slave I, of KIND, advances its address after a data byte"
  (declare (type spi-bus bus) (type u32 i kind))
  (if (= kind +lsm6ds3h+) (lsm6ds3h-inc bus i) 1))
