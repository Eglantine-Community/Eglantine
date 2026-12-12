;;;; mem.lisp - TI-99/4A 16-bit memory map, TMS9918A/SN76489/TMS5220 & TMS9901 CRU wiring.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; TI-99/4A TMS9900 memory map:
;;;;   0000h-1FFFh   8 KiB Console ROM
;;;;   2000h-3FFFh   8 KiB Low Expansion RAM
;;;;   4000h-5FFFh   8 KiB DSR Expansion ROM
;;;;   6000h-7FFFh   8 KiB Banked Cartridge ROM (writes select bank (addr>>1) & 7)
;;;;   8000h-83FFh 256 B   16-bit Scratchpad RAM (mirrored 4x)
;;;;   8400h-87FFh   W     TMS9919 / SN76489 PSG
;;;;   8800h-8BFFh   R     TMS9918A VDP (bit 1=0 Data, bit 1=1 Status)
;;;;   8C00h-8FFFh   W     TMS9918A VDP (bit 1=0 Data, bit 1=1 Control/Address)
;;;;   9000h-93FFh   R     TMS5220 Speech Synthesizer status
;;;;   9400h-97FFh   W     TMS5220 Speech Synthesizer command / FIFO
;;;;   A000h-FFFFh  24 KiB High Expansion RAM

(in-package :sys.ti99)

(declaim (type (simple-array u8 (8)) *ti99-kbd*)
         (type (simple-array u8 (512)) *ti99-cru*))

(defparameter *ti99-kbd* (make-array 8 :element-type 'u8 :initial-element #xFF))
(defparameter *ti99-cru* (make-array 512 :element-type 'u8 :initial-element 0))

(defun ti99-mem-power-on ()
  (dotimes (i 8) (setf (aref *ti99-kbd* i) #xFF))
  (dotimes (i 512) (setf (aref *ti99-cru* i) 0))
  (setq *vdp-irq-en* 1 *kbd-col* 0 *cart-bank* 0)
  nil)

(defun ti99-key-set (col row pressed)
  "set TI-99/4A keyboard matrix key at COL (0..7) ROW (0..7) active-low"
  (declare (type u8 col row pressed))
  (let* ((c (logand col 7))
         (m (ash 1 (logand row 7)))
         (cur (aref *ti99-kbd* c)))
    (declare (type u8 c m cur))
    (setf (aref *ti99-kbd* c)
          (if (/= pressed 0)
              (logand cur (logxor m #xFF))
              (logior cur m))))
  nil)

(defun ti99-read8 (addr)
  (declare (type u32 addr))
  (let ((a (logand addr #xFFFF)))
    (declare (type u32 a))
    (cond
      ((< a #x2000) (mem-read 8 (+ +console-rom+ a)))
      ((< a #x4000) (mem-read 8 (+ +low-ram+ (- a #x2000))))
      ((< a #x6000) (mem-read 8 (+ +dsr-rom+ (- a #x4000))))
      ((< a #x8000)
       (if (> *cart-size* 0)
           (let ((off (+ (ash *cart-bank* 13) (- a #x6000))))
             (declare (type u32 off))
             (mem-read 8 (+ +cart-rom+ (mod off *cart-size*))))
           #xFF))
      ((< a #x8400) (mem-read 8 (+ +scratch-ram+ (logand a #xFF))))
      ((and (>= a #x8800) (< a #x8C00))
       (if (= (logand a 2) 0)
           (tms-read-data)
           (tms-read-status)))
      ((and (>= a #x9000) (< a #x9400))
       (tms5220-read-status))
      ((>= a #xA000) (mem-read 8 (+ +high-ram+ (- a #xA000))))
      (t #xFF))))

(defun ti99-write8 (addr v)
  (declare (type u32 addr) (type u8 v))
  (let ((a (logand addr #xFFFF)))
    (declare (type u32 a))
    (cond
      ((and (>= a #x2000) (< a #x4000))
       (mem-write 8 (+ +low-ram+ (- a #x2000)) v))
      ((and (>= a #x6000) (< a #x8000))
       (when (> *cart-size* #x2000)
         (setq *cart-bank* (logand (ash (- a #x6000) -1) 7))))
      ((and (>= a #x8000) (< a #x8400))
       (mem-write 8 (+ +scratch-ram+ (logand a #xFF)) v))
      ((and (>= a #x8400) (< a #x8800))
       (sn-write v))
      ((and (>= a #x8C00) (< a #x9000))
       (if (= (logand a 2) 0)
           (tms-write-data v)
           (tms-write-ctrl v)))
      ((and (>= a #x9400) (< a #x9800))
       (tms5220-write v))
      ((>= a #xA000)
       (mem-write 8 (+ +high-ram+ (- a #xA000)) v))))
  nil)

(defun ti99-peek16 (addr)
  (declare (type u32 addr))
  (let ((ea (logand addr #xFFFE)))
    (declare (type u32 ea))
    (logior (ash (ti99-read8 ea) 8)
            (ti99-read8 (+ ea 1)))))

;;; ---- TMS9900 Bus & CRU Callbacks (redefining src/isa/tms9900/bus.lisp) -------------------

(defun isa.tms9900::tms9900-read8 (a)
  (declare (type u32 a))
  (ti99-read8 a))

(defun isa.tms9900::tms9900-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (ti99-write8 a v)
  nil)

(defun isa.tms9900::tms9900-read16 (a)
  (declare (type u32 a))
  (let ((ea (logand a #xFFFE)))
    (declare (type u32 ea))
    (logior (ash (ti99-read8 ea) 8)
            (ti99-read8 (+ ea 1)))))

(defun isa.tms9900::tms9900-write16 (a v)
  (declare (type u32 a) (type u16 v))
  (let ((ea (logand a #xFFFE)))
    (declare (type u32 ea))
    (ti99-write8 ea (logand (ash v -8) #xFF))
    (ti99-write8 (+ ea 1) (logand v #xFF)))
  nil)

(defun isa.tms9900::tms9900-cru-read (bit-addr)
  (declare (type u32 bit-addr))
  (let ((b (logand bit-addr #xFFF)))
    (declare (type u32 b))
    (cond
      ((= b 2) ; TMS9901 VDP /INT line (active low)
       (if (/= (tms-irq-p) 0) 0 1))
      ((and (>= b 3) (<= b 10)) ; TMS9901 keyboard row inputs (active low)
       (let ((row (- b 3)))
         (declare (type u32 row))
         (logand (ash (aref *ti99-kbd* *kbd-col*) (- (the s32 row))) 1)))
      (t
       (let ((idx (ash b -3)) (sh (logand b 7)))
         (declare (type u32 idx sh))
         (logand (ash (aref *ti99-cru* idx) (- (the s32 sh))) 1))))))

(defun isa.tms9900::tms9900-cru-write (bit-addr val)
  (declare (type u32 bit-addr) (type u8 val))
  (let ((b (logand bit-addr #xFFF))
        (v (logand val 1)))
    (declare (type u32 b) (type u8 v))
    (cond
      ((= b 2) (setq *vdp-irq-en* v))
      ((and (>= b 18) (<= b 20))
       (let ((mask (ash 1 (- b 18))))
         (declare (type u8 mask))
         (setq *kbd-col*
               (if (/= v 0)
                   (logior *kbd-col* mask)
                   (logand *kbd-col* (logxor mask #xFF))))))
      (t
       (let* ((idx (ash b -3))
              (mask (ash 1 (logand b 7)))
              (cur (aref *ti99-cru* idx)))
         (declare (type u32 idx mask cur))
         (setf (aref *ti99-cru* idx)
               (if (/= v 0) (logior cur mask) (logand cur (logxor mask #xFF))))))))
  nil)
