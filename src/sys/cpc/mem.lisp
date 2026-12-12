;;;; mem.lisp - Amstrad CPC 128 KiB RAM/ROM banking, PPI/PSG bridge, and Z80 I/O decode.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Z80 I/O decode (high-byte address lines):
;;;;   A15=0, A14=1 (7Fxx): Gate Array write
;;;;   A14=0 (BCxx-BFxx):   MC6845 CRTC (BCxx addr W, BDxx data W, BExx/BFxx data R)
;;;;   A13=0 (DFxx):        Upper ROM select
;;;;   A11=0 (F4xx-F7xx):   Intel 8255A PPI (F4=Port A PSG, F5=Port B VSync, F6=Port C PSG ctrl/kbd, F7=Ctrl)

(in-package :sys.cpc)

(declaim (type (simple-array u8 (16)) *cpc-keys*)
         (type u8 *cpc-urom-sel*))

(defparameter *cpc-keys* (make-array 16 :element-type 'u8 :initial-element #xFF))
(defparameter *cpc-urom-sel* 0)

(defun cpc-io-power-on ()
  (dotimes (i 16) (setf (aref *cpc-keys* i) #xFF))
  (setq *cpc-urom-sel* 0)
  ;; PPI Port B: bit 0 = VSync, bits 3..1 = 111 (Amstrad), bit 4 = 1 (50 Hz), bits 7..5 = 1
  (ppi-set-in 1 #xFE)
  (ppi-set-in 0 #xFF)
  (ay-set-port-a #xFF)
  nil)

(defun cpc-key-row-set (row mask)
  (declare (type u8 row mask))
  (setf (aref *cpc-keys* (logand row #x0F)) mask)
  nil)

(defun cpc-pad-set (player mask)
  "map abstract host pad MASK to CPC joystick row 9 (active-low: 0=Up,1=Down,2=Left,3=Right,4=Fire1,5=Fire2)"
  (declare (type u8 player) (type u16 mask))
  (when (= player 0)
    (let ((j #xFF))
      (declare (type u8 j))
      (when (logbitp 4 mask) (setq j (logand j #xFE)))
      (when (logbitp 5 mask) (setq j (logand j #xFD)))
      (when (logbitp 6 mask) (setq j (logand j #xFB)))
      (when (logbitp 7 mask) (setq j (logand j #xF7)))
      (when (logbitp 0 mask) (setq j (logand j #xEF)))
      (when (logbitp 1 mask) (setq j (logand j #xDF)))
      (setf (aref *cpc-keys* 9) j)))
  nil)

(defun cpc-ram-phys (addr)
  "map 16-bit Z80 address ADDR into 128 KiB RAM according to Gate Array *GA-MMR* bits 2..0"
  (declare (type u16 addr))
  (let ((bank (ash addr -14))
        (off (logand addr #x3FFF))
        (cfg (logand *ga-mmr* 7)))
    (declare (type u8 bank cfg) (type u32 off))
    (let ((pbank
            (case cfg
              (0 bank)
              (1 (if (= bank 3) 7 bank))
              (2 (+ 4 bank))
              (3 (case bank (1 3) (3 7) (t bank)))
              (4 (if (= bank 1) 4 bank))
              (5 (if (= bank 1) 5 bank))
              (6 (if (= bank 1) 6 bank))
              (t (if (= bank 1) 7 bank)))))
      (declare (type u8 pbank))
      (+ (ash pbank 14) off))))

(defun cpc-read8 (addr)
  (declare (type u16 addr))
  (cond
    ((and (< addr #x4000) (not (logbitp 2 *ga-rmr*)) (> *lrom-size* 0))
     (mem-read 8 (+ +lrom+ (mod addr *lrom-size*))))
    ((and (>= addr #xC000) (not (logbitp 3 *ga-rmr*)) (= *cpc-urom-sel* 0) (> *urom-size* 0))
     (mem-read 8 (+ +urom+ (mod (- addr #xC000) *urom-size*))))
    (t (mem-read 8 (+ +ram+ (cpc-ram-phys addr))))))

(defun cpc-write8 (addr v)
  (declare (type u16 addr) (type u8 v))
  (mem-write 8 (+ +ram+ (cpc-ram-phys addr)) v)
  nil)

(defun cpc-psg-bus-update ()
  "service AY-3-8912 bus control driven by PPI Port C bits 7..6 (BDIR, BC1)"
  (let* ((pc (ppi-out-c))
         (op (ash pc -6))
         (krow (logand pc #x0F)))
    (declare (type u8 pc op krow))
    (ay-set-port-a (aref *cpc-keys* krow))
    (case op
      (3 (ay-write-addr (ppi-out-a)))
      (2 (ay-write-data (ppi-out-a)))
      (1 (ppi-set-in 0 (ay-read-data)))
      (t nil)))
  nil)

(defun cpc-update-irq ()
  (setf (z80-irq *cpu*) *ga-irq-req*)
  nil)

;;; ---- Z80 bus callbacks (redefining src/isa/z80/bus.lisp) -------------------------------------

(defun isa.z80::z80-bus-read8 (a)
  (declare (type u32 a))
  (cpc-read8 (logand a #xFFFF)))

(defun isa.z80::z80-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (cpc-write8 (logand a #xFFFF) v)
  nil)

(defun isa.z80::z80-io-read8 (port)
  (declare (type u32 port))
  (let ((hi (logand (ash port -8) #xFF)))
    (declare (type u8 hi))
    (cond
      ;; MC6845 CRTC read (A14=0, A9..A8 = 10/11 -> BExx/BFxx)
      ((and (not (logbitp 6 hi)) (logbitp 1 hi))
       (crtc-read-data))
      ;; Intel 8255A PPI read (A11=0 -> F4xx..F7xx)
      ((not (logbitp 3 hi))
       (let ((p (logand hi 3)))
         (declare (type u8 p))
         (when (= p 1)
           (ppi-set-in 1 (logior #xFE (crtc-vsync-p))))
         (when (= p 0)
           (cpc-psg-bus-update))
         (ppi-read p)))
      (t #xFF))))

(defun isa.z80::z80-io-write8 (port v)
  (declare (type u32 port) (type u8 v))
  (let ((hi (logand (ash port -8) #xFF)))
    (declare (type u8 hi))
    ;; Gate Array (A15=0, A14=1 -> 7Fxx)
    (when (and (not (logbitp 7 hi)) (logbitp 6 hi))
      (ga-write v))
    ;; MC6845 CRTC write (A14=0 -> BCxx addr, BDxx data)
    (when (not (logbitp 6 hi))
      (let ((sel (logand hi 3)))
        (declare (type u8 sel))
        (cond ((= sel 0) (crtc-write-addr v))
              ((= sel 1) (crtc-write-data v)))))
    ;; Upper ROM select (A13=0 -> DFxx)
    (when (not (logbitp 5 hi))
      (setq *cpc-urom-sel* v))
    ;; Intel 8255A PPI write (A11=0 -> F4xx..F7xx)
    (when (not (logbitp 3 hi))
      (let ((p (logand hi 3)))
        (declare (type u8 p))
        (ppi-write p v)
        (when (or (= p 0) (= p 2) (= p 3))
          (cpc-psg-bus-update)))))
  nil)
