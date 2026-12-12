;;;; low.lisp - Quadra 800 evaluated and lowered to C: boots an MC68040 binary with DAFB CLUT, VBR and VIA1/VIA2 IRQs.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.mac)

(declaim (type (simple-array u8 (226)) *q8-main*)
         (type (simple-array u8 (14)) *q8-via1*)
         (type (simple-array u8 (24)) *q8-via2*))

;; MC68040 main program at $00010000 (226 bytes):
;; - Configures DAFB ($F9800000): 8bpp, display+VBlank IRQ enabled, CLUT[0..3] = blue/yellow/green/red
;; - Writes top pixels (yellow, green, red, blue) at $F9000000 and fills bottom 240 rows with red (idx 3)
;; - Relocates vector base via MOVEC D0, VBR ($00004000) and installs VIA1 ($010180) & VIA2 ($0101A0) handlers
;; - Enables VIA1 CA1 (IPL 1) and VIA2 CA1 (IPL 2), writes sentinel $04008000 at $0800, idles in STOP #$2000
(defparameter *q8-main*
  (make-array 226 :element-type 'u8 :initial-contents
    '(#x46 #xFC #x27 #x00                         ; MOVE.W #$2700, SR
      #x20 #x7C #xF9 #x80 #x00 #x00               ; MOVEA.L #$F9800000, A0 (DAFB)
      #x21 #x7C #x00 #x00 #x00 #x01 #x00 #x08     ; MOVE.L #1, 8(A0) (8bpp)
      #x21 #x7C #x00 #x00 #x00 #x03 #x00 #x0C     ; MOVE.L #3, 12(A0) (enable + VBL IRQ)
      #x21 #x7C #x00 #x00 #x00 #x00 #x02 #x00     ; MOVE.L #0, $200(A0) (CLUT_ADDR = 0)
      ;; CLUT[0] = blue (00, 00, FF)
      #x21 #x7C #x00 #x00 #x00 #x00 #x02 #x04
      #x21 #x7C #x00 #x00 #x00 #x00 #x02 #x04
      #x21 #x7C #x00 #x00 #x00 #xFF #x02 #x04
      ;; CLUT[1] = yellow (FF, FF, 00)
      #x21 #x7C #x00 #x00 #x00 #xFF #x02 #x04
      #x21 #x7C #x00 #x00 #x00 #xFF #x02 #x04
      #x21 #x7C #x00 #x00 #x00 #x00 #x02 #x04
      ;; CLUT[2] = green (00, FF, 00)
      #x21 #x7C #x00 #x00 #x00 #x00 #x02 #x04
      #x21 #x7C #x00 #x00 #x00 #xFF #x02 #x04
      #x21 #x7C #x00 #x00 #x00 #x00 #x02 #x04
      ;; CLUT[3] = red (FF, 00, 00)
      #x21 #x7C #x00 #x00 #x00 #xFF #x02 #x04
      #x21 #x7C #x00 #x00 #x00 #x00 #x02 #x04
      #x21 #x7C #x00 #x00 #x00 #x00 #x02 #x04
      ;; Draw VRAM pixels ($F9000000)
      #x22 #x7C #xF9 #x00 #x00 #x00               ; MOVEA.L #$F9000000, A1
      #x22 #xBC #x01 #x02 #x03 #x00               ; MOVE.L #$01020300, (A1)
      #xD3 #xFC #x00 #x02 #x58 #x00               ; ADDA.L #$00025800, A1 (row 240)
      #x20 #x3C #x03 #x03 #x03 #x03               ; MOVE.L #$03030303, D0
      #x32 #x3C #x95 #xFF                         ; MOVE.W #38399, D1 (240*640/4 - 1)
      #x22 #xC0                                   ; loop: MOVE.L D0, (A1)+
      #x51 #xC9 #xFF #xFC                         ; DBRA D1, loop
      ;; MC68040 VBR relocation to $00004000
      #x20 #x3C #x00 #x00 #x40 #x00               ; MOVE.L #$00004000, D0
      #x4E #x7B #x08 #x01                         ; MOVEC D0, VBR
      #x21 #xFC #x00 #x01 #x01 #x80 #x40 #x64     ; MOVE.L #$00010180, ($4064).W (vec 25 = VIA1)
      #x21 #xFC #x00 #x01 #x01 #xA0 #x40 #x68     ; MOVE.L #$000101A0, ($4068).W (vec 26 = VIA2)
      ;; Enable VIA1 CA1 & VIA2 CA1 IRQs
      #x24 #x7C #x50 #xF0 #x00 #x00               ; MOVEA.L #$50F00000, A2
      #x15 #x7C #x00 #x82 #x1C #x00               ; MOVE.B #$82, $1C00(A2) (VIA1 IER)
      #x15 #x7C #x00 #x82 #x3C #x00               ; MOVE.B #$82, $3C00(A2) (VIA2 IER)
      ;; Sentinel and idle
      #x21 #xFC #x04 #x00 #x80 #x00 #x08 #x00     ; MOVE.L #$04008000, ($0800).W
      #x46 #xFC #x20 #x00                         ; MOVE.W #$2000, SR
      #x4E #x72 #x20 #x00                         ; STOP #$2000
      #x60 #xFA)))                                ; BRA.S -6

;; VIA1 IPL 1 handler at $00010180 (14 bytes)
(defparameter *q8-via1*
  (make-array 14 :element-type 'u8 :initial-contents
    '(#x13 #xFC #x00 #x02 #x50 #xF0 #x1A #x00     ; MOVE.B #$02, ($50F01A00).L (clear VIA1 CA1)
      #x52 #x78 #x08 #x04                         ; ADDQ.W #1, ($0804).W
      #x4E #x73)))                                ; RTE

;; VIA2 IPL 2 handler at $000101A0 (24 bytes)
(defparameter *q8-via2*
  (make-array 24 :element-type 'u8 :initial-contents
    '(#x23 #xFC #x00 #x00 #x00 #x01 #xF9 #x80 #x00 #x10 ; MOVE.L #1, ($F9800010).L (clear DAFB IRQ)
      #x13 #xFC #x00 #x02 #x50 #xF0 #x3A #x00     ; MOVE.B #$02, ($50F03A00).L (clear VIA2 CA1)
      #x52 #x78 #x08 #x06                         ; ADDQ.W #1, ($0806).W
      #x4E #x73)))                                ; RTE

(define-entry main "main" ()
  (setq *rom-size* 0)
  (dotimes (i (ash *ram-size* -3)) (mem-write 64 (+ +ram+ (* i 8)) 0 :le))
  (dotimes (i (ash +vram-size+ -3)) (mem-write 64 (+ +vram+ (* i 8)) 0 :le))
  (let ((buf (stage-alloc 440)))
    (dotimes (i 440) (mem-write 8 (+ buf i) 0))
    (dotimes (i 226) (mem-write 8 (+ buf i) (aref *q8-main* i)))
    (dotimes (i 14) (mem-write 8 (+ buf #x180 i) (aref *q8-via1* i)))
    (dotimes (i 24) (mem-write 8 (+ buf #x1A0 i) (aref *q8-via2* i)))
    (let ((rc (image-load-bytes buf 440)))
      (declare (type s32 rc))
      (say 0 "img rc " (udec rc) ", entry " (hex *entry* 8))))
  (q8-power-on 0)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *q8-stop* 0)
    (q8-run))
  (say 0 "frames " (udec *frames*)
       ", vbr " (hex (m68k-vbr *cpu*) 8)
       ", sentinel " (hex (q8-peek32 #x0800) 8)
       ", via1 " (udec (q8-peek16 #x0804))
       ", via2 " (udec (q8-peek16 #x0806)))
  ;; Verify pixels: (0,0) yellow, (1,0) green, (10,10) blue top bg, (10,300) red bottom fill
  (say 0 "pixels p0 " (hex (screen-pixel 0 0) 6)
       " p1 " (hex (screen-pixel 1 0) 6)
       " top " (hex (screen-pixel 10 10) 6)
       " bot " (hex (screen-pixel 10 300) 6)))
