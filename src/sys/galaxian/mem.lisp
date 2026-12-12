;;;; mem.lisp - Galaxian-class Z80 64 KiB memory map, latches, watchdog & AY-3-8910 PSG.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.galaxian)

(defun gx-peek8 (a)
  (declare (type u16 a))
  (cond
    ((< a #x4000) (if (> *zrom-size* 0) (mem-read 8 (+ +zrom+ (mod a *zrom-size*))) 0))
    ((and (>= a #x4000) (< a #x4800)) (mem-read 8 (+ +wram+ (- a #x4000))))
    ((and (>= a #x5000) (< a #x5400)) (mem-read 8 (+ +vram+ (- a #x5000))))
    ((and (>= a #x5800) (< a #x5900)) (mem-read 8 (+ +objram+ (- a #x5800))))
    ((= a #x6000) *in-p1*)
    ((= a #x6800) *in-p2*)
    ((= a #x7000) *in-dip*)
    ((= a #x7800) (setq *watchdog-kicks* (wrap 64 (+ *watchdog-kicks* 1))) #xFF)
    ((= a #x8002) (ay-read-data))
    (t #xFF)))

;;; ---- Z80 Bus Callbacks (redefining src/isa/z80/bus.lisp) ---------------------------------------

(defun isa.z80::z80-bus-read8 (a)
  (declare (type u32 a))
  (gx-peek8 (logand a #xFFFF)))

(defun isa.z80::z80-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (let ((z (logand a #xFFFF)))
    (declare (type u16 z))
    (cond
      ((and (>= z #x4000) (< z #x4800)) (mem-write 8 (+ +wram+ (- z #x4000)) v))
      ((and (>= z #x5000) (< z #x5400)) (mem-write 8 (+ +vram+ (- z #x5000)) v))
      ((and (>= z #x5800) (< z #x5900)) (mem-write 8 (+ +objram+ (- z #x5800)) v))
      ((= z #x7001) (setq *nmi-en* (logand v 1)))
      ((= z #x7004) (setq *stars-on* (logand v 1)))
      ((= z #x7006) (setq *flip-x* (logand v 1)))
      ((= z #x7007) (setq *flip-y* (logand v 1)))
      ((= z #x7800) (setq *pitch-reg* v))
      ((= z #x8000) (ay-write-addr v))
      ((= z #x8001) (ay-write-data v))
      (t nil)))
  nil)

(defun isa.z80::z80-io-read8 (port)
  (declare (type u32 port) (ignore port))
  #xFF)

(defun isa.z80::z80-io-write8 (port v)
  (declare (type u32 port) (type u8 v) (ignore port v))
  nil)
