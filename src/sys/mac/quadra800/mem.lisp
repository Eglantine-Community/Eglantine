;;;; mem.lisp - Macintosh Quadra 800 32-bit memory map, cycle clock and MC68040 bus hooks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; 32-bit Quadra 800 physical address map:
;;;;   $00000000-$007FFFFF  8 MiB DRAM (overlaid by ROM while VIA1 PA4 = 1)
;;;;   $40800000-$40FFFFFF  1 MiB ROM (mirrored)
;;;;   $50F00000-$50F01FFF  VIA1 (6522, 512-byte register stride, IPL 1)
;;;;   $50F02000-$50F03FFF  VIA2 (6522, 512-byte register stride, IPL 2)
;;;;   $50F04000-$50F05FFF  Z8530 SCC serial stub
;;;;   $50F10000-$50F10FFF  NCR 53C96 SCSI stub
;;;;   $F9000000-$F90FFFFF  DAFB 1 MiB VRAM
;;;;   $F9800000-$F98003FF  DAFB control and RAMDAC CLUT registers

(in-package :sys.mac)

(defun q8-cycles (n)
  "advance the 33 MHz MC68040 clock by N cycles, stepping VIA1/VIA2 timers and display scanlines"
  (declare (type u32 n))
  (setq *cycles* (wrap 64 (+ *cycles* n)))
  (via-tick n)
  (let ((lc (+ *line-cycle* n)))
    (declare (type u32 lc))
    (loop while (>= lc +cycles-per-line+) do
      (setq lc (- lc +cycles-per-line+))
      (let ((next (+ *scanline* 1)))
        (declare (type u16 next))
        (cond
          ((= next +active-lines+)
           (setq *scanline* next)
           ;; 60 Hz VBlank raises VIA1 CA1 (IPL 1) and DAFB VBlank -> VIA2 CA1 (IPL 2)
           (via-raise-ifr 0 +via-irq-ca1+)
           (when (/= (logand *dafb-ctrl* 2) 0)
             (setq *dafb-irq* 1)
             (via-raise-ifr 1 +via-irq-ca1+)))
          ((>= next +lines-per-frame+)
           (setq *scanline* 0
                 *frames* (wrap 64 (+ *frames* 1))
                 *frame-done* 1)
           (dafb-render-frame)
           (q8-frame))
          (t
           (setq *scanline* next)))))
    (setq *line-cycle* lc))
  nil)

(defun q8-rom-byte (off)
  (declare (type u32 off))
  (if (> *rom-size* 0)
      (mem-read 8 (+ +rom+ (mod off *rom-size*)))
      0))

(defun q8-peek8 (a)
  "side-effect-free 8-bit read from 32-bit Quadra 800 address A"
  (declare (type u32 a))
  (cond
    ((and (< a *rom-size*) (= *rom-overlay* 1))
     (mem-read 8 (+ +rom+ a)))
    ((< a *ram-size*)
     (mem-read 8 (+ +ram+ a)))
    ((and (>= a #x40800000) (< a #x41000000))
     (q8-rom-byte (- a #x40800000)))
    ((and (>= a #xF9000000) (< a #xF9100000))
     (mem-read 8 (+ +vram+ (- a #xF9000000))))
    ((and (>= a #xF9800000) (< a #xF9800400))
     (let ((w (dafb-read32 (- a #xF9800000)))
           (sh (* 8 (- 3 (logand a 3)))))
       (declare (type u32 w sh))
       (logand (ash w (- sh)) #xFF)))
    (t 0)))

(defun q8-peek16 (a)
  (declare (type u32 a))
  (logior (ash (q8-peek8 a) 8)
          (q8-peek8 (wrap 32 (+ a 1)))))

(defun q8-peek32 (a)
  (declare (type u32 a))
  (logior (ash (q8-peek16 a) 16)
          (q8-peek16 (wrap 32 (+ a 2)))))

(defun q8-read8 (a)
  (declare (type u32 a))
  (cond
    ((and (< a *rom-size*) (= *rom-overlay* 1))
     (mem-read 8 (+ +rom+ a)))
    ((< a *ram-size*)
     (mem-read 8 (+ +ram+ a)))
    ((and (>= a #x40800000) (< a #x41000000))
     (q8-rom-byte (- a #x40800000)))
    ((and (>= a #x50F00000) (< a #x50F02000))
     (via-read8 0 (logand (ash (- a #x50F00000) -9) #x0F)))
    ((and (>= a #x50F02000) (< a #x50F04000))
     (via-read8 1 (logand (ash (- a #x50F02000) -9) #x0F)))
    ((and (>= a #x50F04000) (< a #x50F06000))
     ;; SCC status stub: TX buffer empty (bit 2 = 1)
     #x04)
    ((and (>= a #x50F10000) (< a #x50F11000))
     ;; NCR 53C96 SCSI stub
     0)
    ((and (>= a #xF9000000) (< a #xF9100000))
     (mem-read 8 (+ +vram+ (- a #xF9000000))))
    ((and (>= a #xF9800000) (< a #xF9800400))
     (let ((w (dafb-read32 (- a #xF9800000)))
           (sh (* 8 (- 3 (logand a 3)))))
       (declare (type u32 w sh))
       (logand (ash w (- sh)) #xFF)))
    (t
     (setq *unmapped* (wrap 32 (+ *unmapped* 1)))
     0)))

(defun q8-read16 (a)
  (declare (type u32 a))
  (cond
    ((and (< (+ a 1) *rom-size*) (= *rom-overlay* 1))
     (logior (ash (mem-read 8 (+ +rom+ a)) 8)
             (mem-read 8 (+ +rom+ a 1))))
    ((< (+ a 1) *ram-size*)
     (logior (ash (mem-read 8 (+ +ram+ a)) 8)
             (mem-read 8 (+ +ram+ a 1))))
    ((and (>= a #xF9000000) (< (+ a 1) #xF9100000))
     (let ((off (- a #xF9000000)))
       (declare (type u32 off))
       (logior (ash (mem-read 8 (+ +vram+ off)) 8)
               (mem-read 8 (+ +vram+ off 1)))))
    (t
     (logior (ash (q8-read8 a) 8)
             (q8-read8 (wrap 32 (+ a 1)))))))

(defun q8-read32 (a)
  (declare (type u32 a))
  (cond
    ((and (< (+ a 3) *rom-size*) (= *rom-overlay* 1))
     (logior (ash (mem-read 8 (+ +rom+ a)) 24)
             (ash (mem-read 8 (+ +rom+ a 1)) 16)
             (ash (mem-read 8 (+ +rom+ a 2)) 8)
             (mem-read 8 (+ +rom+ a 3))))
    ((< (+ a 3) *ram-size*)
     (logior (ash (mem-read 8 (+ +ram+ a)) 24)
             (ash (mem-read 8 (+ +ram+ a 1)) 16)
             (ash (mem-read 8 (+ +ram+ a 2)) 8)
             (mem-read 8 (+ +ram+ a 3))))
    ((and (>= a #xF9000000) (< (+ a 3) #xF9100000))
     (let ((off (- a #xF9000000)))
       (declare (type u32 off))
       (logior (ash (mem-read 8 (+ +vram+ off)) 24)
               (ash (mem-read 8 (+ +vram+ off 1)) 16)
               (ash (mem-read 8 (+ +vram+ off 2)) 8)
               (mem-read 8 (+ +vram+ off 3)))))
    ((and (>= a #xF9800000) (< a #xF9800400) (= (logand a 3) 0))
     (dafb-read32 (- a #xF9800000)))
    (t
     (logior (ash (q8-read16 a) 16)
             (q8-read16 (wrap 32 (+ a 2)))))))

(defun q8-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (cond
    ((< a *ram-size*)
     (mem-write 8 (+ +ram+ a) v))
    ((and (>= a #x50F00000) (< a #x50F02000))
     (via-write8 0 (logand (ash (- a #x50F00000) -9) #x0F) v))
    ((and (>= a #x50F02000) (< a #x50F04000))
     (via-write8 1 (logand (ash (- a #x50F02000) -9) #x0F) v))
    ((and (>= a #x50F04000) (< a #x50F06000))
     nil)
    ((and (>= a #x50F10000) (< a #x50F11000))
     nil)
    ((and (>= a #xF9000000) (< a #xF9100000))
     (mem-write 8 (+ +vram+ (- a #xF9000000)) v))
    ((and (>= a #xF9800000) (< a #xF9800400))
     (dafb-write32 (- a #xF9800000) v))
    (t
     (setq *unmapped* (wrap 32 (+ *unmapped* 1)))))
  nil)

(defun q8-write16 (a v)
  (declare (type u32 a) (type u16 v))
  (cond
    ((< (+ a 1) *ram-size*)
     (mem-write 8 (+ +ram+ a) (logand (ash v -8) #xFF))
     (mem-write 8 (+ +ram+ a 1) (logand v #xFF)))
    ((and (>= a #xF9000000) (< (+ a 1) #xF9100000))
     (let ((off (- a #xF9000000)))
       (declare (type u32 off))
       (mem-write 8 (+ +vram+ off) (logand (ash v -8) #xFF))
       (mem-write 8 (+ +vram+ off 1) (logand v #xFF))))
    (t
     (q8-write8 a (logand (ash v -8) #xFF))
     (q8-write8 (wrap 32 (+ a 1)) (logand v #xFF))))
  nil)

(defun q8-write32 (a v)
  (declare (type u32 a v))
  (cond
    ((< (+ a 3) *ram-size*)
     (mem-write 8 (+ +ram+ a)     (logand (ash v -24) #xFF))
     (mem-write 8 (+ +ram+ a 1)   (logand (ash v -16) #xFF))
     (mem-write 8 (+ +ram+ a 2)   (logand (ash v -8)  #xFF))
     (mem-write 8 (+ +ram+ a 3)   (logand v           #xFF)))
    ((and (>= a #xF9000000) (< (+ a 3) #xF9100000))
     (let ((off (- a #xF9000000)))
       (declare (type u32 off))
       (mem-write 8 (+ +vram+ off)     (logand (ash v -24) #xFF))
       (mem-write 8 (+ +vram+ off 1)   (logand (ash v -16) #xFF))
       (mem-write 8 (+ +vram+ off 2)   (logand (ash v -8)  #xFF))
       (mem-write 8 (+ +vram+ off 3)   (logand v           #xFF))))
    ((and (>= a #xF9800000) (< a #xF9800400) (= (logand a 3) 0))
     (dafb-write32 (- a #xF9800000) v))
    (t
     (q8-write16 a (logand (ash v -16) #xFFFF))
     (q8-write16 (wrap 32 (+ a 2)) (logand v #xFFFF))))
  nil)

;;; ---- M68K bus callbacks (src/isa/m68k/bus.lisp) -------------------------------------

(defun m68k-bus-read8 (a)
  (declare (type u32 a))
  (q8-cycles +bus-clocks+)
  (q8-read8 a))

(defun m68k-bus-read16 (a)
  (declare (type u32 a))
  (q8-cycles +bus-clocks+)
  (q8-read16 a))

(defun m68k-bus-read32 (a)
  (declare (type u32 a))
  (q8-cycles +bus-clocks+)
  (q8-read32 a))

(defun m68k-bus-write8 (a v)
  (declare (type u32 a) (type u8 v))
  (q8-cycles +bus-clocks+)
  (q8-write8 a v)
  nil)

(defun m68k-bus-write16 (a v)
  (declare (type u32 a) (type u16 v))
  (q8-cycles +bus-clocks+)
  (q8-write16 a v)
  nil)

(defun m68k-bus-write32 (a v)
  (declare (type u32 a v))
  (q8-cycles +bus-clocks+)
  (q8-write32 a v)
  nil)

(defun m68k-bus-peek16 (a)
  (declare (type u32 a))
  (q8-peek16 a))

(defun m68k-bus-iack (level ivec)
  (declare (type u8 level) (type u16 ivec) (ignore level))
  ;; Macintosh VIA1 (IPL 1) and VIA2 (IPL 2) use autovectors (25 and 26); guest clears IFR
  (if (= ivec +ivec-autovector+) +ivec-autovector+ ivec))
