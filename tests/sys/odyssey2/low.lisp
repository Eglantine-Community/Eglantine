;;;; low.lisp - Odyssey 2 Intel 8048 + Intel 8244 VDC evaluated & lowered to C99.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.odyssey2)

(declaim (type (simple-array u8 (128)) *o2-cart*))
(defparameter *o2-cart*
  (make-array 128 :element-type 'u8 :initial-contents
    '(;; 400h: JMP 410h; NOP; NOP
      #x84 #x10 #x00 #x00
      ;; 404h (VBlank IRQ): JMP 470h; NOP; NOP
      #x84 #x70 #x00 #x00
      ;; 408h (Timer): RETR + 7 pad bytes -> 410h
      #x93 0 0 0 0 0 0 0
      ;; 410h: select XRAM (P1=EFh), write sentinel 4Fh -> [00], 00 -> [01]
      #x23 #xEF #x39
      #xB8 #x00 #x23 #x4F #x90
      #xB8 #x01 #x27 #x90
      ;; 41Ch: select VDC (P1=F7h), set colour A3h=19h, grid C0h=FFh
      #x23 #xF7 #x39
      #xB8 #xA3 #x23 #x19 #x90
      #xB8 #xC0 #x23 #xFF #x90
      ;; 429h: Sprite 0 bitmap (80h..87h = FFh)
      #xB8 #x80 #x23 #xFF #x90 #x18 #x90 #x18 #x90 #x18 #x90 #x18 #x90 #x18 #x90 #x18 #x90 #x18 #x90
      ;; 43Ch: Sprite 0 pos (40,40) & bright white (38h)
      #xB8 #x00 #x23 #x28 #x90 #xB8 #x01 #x23 #x28 #x90 #xB8 #x02 #x23 #x38 #x90
      ;; 44Bh: Enable grid+fg (A0h=28h)
      #xB8 #xA0 #x23 #x28 #x90
      ;; 450h: 24-bit shift-register sound (A7=AA, A8=55, A9=AA, AA=EF)
      #xB8 #xA7 #x23 #xAA #x90 #xB8 #xA8 #x23 #x55 #x90 #xB8 #xA9 #x23 #xAA #x90 #xB8 #xAA #x23 #xEF #x90
      ;; 464h: EN I (05h); JMP 465h (84 65)
      #x05 #x84 #x65
      ;; 467h..46Fh padding (9 bytes)
      0 0 0 0 0 0 0 0 0
      ;; 470h: VBlank IRQ: select XRAM, inc [01h], restore VDC, RETR (12 bytes)
      #x23 #xEF #x39 #xB8 #x01 #x80 #x17 #x90 #x23 #xF7 #x39 #x93
      ;; 47Ch..47Fh padding (4 bytes)
      0 0 0 0)))

(define-entry main "main" ()
  (setq *audio-on* 0)
  (let ((buf (stage-alloc #x800)))
    (declare (type u32 buf))
    (dotimes (i #x800) (mem-write 8 (+ buf i) 0))
    (dotimes (i 128) (mem-write 8 (+ buf i) (aref *o2-cart* i)))
    (let ((rc (rom-load-bytes buf #x800)))
      (declare (type s32 rc))
      (say 0 "rom rc " (udec rc))))
  (o2-power-on 1)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *o2-stop* 0)
    (o2-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mem-read 8 +xram+) 2)
       ", irqs " (udec (mem-read 8 (+ +xram+ 1)))
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels bg " (hex (o2-pixel 0 0) 6)
       " grid " (hex (o2-pixel 10 12) 6)
       " spr " (hex (o2-pixel 42 42) 6)))
