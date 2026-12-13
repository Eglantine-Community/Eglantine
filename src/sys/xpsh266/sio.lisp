;;;; sio.lisp - the board's Super I/O, a National PC87307: its configuration registers, its RTC with the three banks, its KBC, GPIO and power management.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The chip is the PC87307 *(the BIOS's accesses: index 07h through 2Eh,
;;;; logical devices 0-3, 7 and 8 as [PC87307] numbers them; its SID, C0h,
;;;; is not read)*. [PC87307] 2.1-2.4, Tables 2-2, 2-11 to 2-20:
;;;;
;;;;   2Eh, 2Fh     the index and data registers (the BADDR straps 11b: "PnP
;;;;                Motherboard, Wake in Config state. Index 002Eh")
;;;;   07h          the logical device number (LDN)     20h  SID, C0h
;;;;   21h-24h      SIOC1, SIOC2, the chip select index and data; 27h
;;;;   30h          a device's Activate (bit 0)         60h-63h  its bases
;;;;   70h, 71h     its IRQ and IRQ type                74h, 75h  its DMA
;;;;   F0h-FFh      its own configuration registers
;;;;
;;;; Each device's registers reset to the table's values; the CFG0 strap is 1
;;;; *(unverified: the board's)*: the FDC, the KBC and the RTC wake up
;;;; active. Each device answers at its base while it is active:
;;;;
;;;;   LDN 0  the KBC (src/dev/input/ps2, legacy.lisp's i8042) at 60h and 64h
;;;;   LDN 2  the RTC (src/dev/timer/rtc) at its base (70h) and base + 1: CRA's
;;;;          DV2-0 select the bank of indexes 40h-7Fh ([PC87307] Table 4-3:
;;;;          010b bank 0, 011b bank 1, 100b bank 2). Bank 0's are battery
;;;;          backed RAM (Table 4-7), bank 1 the century (48h) and the upper
;;;;          128 bytes through 50h and 53h (Table 4-8), bank 2 the APC's
;;;;          (Table 4-9: kept; the APC's power events are not described)
;;;;   LDN 7  the GPIO ports (8.1, Table 8-1): a data read gives an
;;;;          output's latch and an input's pin. The latches and pull-ups
;;;;          reset to FFh. An input with no wire reads 1, its pull-up's
;;;;          level. Port 1 bit 5 (GPIO15) drives SMI#: its fall raises an
;;;;          SMI *(unverified: the board's schematic is not at hand; Dell's
;;;;          BIOS copies its SMM handler, drives GPIO15 low and wants it
;;;;          high again, as the handler leaves it)*
;;;;   LDN 8  power management, an index and a data register at its base:
;;;;          FER1 and FER2 reset to FFh (9.2.3, 9.2.4), the others to 0;
;;;;          its registers kept *(a gap: FER1 and FER2 do not gate the
;;;;          devices)*
;;;;
;;;; The FDC (LDN 3), the parallel port (4) and the UARTs (5, 6) are not
;;;; described *(gaps: their ports read all ones, as with no device)*.
;;;; Indexes 0Eh-3Fh are shared by the banks and are dev.timer.rtc's RAM; the
;;;; upper 128 bytes are its RAM at 80h-FFh. dev.timer.rtc reads index 32h as the
;;;; century (QEMU's PC): the PC87307's 32h is RAM *(a gap: kept)*.

(in-package :sys.xpsh266)

(declaim (type (simple-array u8 (2304)) *sio-ldn*) (type (simple-array u8 (32)) *sio-glob*)
         (type (simple-array u8 (64)) *rtc-apc*) (type (simple-array u8 (256)) *pm-regs*)
         (type (simple-array u8 (16)) *gpio*)
         (type u32 *sio-index* *sio-ldn-sel* *rtc-uaddr* *rtc-century* *pm-index*))
(defparameter *sio-ldn* (make-array 2304 :element-type 'u8 :initial-element 0))   ; 9 devices x 256
(defparameter *sio-glob* (make-array 32 :element-type 'u8 :initial-element 0))    ; indexes 00h-1Fh shift: 20h-3Fh
(defparameter *rtc-apc* (make-array 64 :element-type 'u8 :initial-element 0))
(defparameter *pm-regs* (make-array 256 :element-type 'u8 :initial-element 0))
(defparameter *gpio* (make-array 16 :element-type 'u8 :initial-element 0))
(defparameter *sio-index* 0)
(defparameter *sio-ldn-sel* 0)
(defparameter *rtc-uaddr* 0)
(defparameter *rtc-century* 0)
(defparameter *pm-index* 0)

(defun ldn-reg (d i) (declare (type u32 d i)) (aref *sio-ldn* (+ (* d 256) i)))
(defun ldn-set (d i v) (declare (type u32 d i v)) (setf (aref *sio-ldn* (+ (* d 256) i)) (logand v #xFF)) nil)

(defun ldn-active-p (d) (declare (type u32 d)) (logbitp 0 (ldn-reg d #x30)))
(defun ldn-base (d k)
  "device D's base K (0: 60h-61h, 1: 62h-63h)"
  (declare (type u32 d k))
  (logior (ash (ldn-reg d (+ #x60 (* 2 k))) 8) (ldn-reg d (+ #x61 (* 2 k)))))

(defun ldn-defaults (d act b0 b1 irq type dma0 dma1)
  (declare (type u32 d act b0 b1 irq type dma0 dma1))
  (ldn-set d #x30 act)
  (ldn-set d #x60 (ash b0 -8)) (ldn-set d #x61 (logand b0 #xFF))
  (ldn-set d #x62 (ash b1 -8)) (ldn-set d #x63 (logand b1 #xFF))
  (ldn-set d #x70 irq) (ldn-set d #x71 type) (ldn-set d #x74 dma0) (ldn-set d #x75 dma1)
  nil)

(defun sio-reset ()
  "the registers at a hard reset ([PC87307] Tables 2-11 to 2-20); the RTC's banks are battery backed and stay"
  (dotimes (k 2304) (setf (aref *sio-ldn* k) 0))
  (dotimes (k 32) (setf (aref *sio-glob* k) 0))
  (setf (aref *sio-glob* 0) #xC0 (aref *sio-glob* 1) #x04 (aref *sio-glob* 2) #x03)
  (ldn-defaults 0 1 #x60 #x64 1 2 4 4)          ; the KBC: active by CFG0
  (ldn-defaults 1 0 0 0 #x0C 2 4 4)             ; the mouse
  (ldn-defaults 2 1 #x70 0 8 0 4 4)             ; the RTC: active by CFG0
  (ldn-defaults 3 1 #x3F2 0 6 3 2 4)            ; the FDC: active by CFG0
  (ldn-defaults 4 0 #x278 0 7 0 4 4)            ; the parallel port
  (ldn-defaults 5 0 #x2F8 0 3 3 4 4)            ; UART2
  (ldn-defaults 6 0 #x3F8 0 4 3 4 4)            ; UART1
  (ldn-defaults 7 0 0 0 0 0 4 4)                ; GPIO
  (ldn-defaults 8 0 0 0 0 0 4 4)                ; power management
  (dotimes (k 256) (setf (aref *pm-regs* k) 0))
  (setf (aref *pm-regs* 0) #xFF (aref *pm-regs* 1) #xFF)
  ;; per port: data FFh, direction 00h (inputs), output type 00h, pull-up FFh (Table 8-1)
  (dotimes (k 16) (setf (aref *gpio* k) 0))
  (dotimes (k 2) (setf (aref *gpio* (* 4 k)) #xFF (aref *gpio* (+ 3 (* 4 k))) #xFF))
  (setq *gpio15* 1)
  (setq *sio-index* 0 *sio-ldn-sel* 0 *pm-index* 0)
  nil)

(defun sio-cfg-read ()
  (let ((i *sio-index*))
    (declare (type u32 i))
    (cond ((= i 7) *sio-ldn-sel*)
          ((and (>= i #x20) (< i #x30)) (aref *sio-glob* (- i #x20)))
          ((and (>= i #x30) (< *sio-ldn-sel* 9)) (ldn-reg *sio-ldn-sel* i))
          (t 0))))

(defun sio-cfg-write (v)
  "a configuration register written: the read-only ones (SID, 27h, the DMA of the devices without one) keep theirs"
  (declare (type u32 v))
  (let ((i *sio-index*))
    (declare (type u32 i))
    (cond ((= i 7) (setq *sio-ldn-sel* (logand v #xFF)))
          ((and (>= i #x21) (<= i #x24)) (setf (aref *sio-glob* (- i #x20)) (logand v #xFF)))
          ((and (>= i #x30) (< *sio-ldn-sel* 9) (/= i #x75) (not (and (= i #x74) (= (ldn-reg *sio-ldn-sel* #x74) 4))))
           (ldn-set *sio-ldn-sel* i v)
           (when (and (= *sio-ldn-sel* 0) (= i #x30)) (pic-update)))
          (t nil)))
  nil)

;;; ---- the RTC and its banks ----------------------------------------------------------------------

(defun rtc-bank ()
  "the bank CRA's DV2-0 select ([PC87307] Table 4-3): 0, 1, 2, or 3 for the undefined test setting"
  (case (ldb (byte 3 4) (rtc-cmos *rtc* #xA)) (3 1) (4 2) (5 3) (otherwise 0)))

(defun rtc-index-read (i)
  (declare (type u32 i))
  (if (< i #x40)
      (rtc-read *rtc* i)
      (case (rtc-bank)
        (0 (rtc-cmos *rtc* i))
        (1 (cond ((= i #x48) *rtc-century*)
                 ((= i #x50) *rtc-uaddr*)
                 ((= i #x53) (rtc-cmos *rtc* (logior #x80 *rtc-uaddr*)))
                 (t 0)))
        (2 (aref *rtc-apc* (- i #x40)))
        (otherwise #xFF))))

(defun rtc-index-write (i v)
  (declare (type u32 i v))
  (if (< i #x40)
      (rtc-write *rtc* i v)
      (case (rtc-bank)
        (0 (rtc-set-cmos *rtc* i v))
        (1 (cond ((= i #x48) (setq *rtc-century* (logand v #xFF)))
                 ((= i #x50) (setq *rtc-uaddr* (logand v #x7F)))
                 ((= i #x53) (rtc-set-cmos *rtc* (logior #x80 *rtc-uaddr*) v))
                 (t nil)))
        (2 (unless (= i #x42) (setf (aref *rtc-apc* (- i #x40)) (logand v #xFF))))
        (otherwise nil)))
  nil)

(defun rtc-port-read (port)
  "the RTC's index (read/write on the PC87307) or data register"
  (declare (type u32 port))
  (rtc-advance *rtc* (rtc-now))
  (let ((v (if (= port (ldn-base 2 0)) *rtc-index* (rtc-index-read *rtc-index*))))
    (declare (type u32 v))
    (isa-line (ldn-reg 2 #x70) (rtc-line *rtc*))
    v))

(defun rtc-port-write (port v)
  (declare (type u32 port v))
  (if (= port (ldn-base 2 0))
      (setq *rtc-index* (logand v #x7F))
      (rtc-index-write *rtc-index* (logand v #xFF)))
  (isa-line (ldn-reg 2 #x70) (rtc-line *rtc*))
  nil)

;;; ---- the decode ----------------------------------------------------------------------------------

(defun sio-p (port)
  "PORT is the Super I/O's now: its configuration, the active KBC, RTC, GPIO and power management"
  (declare (type u32 port))
  (or (= port #x2E) (= port #x2F)
      (and (or (= port (ldn-base 0 0)) (= port (ldn-base 0 1))) (ldn-active-p 0))
      (and (ldn-active-p 2) (>= port (ldn-base 2 0)) (<= port (+ (ldn-base 2 0) 1)))
      (and (ldn-active-p 7) (/= (ldn-base 7 0) 0) (>= port (ldn-base 7 0)) (< port (+ (ldn-base 7 0) 4)))
      (and (ldn-active-p 7) (/= (ldn-base 7 1) 0) (>= port (ldn-base 7 1)) (< port (+ (ldn-base 7 1) 4)))
      (and (ldn-active-p 8) (/= (ldn-base 8 0) 0) (>= port (ldn-base 8 0)) (<= port (+ (ldn-base 8 0) 1)))))

(defun gpio-slot (port)
  (declare (type u32 port))
  (if (and (>= port (ldn-base 7 0)) (< port (+ (ldn-base 7 0) 4)))
      (- port (ldn-base 7 0))
      (+ 4 (- port (ldn-base 7 1)))))

(declaim (type u32 *gpio15*))
(defparameter *gpio15* 1)                ; GPIO15's level, SMI# (1 high)

(defun gpio-pins (k)
  "port K's (0, 1) pins: an output's latch, an input's level; no input has a wire, so each reads its pull-up's 1"
  (declare (type u32 k))
  (let ((latch (aref *gpio* (* 4 k))) (dir (aref *gpio* (+ 1 (* 4 k)))))
    (declare (type u32 latch dir))
    (logand #xFF (logior (logand latch dir) (lognot dir)))))

(defun gpio-read (slot)
  "a GPIO register: the data registers (slots 0, 4) give the pins, the others their bytes"
  (declare (type u32 slot))
  (if (= (logand slot 3) 0) (gpio-pins (ash slot -2)) (aref *gpio* slot)))

(defun gpio15-sync ()
  "GPIO15 drives SMI#: a fall from high to low raises an SMI (*unverified*, the header)"
  (let ((now (ldb (byte 1 5) (gpio-pins 0))))
    (declare (type u32 now))
    (when (and (= *gpio15* 1) (= now 0)) (setq *smi-pending* 1))
    (setq *gpio15* now))
  nil)

(defun sio-read8 (port)
  (declare (type u32 port))
  (cond ((= port #x2E) *sio-index*)
        ((= port #x2F) (sio-cfg-read))
        ((and (or (= port (ldn-base 0 0)) (= port (ldn-base 0 1))) (ldn-active-p 0))
         (i8042-read (if (= port (ldn-base 0 0)) #x60 #x64)))
        ((and (ldn-active-p 2) (>= port (ldn-base 2 0)) (<= port (+ (ldn-base 2 0) 1))) (rtc-port-read port))
        ((and (ldn-active-p 8) (/= (ldn-base 8 0) 0) (>= port (ldn-base 8 0)) (<= port (+ (ldn-base 8 0) 1)))
         (if (= port (ldn-base 8 0)) *pm-index* (aref *pm-regs* *pm-index*)))
        (t (gpio-read (gpio-slot port)))))

(defun sio-write8 (port v)
  (declare (type u32 port v))
  (cond ((= port #x2E) (setq *sio-index* (logand v #xFF)))
        ((= port #x2F) (sio-cfg-write v))
        ((and (or (= port (ldn-base 0 0)) (= port (ldn-base 0 1))) (ldn-active-p 0))
         (i8042-write (if (= port (ldn-base 0 0)) #x60 #x64) v))
        ((and (ldn-active-p 2) (>= port (ldn-base 2 0)) (<= port (+ (ldn-base 2 0) 1))) (rtc-port-write port v))
        ((and (ldn-active-p 8) (/= (ldn-base 8 0) 0) (>= port (ldn-base 8 0)) (<= port (+ (ldn-base 8 0) 1)))
         (if (= port (ldn-base 8 0))
             (setq *pm-index* (logand v #xFF))
             (setf (aref *pm-regs* *pm-index*) (logand v #xFF))))
        (t (setf (aref *gpio* (gpio-slot port)) (logand v #xFF)) (gpio15-sync)))
  nil)
