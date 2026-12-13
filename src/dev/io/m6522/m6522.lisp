;;;; m6522.lisp - MOS 6522 Versatile Interface Adapter (VIA).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Multi-instance VIA chip used by BBC Micro (System VIA + User VIA),
;;;; Commodore VIC-20, Apple Macintosh, Acorn Electron/Atom, Vectrex, and
;;;; 6502 arcade boards.
;;;;
;;;; Registers (0h..Fh):
;;;;   0  ORB/IRB   Port B output/input (clears CB1/CB2 IFR flags)
;;;;   1  ORA/IRA   Port A output/input (clears CA1/CA2 IFR flags)
;;;;   2  DDRB      Port B data direction (1=output, 0=input)
;;;;   3  DDRA      Port A data direction (1=output, 0=input)
;;;;   4  T1C-L     Timer 1 counter low (read clears T1 IFR; write sets T1L-L)
;;;;   5  T1C-H     Timer 1 counter high (write loads T1C from T1L, starts T1, clears T1 IFR)
;;;;   6  T1L-L     Timer 1 latch low
;;;;   7  T1L-H     Timer 1 latch high (write clears T1 IFR)
;;;;   8  T2C-L     Timer 2 counter low (read clears T2 IFR; write sets T2L-L)
;;;;   9  T2C-H     Timer 2 counter high (write loads T2C, starts T2, clears T2 IFR)
;;;;   A  SR        Shift register (read/write clears SR IFR)
;;;;   B  ACR       Auxiliary control (bit 6 = T1 free-run, bit 5 = T2 pulse count)
;;;;   C  PCR       Peripheral control (CA1/CA2/CB1/CB2 edge selection)
;;;;   D  IFR       Interrupt flag register (bit 7 = summary IRQ; write 1 clears bits)
;;;;   E  IER       Interrupt enable register (bit 7 = 1 sets bits, 0 clears bits)
;;;;   F  ORA-NH    Port A output/input without CA1/CA2 handshake

(in-package :dev.io.m6522)

(defstruct (via (:conc-name via-))
  (ora 0 :type u8) (orb 0 :type u8)
  (ira #xFF :type u8) (irb #xFF :type u8)
  (ddra 0 :type u8) (ddrb 0 :type u8)
  (t1c #xFFFF :type u16) (t1l #xFFFF :type u16)
  (t2c #xFFFF :type u16) (t2l-lo #xFF :type u8)
  (t1-active 0 :type u8) (t2-active 0 :type u8)
  (sr 0 :type u8) (acr 0 :type u8) (pcr 0 :type u8)
  (ifr 0 :type u8) (ier 0 :type u8)
  (ca1 0 :type u8) (cb1 0 :type u8)
  (irq 0 :type u8))

(defun via-update-irq (v)
  "recompute VIA IRQ line from (IFR & IER & 7Fh)"
  (declare (type via v))
  (let ((act (if (/= (logand (via-ifr v) (via-ier v) #x7F) 0) 1 0)))
    (declare (type u8 act))
    (setf (via-irq v) act)
    act))

(defun via-reset (v)
  "reset MOS 6522 VIA instance V to power-on state"
  (declare (type via v))
  (setf (via-ora v) 0 (via-orb v) 0
        (via-ira v) #xFF (via-irb v) #xFF
        (via-ddra v) 0 (via-ddrb v) 0
        (via-t1c v) #xFFFF (via-t1l v) #xFFFF
        (via-t2c v) #xFFFF (via-t2l-lo v) #xFF
        (via-t1-active v) 0 (via-t2-active v) 0
        (via-sr v) 0 (via-acr v) 0 (via-pcr v) 0
        (via-ifr v) 0 (via-ier v) 0
        (via-ca1 v) 0 (via-cb1 v) 0
        (via-irq v) 0)
  nil)

(defun via-set-in-a (v val)
  (declare (type via v) (type u8 val))
  (setf (via-ira v) val)
  nil)

(defun via-set-in-b (v val)
  (declare (type via v) (type u8 val))
  (setf (via-irb v) val)
  nil)

(defun via-out-a (v)
  "effective Port A pin levels (output bits from ORA, input bits pulled high via IRA)"
  (declare (type via v))
  (logior (logand (via-ora v) (via-ddra v))
          (logand (via-ira v) (logxor #xFF (via-ddra v)))))

(defun via-out-b (v)
  "effective Port B pin levels"
  (declare (type via v))
  (logior (logand (via-orb v) (via-ddrb v))
          (logand (via-irb v) (logxor #xFF (via-ddrb v)))))

(defun via-irq-p (v)
  (declare (type via v))
  (via-irq v))

(defun via-ca1-edge (v level)
  "drive external CA1 pin to LEVEL (0/1); latches IFR bit 1 on matching PCR bit 0 edge"
  (declare (type via v) (type u8 level))
  (let ((lvl (if (/= level 0) 1 0))
        (prev (via-ca1 v))
        (rising (if (logbitp 0 (via-pcr v)) 1 0)))
    (declare (type u8 lvl prev rising))
    (setf (via-ca1 v) lvl)
    (when (and (/= lvl prev) (= lvl rising))
      (setf (via-ifr v) (logior (via-ifr v) #x02))
      (via-update-irq v)))
  nil)

(defun via-cb1-edge (v level)
  "drive external CB1 pin to LEVEL (0/1); latches IFR bit 4 on matching PCR bit 4 edge"
  (declare (type via v) (type u8 level))
  (let ((lvl (if (/= level 0) 1 0))
        (prev (via-cb1 v))
        (rising (if (logbitp 4 (via-pcr v)) 1 0)))
    (declare (type u8 lvl prev rising))
    (setf (via-cb1 v) lvl)
    (when (and (/= lvl prev) (= lvl rising))
      (setf (via-ifr v) (logior (via-ifr v) #x10))
      (via-update-irq v)))
  nil)

(defun via-read (v reg)
  "read MOS 6522 register REG (0..15)"
  (declare (type via v) (type u8 reg))
  (case (logand reg #x0F)
    (0 (setf (via-ifr v) (logand (via-ifr v) #xE7)) ; clear CB1/CB2
       (via-update-irq v)
       (via-out-b v))
    (1 (setf (via-ifr v) (logand (via-ifr v) #xFC)) ; clear CA1/CA2
       (via-update-irq v)
       (via-out-a v))
    (2 (via-ddrb v))
    (3 (via-ddra v))
    (4 (setf (via-ifr v) (logand (via-ifr v) #xBF)) ; clear T1 flag
       (via-update-irq v)
       (logand (via-t1c v) #xFF))
    (5 (logand (ash (via-t1c v) -8) #xFF))
    (6 (logand (via-t1l v) #xFF))
    (7 (logand (ash (via-t1l v) -8) #xFF))
    (8 (setf (via-ifr v) (logand (via-ifr v) #xDF)) ; clear T2 flag
       (via-update-irq v)
       (logand (via-t2c v) #xFF))
    (9 (logand (ash (via-t2c v) -8) #xFF))
    (10 (setf (via-ifr v) (logand (via-ifr v) #xFB))
        (via-update-irq v)
        (via-sr v))
    (11 (via-acr v))
    (12 (via-pcr v))
    (13 (let ((raw (logand (via-ifr v) #x7F)))
          (declare (type u8 raw))
          (if (= (via-irq v) 1) (logior raw #x80) raw)))
    (14 (logior #x80 (logand (via-ier v) #x7F)))
    (t (via-out-a v))))

(defun via-write (v reg val)
  "write VAL to MOS 6522 register REG (0..15)"
  (declare (type via v) (type u8 reg val))
  (case (logand reg #x0F)
    (0 (setf (via-orb v) val
             (via-ifr v) (logand (via-ifr v) #xE7))
       (via-update-irq v))
    (1 (setf (via-ora v) val
             (via-ifr v) (logand (via-ifr v) #xFC))
       (via-update-irq v))
    (2 (setf (via-ddrb v) val))
    (3 (setf (via-ddra v) val))
    (4 (setf (via-t1l v) (logior (logand (via-t1l v) #xFF00) val)))
    (5 (let ((nl (logior (logand (via-t1l v) #x00FF) (ash val 8))))
         (declare (type u16 nl))
         (setf (via-t1l v) nl
               (via-t1c v) nl
               (via-t1-active v) 1
               (via-ifr v) (logand (via-ifr v) #xBF))
         (via-update-irq v)))
    (6 (setf (via-t1l v) (logior (logand (via-t1l v) #xFF00) val)))
    (7 (setf (via-t1l v) (logior (logand (via-t1l v) #x00FF) (ash val 8))
             (via-ifr v) (logand (via-ifr v) #xBF))
       (via-update-irq v))
    (8 (setf (via-t2l-lo v) val))
    (9 (setf (via-t2c v) (logior (via-t2l-lo v) (ash val 8))
             (via-t2-active v) 1
             (via-ifr v) (logand (via-ifr v) #xDF))
       (via-update-irq v))
    (10 (setf (via-sr v) val
              (via-ifr v) (logand (via-ifr v) #xFB))
        (via-update-irq v))
    (11 (setf (via-acr v) val))
    (12 (setf (via-pcr v) val))
    (13 (setf (via-ifr v) (logand (via-ifr v) (logxor #x7F (logand val #x7F))))
        (via-update-irq v))
    (14 (let ((bits (logand val #x7F)))
          (declare (type u8 bits))
          (if (logbitp 7 val)
              (setf (via-ier v) (logior (via-ier v) bits))
              (setf (via-ier v) (logand (via-ier v) (logxor #x7F bits))))
          (via-update-irq v)))
    (t (setf (via-ora v) val)))
  nil)

(defun via-step (v cycles)
  "advance MOS 6522 Timer 1 and Timer 2 by CYCLES phi2 clocks"
  (declare (type via v) (type u32 cycles))
  ;; Timer 1 (counts continuously; reloads from T1L on underflow, raises IFR bit 6 when active)
  (let ((c1 (via-t1c v)))
    (declare (type u32 c1))
    (if (< c1 cycles)
        (let* ((rem (- cycles (+ c1 1)))
               (per (+ (via-t1l v) 1)))
          (declare (type u32 rem per))
          (when (= (via-t1-active v) 1)
            (setf (via-ifr v) (logior (via-ifr v) #x40))
            (unless (logbitp 6 (via-acr v))
              (setf (via-t1-active v) 0))
            (via-update-irq v))
          (setf (via-t1c v) (wrap 16 (- (- per 1) (mod rem per)))))
        (setf (via-t1c v) (wrap 16 (- c1 cycles)))))
  ;; Timer 2 (counts phi2 when ACR bit 5 = 0; one-shot IRQ on underflow)
  (unless (logbitp 5 (via-acr v))
    (let ((c2 (via-t2c v)))
      (declare (type u32 c2))
      (if (< c2 cycles)
          (progn
            (when (= (via-t2-active v) 1)
              (setf (via-ifr v) (logior (via-ifr v) #x20)
                    (via-t2-active v) 0)
              (via-update-irq v))
            (setf (via-t2c v) (wrap 16 (- (+ c2 #x10000) (logand cycles #xFFFF)))))
          (setf (via-t2c v) (wrap 16 (- c2 cycles))))))
  nil)
