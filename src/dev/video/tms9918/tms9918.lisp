;;;; tms9918.lisp - Texas Instruments TMS9918A / TMS9928A Video Display Processor.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Shared VDP used by MSX1, ColecoVision, SG-1000/SC-3000, TI-99/4A and other
;;;; classic Z80/9900 systems:
;;;; - 16 KiB private VRAM, auto-incrementing 14-bit address pointer, 2-byte
;;;;   control/address latch and read-ahead buffer;
;;;; - 8 write-only registers (R0..R7) and status register (bit 7 = F frame flag,
;;;;   bit 6 = 5S fifth sprite on a scanline, bit 5 = C sprite collision, bits
;;;;   4..0 = fifth sprite index);
;;;; - Graphics I (Mode 0), Text (Mode 1, 40x24), Graphics II (Mode 2, 3-third
;;;;   bitmap/tile), and Multicolor (Mode 3, 64x48);
;;;; - 32 hardware sprites (8x8 or 16x16, 1x or 2x magnified, early clock,
;;;;   4-sprites-per-scanline limit, Y = D0h terminator) into a 256x192 #x00RRGGBB
;;;;   framebuffer.

(in-package :dev.video.tms9918)

(defconstant +tms-w+ 256)
(defconstant +tms-h+ 192)

(declaim (type (simple-array u8 (16384)) *tms-vram*)
         (type (simple-array u8 (8)) *tms-regs*)
         (type (simple-array u8 (256)) *tms-spr-hit*)
         (type (simple-array u32 (16)) *tms-palette*)
         (type (simple-array u32 (49152)) *tms-fb*)
         (type u16 *tms-addr*)
         (type u8 *tms-latch* *tms-latch-hi* *tms-read-buf* *tms-status*))

(defparameter *tms-vram* (make-array 16384 :element-type 'u8 :initial-element 0))
(defparameter *tms-regs* (make-array 8 :element-type 'u8 :initial-element 0))
(defparameter *tms-spr-hit* (make-array 256 :element-type 'u8 :initial-element 0))
(defparameter *tms-fb* (make-array 49152 :element-type 'u32 :initial-element 0))
(defparameter *tms-addr* 0)
(defparameter *tms-latch* 0)
(defparameter *tms-latch-hi* 0)
(defparameter *tms-read-buf* 0)
(defparameter *tms-status* 0)

;; TMS9918A 16-colour palette (#x00RRGGBB)
(defparameter *tms-palette*
  (make-array 16 :element-type 'u32
              :initial-contents '(#x000000 #x000000 #x21C842 #x5EDC78
                                  #x5455ED #x7D76FC #xD4524D #x42EBF5
                                  #xFC5554 #xFF7978 #xD4C154 #xE6CE80
                                  #x21B03B #xC95BBA #xCCCCCC #xFFFFFF)))

(defun tms-reset ()
  "reset TMS9918A registers, VRAM, status and framebuffer"
  (dotimes (i 16384) (setf (aref *tms-vram* i) 0))
  (dotimes (i 8) (setf (aref *tms-regs* i) 0))
  (dotimes (i 49152) (setf (aref *tms-fb* i) 0))
  (setq *tms-addr* 0 *tms-latch* 0 *tms-latch-hi* 0
        *tms-read-buf* 0 *tms-status* 0)
  nil)

(defun tms-read-data ()
  "read VRAM data port (port 0): return read-ahead buffer, fetch next byte, increment address"
  (let ((v *tms-read-buf*))
    (declare (type u8 v))
    (setq *tms-read-buf* (aref *tms-vram* (logand *tms-addr* #x3FFF))
          *tms-addr* (logand (+ *tms-addr* 1) #x3FFF)
          *tms-latch-hi* 0)
    v))

(defun tms-write-data (v)
  "write VRAM data port (port 0): store V at VRAM[*tms-addr*], update read-ahead, increment address"
  (declare (type u8 v))
  (setf (aref *tms-vram* (logand *tms-addr* #x3FFF)) v)
  (setq *tms-read-buf* v
        *tms-addr* (logand (+ *tms-addr* 1) #x3FFF)
        *tms-latch-hi* 0)
  nil)

(defun tms-read-status ()
  "read VDP status port (port 1): return status and clear F, 5S, C flags and write latch"
  (let ((s *tms-status*))
    (declare (type u8 s))
    (setq *tms-status* (logand s #x1F)
          *tms-latch-hi* 0)
    s))

(defun tms-write-ctrl (v)
  "write VDP control port (port 1): 2-byte address setup or register write"
  (declare (type u8 v))
  (if (= *tms-latch-hi* 0)
      (setq *tms-latch* v *tms-latch-hi* 1)
      (progn
        (setq *tms-latch-hi* 0)
        (if (= (logand v #xC0) #x80)
            (setf (aref *tms-regs* (logand v 7)) *tms-latch*)
            (progn
              (setq *tms-addr* (logior (ash (logand v #x3F) 8) *tms-latch*))
              (when (= (logand v #x40) 0)
                (setq *tms-read-buf* (aref *tms-vram* *tms-addr*)
                      *tms-addr* (logand (+ *tms-addr* 1) #x3FFF)))))))
  nil)

(defun tms-irq-p ()
  "1 when both VBlank frame flag (status bit 7) and IE (R1 bit 5) are set, else 0"
  (if (and (/= (logand *tms-status* #x80) 0)
           (/= (logand (aref *tms-regs* 1) #x20) 0))
      1 0))

(defun tms-vblank ()
  "latch VBlank frame flag (status bit 7)"
  (setq *tms-status* (logior *tms-status* #x80))
  nil)

(defun tms-colour (idx backdrop)
  "map colour index IDX (0..15) to #x00RRGGBB, using BACKDROP when IDX is 0 (transparent)"
  (declare (type u8 idx backdrop))
  (aref *tms-palette* (if (= idx 0) backdrop idx)))

(defun tms-render-sprites (y row-off backdrop)
  "overlay up to 4 hardware sprites on scanline Y into *TMS-FB* at ROW-OFF"
  (declare (type u32 y row-off) (type u8 backdrop))
  (dotimes (x 256) (setf (aref *tms-spr-hit* x) 0))
  (let* ((r1 (aref *tms-regs* 1))
         (sat (ash (logand (aref *tms-regs* 5) #x7F) 7))
         (spg (ash (logand (aref *tms-regs* 6) #x07) 11))
         (sz (if (logbitp 1 r1) 16 8))
         (mag (if (logbitp 0 r1) 1 0))
         (disp-h (ash sz mag))
         (count 0))
    (declare (type u8 r1 sz mag count) (type u32 sat spg disp-h))
    (dotimes (i 32)
      (let ((sy-raw (aref *tms-vram* (logand (+ sat (* i 4)) #x3FFF))))
        (declare (type u8 sy-raw))
        (when (= sy-raw #xD0) (return))
        (let* ((sy-top (if (>= sy-raw #xE0) (- (the s32 sy-raw) 255) (+ (the s32 sy-raw) 1)))
               (dy (- (the s32 y) sy-top)))
          (declare (type s32 sy-top dy))
          (when (and (>= dy 0) (< dy (the s32 disp-h)))
            (if (>= count 4)
                (progn
                  (when (= (logand *tms-status* #x40) 0)
                    (setq *tms-status* (logior (logand *tms-status* #xE0) #x40 (logand i #x1F))))
                  (return))
                (progn
                  (setq count (+ count 1))
                  (let* ((sx-raw (aref *tms-vram* (logand (+ sat (* i 4) 1) #x3FFF)))
                         (pat-raw (aref *tms-vram* (logand (+ sat (* i 4) 2) #x3FFF)))
                         (attr (aref *tms-vram* (logand (+ sat (* i 4) 3) #x3FFF)))
                         (col (logand attr #x0F))
                         (sx (if (logbitp 7 attr) (- (the s32 sx-raw) 32) (the s32 sx-raw)))
                         (pat (if (= sz 16) (logand pat-raw #xFC) pat-raw))
                         (py (ash dy (- mag))))
                    (declare (type u8 sx-raw pat-raw attr col pat) (type s32 sx py))
                    (dotimes (px-disp disp-h)
                      (let ((x (+ sx (the s32 px-disp))))
                        (declare (type s32 x))
                        (when (and (>= x 0) (< x 256))
                          (let* ((px (ash px-disp (- mag)))
                                 (quad-off (if (>= px 8) 16 0))
                                 (bit-idx (- 7 (logand px 7)))
                                 (pbyte (aref *tms-vram* (logand (+ spg (* pat 8) quad-off py) #x3FFF))))
                            (declare (type u32 px quad-off) (type u8 bit-idx pbyte))
                            (when (logbitp bit-idx pbyte)
                              (if (/= (aref *tms-spr-hit* x) 0)
                                  (setq *tms-status* (logior *tms-status* #x20))
                                  (progn
                                    (setf (aref *tms-spr-hit* x) 1)
                                    (when (/= col 0)
                                      (setf (aref *tms-fb* (+ row-off (the u32 x)))
                                            (tms-colour col backdrop))))))))))))))))))
  nil)

(defun tms-render-line (y)
  "render scanline Y (0..191) into *TMS-FB* according to current TMS9918A mode and registers"
  (declare (type u32 y))
  (when (>= y +tms-h+) (return-from tms-render-line nil))
  (let* ((row-off (* y +tms-w+))
         (r0 (aref *tms-regs* 0))
         (r1 (aref *tms-regs* 1))
         (r2 (aref *tms-regs* 2))
         (r3 (aref *tms-regs* 3))
         (r4 (aref *tms-regs* 4))
         (r7 (aref *tms-regs* 7))
         (backdrop (logand r7 #x0F))
         (bd-rgb (aref *tms-palette* backdrop)))
    (declare (type u32 row-off bd-rgb) (type u8 r0 r1 r2 r3 r4 r7 backdrop))
    ;; Blanked display -> backdrop colour only
    (when (not (logbitp 6 r1))
      (dotimes (x +tms-w+) (setf (aref *tms-fb* (+ row-off x)) bd-rgb))
      (return-from tms-render-line nil))
    (let* ((m1 (if (logbitp 4 r1) 1 0))
           (m2 (if (logbitp 3 r1) 1 0))
           (m3 (if (logbitp 1 r0) 1 0))
           (nt-base (ash (logand r2 #x0F) 10))
           (row (ash y -3))
           (sub (logand y 7)))
      (declare (type u8 m1 m2 m3) (type u32 nt-base row sub))
      (cond
        ;; Text Mode (M1=1, M2=0, M3=0): 40 columns x 6 pixels + 8px left/right border
        ((and (= m1 1) (= m2 0) (= m3 0))
         (let ((fg-rgb (tms-colour (ash r7 -4) backdrop))
               (pt-base (ash (logand r4 #x07) 11)))
           (declare (type u32 fg-rgb pt-base))
           (dotimes (x 8)
             (setf (aref *tms-fb* (+ row-off x)) bd-rgb
                   (aref *tms-fb* (+ row-off 248 x)) bd-rgb))
           (dotimes (col 40)
             (let* ((ch (aref *tms-vram* (logand (+ nt-base (* row 40) col) #x3FFF)))
                    (pbyte (aref *tms-vram* (logand (+ pt-base (* ch 8) sub) #x3FFF)))
                    (x0 (+ 8 (* col 6))))
               (declare (type u8 ch pbyte) (type u32 x0))
               (dotimes (px 6)
                 (setf (aref *tms-fb* (+ row-off x0 px))
                       (if (logbitp (- 7 px) pbyte) fg-rgb bd-rgb)))))))
        ;; Multicolor Mode (M1=0, M2=1, M3=0): 64x48 blocks of 4x4 pixels
        ((and (= m1 0) (= m2 1) (= m3 0))
         (let ((pt-base (ash (logand r4 #x07) 11))
               (p-off (+ (* (logand row 3) 2) (logand (ash y -2) 1))))
           (declare (type u32 pt-base p-off))
           (dotimes (col 32)
             (let* ((tile (aref *tms-vram* (logand (+ nt-base (* row 32) col) #x3FFF)))
                    (cbyte (aref *tms-vram* (logand (+ pt-base (* tile 8) p-off) #x3FFF)))
                    (c0 (tms-colour (ash cbyte -4) backdrop))
                    (c1 (tms-colour (logand cbyte #x0F) backdrop))
                    (x0 (* col 8)))
               (declare (type u8 tile cbyte) (type u32 c0 c1 x0))
               (dotimes (px 4)
                 (setf (aref *tms-fb* (+ row-off x0 px)) c0
                       (aref *tms-fb* (+ row-off x0 4 px)) c1)))))
         (tms-render-sprites y row-off backdrop))
        ;; Graphics II (M1=0, M2=0, M3=1): 32x24 tiles across 3 screen thirds
        ((and (= m1 0) (= m2 0) (= m3 1))
         (let ((pt-base (ash (logand r4 #x04) 11))
               (ct-base (ash (logand r3 #x80) 6))
               (pt-mask (logior (ash (logand r4 #x03) 8) #xFF))
               (ct-mask (logior (ash (logand r3 #x7F) 3) #x07))
               (third (ash row -3)))
           (declare (type u32 pt-base ct-base pt-mask ct-mask third))
           (dotimes (col 32)
             (let* ((tile (aref *tms-vram* (logand (+ nt-base (* row 32) col) #x3FFF)))
                    (tidx (logior (ash third 8) tile))
                    (pbyte (aref *tms-vram* (logand (+ pt-base (* (logand tidx pt-mask) 8) sub) #x3FFF)))
                    (cbyte (aref *tms-vram* (logand (+ ct-base (* (logand tidx ct-mask) 8) sub) #x3FFF)))
                    (fg (tms-colour (ash cbyte -4) backdrop))
                    (bg (tms-colour (logand cbyte #x0F) backdrop))
                    (x0 (* col 8)))
               (declare (type u8 tile pbyte cbyte) (type u32 tidx fg bg x0))
               (dotimes (px 8)
                 (setf (aref *tms-fb* (+ row-off x0 px))
                       (if (logbitp (- 7 px) pbyte) fg bg))))))
         (tms-render-sprites y row-off backdrop))
        ;; Graphics I (Mode 0, default): 32x24 tiles, 32-byte color table
        (t
         (let ((pt-base (ash (logand r4 #x07) 11))
               (ct-base (ash r3 6)))
           (declare (type u32 pt-base ct-base))
           (dotimes (col 32)
             (let* ((tile (aref *tms-vram* (logand (+ nt-base (* row 32) col) #x3FFF)))
                    (pbyte (aref *tms-vram* (logand (+ pt-base (* tile 8) sub) #x3FFF)))
                    (cbyte (aref *tms-vram* (logand (+ ct-base (ash tile -3)) #x3FFF)))
                    (fg (tms-colour (ash cbyte -4) backdrop))
                    (bg (tms-colour (logand cbyte #x0F) backdrop))
                    (x0 (* col 8)))
               (declare (type u8 tile pbyte cbyte) (type u32 fg bg x0))
               (dotimes (px 8)
                 (setf (aref *tms-fb* (+ row-off x0 px))
                       (if (logbitp (- 7 px) pbyte) fg bg))))))
         (tms-render-sprites y row-off backdrop)))))
  nil)

(defun tms-pixel (x y)
  "read rendered pixel at (X, Y) as #x00RRGGBB"
  (declare (type u32 x y))
  (aref *tms-fb* (+ x (* y +tms-w+))))
