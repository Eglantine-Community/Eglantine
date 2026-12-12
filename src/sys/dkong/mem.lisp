;;;; mem.lisp - TKG4 Z80 64 KiB memory map, i8255A PPI, controls, DIPs and latches.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.dkong)

(defun dk-set-inputs (p1 p2 sys dip)
  (declare (type u8 p1 p2 sys dip))
  (setq *in-p1* p1 *in-p2* p2 *in-sys* sys *in-dip* dip)
  nil)

(defun dk-peek8 (a)
  (declare (type u16 a))
  (cond
    ((< a #x4000) (if (> *zrom-size* 0) (mem-read 8 (+ +zrom+ (mod a *zrom-size*))) 0))
    ((and (>= a #x6000) (< a #x7000)) (mem-read 8 (+ +wram+ (- a #x6000))))
    ((and (>= a #x7000) (< a #x7400)) (mem-read 8 (+ +oam+ (logand a #x3FF))))
    ((and (>= a #x7400) (< a #x7800)) (mem-read 8 (+ +vram+ (logand a #x3FF))))
    ((and (>= a #x7800) (< a #x7804)) (ppi-read (logand a 3)))
    ((= a #x7C00) *in-p1*)
    ((= a #x7C80) *in-p2*)
    ((= a #x7D00) *in-sys*)
    ((= a #x7D80) *in-dip*)
    (t #xFF)))

;;; ---- Z80 Bus Callbacks (redefining src/isa/z80/bus.lisp) ---------------------------------------

(defun isa.z80::z80-bus-read8 (a)
  (declare (type u32 a))
  (dk-peek8 (logand a #xFFFF)))

(defun isa.z80::z80-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (let ((z (logand a #xFFFF)))
    (declare (type u16 z))
    (cond
      ((and (>= z #x6000) (< z #x7000)) (mem-write 8 (+ +wram+ (- z #x6000)) v))
      ((and (>= z #x7000) (< z #x7400)) (mem-write 8 (+ +oam+ (logand z #x3FF)) v))
      ((and (>= z #x7400) (< z #x7800)) (mem-write 8 (+ +vram+ (logand z #x3FF)) v))
      ((and (>= z #x7800) (< z #x7804))
       (ppi-write (logand z 3) v)
       (when (= (logand z 3) 0) (dk-sound-latch v)))
      ((= z #x7C00) (dk-sound-latch v))
      ((and (>= z #x7D00) (<= z #x7D07))
       (dk-discrete-trigger (if (/= (logand v 1) 0) (ash 1 (logand z 7)) 0))
       (when (= z #x7D05) (setf (mcs48-t0 *mcu*) (logand v 1))))
      ((= z #x7D82) (setq *flip-screen* (logand v 1)))
      ((= z #x7D84) (setq *nmi-en* (logand v 1)))
      ((or (= z #x7D85) (= z #x7D86) (= z #x7D87))
       (setq *pal-bank* (logand v 3)))
      (t nil)))
  nil)

(defun isa.z80::z80-io-read8 (port)
  (declare (type u32 port) (ignore port))
  #xFF)

(defun isa.z80::z80-io-write8 (port v)
  (declare (type u32 port) (type u8 v) (ignore port v))
  nil)
