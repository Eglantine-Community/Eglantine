;;;; low.lisp - Arcadia 2001 Signetics 2650 + 2637 UVI evaluated & lowered to C99.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.arcadia)

(declaim (type (simple-array u8 (96)) *arc-prog*))
(defparameter *arc-prog*
  (make-array 96 :element-type 'u8 :initial-contents
    '(;; 0000h: BCTA,3 0010h
      #x1F #x00 #x10
      ;; 0003h (VRLE IRQ ISR): LODA,0 19C1h; ADDI,0 1; STRA,0 19C1h; RETE,3
      #x0C #x19 #xC1 #x84 #x01 #xCC #x19 #xC1 #x37
      0 0 0 0
      ;; 0010h: UVI colours (18F8h=8Eh, 18F9h=28h), tile (0,0)=1
      #x04 #x8E #xCC #x18 #xF8
      #x04 #x28 #xCC #x18 #xF9
      #x04 #x01 #xCC #x18 #x00
      ;; Sprite 0 UDG (1980h..1987h = FFh) via loop: LODI,1 0; LODI,2 8; LODI,0 FFh; STRA,1 197Fh,+R1; BDRR,2 -5
      #x05 #x00 #x06 #x08 #x04 #xFF #xCD #x39 #x7F #xFA #x7B
      ;; Sprite 0 at Y=32, X=32 (18F0h=20h, 18F1h=20h)
      #x04 #x20 #xCC #x18 #xF0 #xCC #x18 #xF1
      ;; 3-ch audio: 18FAh=18h, 18FCh=24h, 18FBh=1Fh
      #x04 #x18 #xCC #x18 #xFA
      #x04 #x24 #xCC #x18 #xFC
      #x04 #x1F #xCC #x18 #xFB
      ;; Sentinel A2h -> 19C0h, IRQ counter 0 -> 19C1h, enable VRLE IRQ (18FDh=01h)
      #x04 #xA2 #xCC #x19 #xC0
      #x04 #x00 #xCC #x19 #xC1
      #x04 #x01 #xCC #x18 #xFD
      ;; Clear II (CPSU 20h), HALT loop (BCTR,3 -3 = 7Dh)
      #x74 #x20 #x40 #x1B #x7D
      0 0 0 0 0 0 0 0 0 0 0 0 0)))

(define-entry main "main" ()
  (setq *audio-on* 0)
  (let ((buf (stage-alloc #x1000)))
    (declare (type u32 buf))
    (dotimes (i #x1000) (mem-write 8 (+ buf i) 0))
    (dotimes (i 96) (mem-write 8 (+ buf i) (aref *arc-prog* i)))
    (let ((rc (rom-load-bytes buf #x1000)))
      (declare (type s32 rc))
      (say 0 "rom rc " (udec rc))))
  (arc-power-on 1)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *arc-stop* 0)
    (arc-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (arc-peek8 #x19C0) 2)
       ", irqs " (udec (arc-peek8 #x19C1))
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels tile " (hex (arc-uvi-pixel 2 2) 6)
       " spr " (hex (arc-uvi-pixel 34 34) 6)
       " bg " (hex (arc-uvi-pixel 100 100) 6)))
