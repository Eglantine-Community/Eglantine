;;;; mc6845.lisp - Motorola MC6845 / Hitachi HD6845S CRT Controller (CRTC).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Shared programmable CRT timing controller used by Amstrad CPC, BBC Micro,
;;;; IBM MDA/CGA, Commodore PET/CBM-II and classic arcade raster boards.
;;;;
;;;; Registers (R0..R17):
;;;;   R0  Horizontal Total (characters - 1)      R9  Max Raster Address (scanlines/row - 1)
;;;;   R1  Horizontal Displayed (characters)      R10 Cursor Start Raster & Blink Mode
;;;;   R2  Horizontal Sync Position               R11 Cursor End Raster
;;;;   R3  Sync Widths (lo4=H-sync, hi4=V-sync)   R12/R13 Display Start Address (14-bit)
;;;;   R4  Vertical Total (rows - 1)              R14/R15 Cursor Address (14-bit)
;;;;   R5  Vertical Total Adjust (scanlines)      R16/R17 Light Pen Address (14-bit, R/O)
;;;;   R6  Vertical Displayed (rows)
;;;;   R7  Vertical Sync Position
;;;;   R8  Interlace & Skew Mode

(in-package :dev.video.mc6845)

(declaim (type (simple-array u8 (18)) *crtc-regs* *crtc-reg-mask*)
         (type u8 *crtc-addr* *crtc-ra* *crtc-vc* *crtc-vadj* *crtc-in-adj*
               *crtc-vsync* *crtc-vsync-cnt*)
         (type u16 *crtc-ma*)
         (type u64 *crtc-writes*))

(defparameter *crtc-regs* (make-array 18 :element-type 'u8 :initial-element 0))
(defparameter *crtc-reg-mask*
  (make-array 18 :element-type 'u8
              :initial-contents '(#xFF #xFF #xFF #xFF #x7F #x1F #x7F #x7F
                                  #xF3 #x1F #x7F #x1F #x3F #xFF #x3F #xFF
                                  #x3F #xFF)))

(defparameter *crtc-addr* 0)
(defparameter *crtc-ra* 0)
(defparameter *crtc-vc* 0)
(defparameter *crtc-vadj* 0)
(defparameter *crtc-in-adj* 0)
(defparameter *crtc-ma* 0)
(defparameter *crtc-vsync* 0)
(defparameter *crtc-vsync-cnt* 0)
(defparameter *crtc-writes* 0)

(defun crtc-reset ()
  "reset MC6845 registers to a clean 40x25 PAL/NTSC default and clear counters"
  (dotimes (i 18) (setf (aref *crtc-regs* i) 0))
  ;; Sensible power-on timing defaults (overridden by guest firmware):
  ;; 64 char H-total, 40 displayed, 39 row V-total, 25 displayed, 8 scanlines/row.
  (setf (aref *crtc-regs* 0) 63
        (aref *crtc-regs* 1) 40
        (aref *crtc-regs* 2) 46
        (aref *crtc-regs* 3) #x8E
        (aref *crtc-regs* 4) 38
        (aref *crtc-regs* 5) 0
        (aref *crtc-regs* 6) 25
        (aref *crtc-regs* 7) 30
        (aref *crtc-regs* 8) 0
        (aref *crtc-regs* 9) 7)
  (setq *crtc-addr* 0 *crtc-ra* 0 *crtc-vc* 0 *crtc-vadj* 0
        *crtc-in-adj* 0 *crtc-ma* 0 *crtc-vsync* 0 *crtc-vsync-cnt* 0
        *crtc-writes* 0)
  nil)

(defun crtc-write-addr (v)
  "latch MC6845 register index (bits 4..0)"
  (declare (type u8 v))
  (setq *crtc-addr* (logand v #x1F))
  nil)

(defun crtc-write-data (v)
  "write masked byte V to currently selected MC6845 register (R0..R15 writable)"
  (declare (type u8 v))
  (let ((r *crtc-addr*))
    (declare (type u8 r))
    (when (< r 16)
      (setf (aref *crtc-regs* r) (logand v (aref *crtc-reg-mask* r)))
      (setq *crtc-writes* (+ *crtc-writes* 1))))
  nil)

(defun crtc-read-data ()
  "read selected MC6845 register (R12..R17 readable; write-only R0..R11 return 0)"
  (let ((r *crtc-addr*))
    (declare (type u8 r))
    (if (and (>= r 12) (< r 18))
        (aref *crtc-regs* r)
        0)))

(defun crtc-latch-lp (addr)
  "latch 14-bit light-pen address ADDR into R16/R17"
  (declare (type u16 addr))
  (setf (aref *crtc-regs* 16) (logand (ash addr -8) #x3F)
        (aref *crtc-regs* 17) (logand addr #xFF))
  nil)

(defun crtc-start-addr ()
  "14-bit display start address from R12/R13"
  (logior (ash (logand (aref *crtc-regs* 12) #x3F) 8)
          (aref *crtc-regs* 13)))

(defun crtc-cursor-addr ()
  "14-bit cursor address from R14/R15"
  (logior (ash (logand (aref *crtc-regs* 14) #x3F) 8)
          (aref *crtc-regs* 15)))

(defun crtc-hdisp () (aref *crtc-regs* 1))
(defun crtc-vdisp () (aref *crtc-regs* 6))
(defun crtc-max-ra () (aref *crtc-regs* 9))
(defun crtc-vsync-p () *crtc-vsync*)

(defun crtc-disp-p ()
  "1 when current vertical row is within R6 (vertical displayed) and not in V-adjust"
  (if (and (= *crtc-in-adj* 0) (< *crtc-vc* (aref *crtc-regs* 6))) 1 0))

(defun crtc-cursor-p (col)
  "1 when character address (*CRTC-MA* + COL) matches R14/R15 and raster is in R10..R11"
  (declare (type u16 col))
  (let* ((ma (logand (+ *crtc-ma* col) #x3FFF))
         (cstart (aref *crtc-regs* 10))
         (mode (logand (ash cstart -5) 3))
         (rlo (logand cstart #x1F))
         (rhi (logand (aref *crtc-regs* 11) #x1F)))
    (declare (type u16 ma) (type u8 cstart mode rlo rhi))
    (if (and (/= mode 1)
             (= ma (crtc-cursor-addr))
             (>= *crtc-ra* rlo)
             (<= *crtc-ra* rhi))
        1
        0)))

(defun crtc-step-line ()
  "advance MC6845 by one horizontal scanline; returns 1 on vertical frame wrap, else 0"
  (let ((wrapped 0)
        (max-ra (aref *crtc-regs* 9))
        (vtot (aref *crtc-regs* 4))
        (vadj (aref *crtc-regs* 5))
        (vsp (aref *crtc-regs* 7))
        (vsw-raw (logand (ash (aref *crtc-regs* 3) -4) #x0F)))
    (declare (type u8 wrapped max-ra vtot vadj vsp vsw-raw))
    (let ((vsw (if (= vsw-raw 0) 16 vsw-raw)))
      (declare (type u8 vsw))
      ;; Advance VSync pulse width counter if active
      (when (= *crtc-vsync* 1)
        (setq *crtc-vsync-cnt* (+ *crtc-vsync-cnt* 1))
        (when (>= *crtc-vsync-cnt* vsw)
          (setq *crtc-vsync* 0 *crtc-vsync-cnt* 0)))
      ;; Advance raster / character-row / vertical-adjust counters
      (if (= *crtc-in-adj* 1)
          (progn
            (setq *crtc-vadj* (+ *crtc-vadj* 1))
            (when (>= *crtc-vadj* vadj)
              (setq *crtc-in-adj* 0 *crtc-vadj* 0 *crtc-vc* 0 *crtc-ra* 0
                    *crtc-ma* (crtc-start-addr) wrapped 1)))
          (progn
            (setq *crtc-ra* (+ *crtc-ra* 1))
            (when (> *crtc-ra* max-ra)
              (setq *crtc-ra* 0
                    *crtc-vc* (+ *crtc-vc* 1)
                    *crtc-ma* (logand (+ *crtc-ma* (aref *crtc-regs* 1)) #x3FFF))
              (when (> *crtc-vc* vtot)
                (if (> vadj 0)
                    (setq *crtc-in-adj* 1 *crtc-vadj* 0)
                    (setq *crtc-vc* 0 *crtc-ra* 0
                          *crtc-ma* (crtc-start-addr) wrapped 1))))))
      ;; Start VSync when entering vertical sync row at raster 0
      (when (and (= *crtc-in-adj* 0) (= *crtc-vc* vsp) (= *crtc-ra* 0))
        (setq *crtc-vsync* 1 *crtc-vsync-cnt* 0)))
    wrapped))
