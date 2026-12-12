;;;; low.lisp - Williams 6809 evaluated and lowered to C99: blitter + palette + PIA IRQ + sound.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.williams)

(declaim (type (simple-array u8 (103)) *wms-code*))
(defparameter *wms-code*
  (make-array 103 :element-type 'u8 :initial-contents
    '(;; D000h: LDS #$BF00
      #x10 #xCE #xBF #x00
      ;; Palette: 1=Red (07h), 2=Green (38h), 3=Blue (C0h)
      #x86 #x07 #xB7 #xC0 #x01
      #x86 #x38 #xB7 #xC0 #x02
      #x86 #xC0 #xB7 #xC0 #x03
      ;; Solid SC2 DMA blit at (0,0), 4 bytes wide x 8 rows, color 12h
      #x86 #x12 #xB7 #xCA #x01
      #xCC #x00 #x00 #xFD #xCA #x02 #xFD #xCA #x04
      #xCC #x04 #x08 #xFD #xCA #x06
      #x86 #x12 #xB7 #xCA #x00
      ;; Direct VRAM write at (x=16, y=10) -> 080Ah = 33h (Blue)
      #x86 #x33 #xB7 #x08 #x0A
      ;; Watchdog kick (39h -> CBFFh)
      #x86 #x39 #xB7 #xCB #xFF
      ;; PIA0 Port B out + CB1 rising-edge IRQ + sound cmd 15h
      #x86 #x00 #xB7 #xC8 #x07
      #x86 #xFF #xB7 #xC8 #x06
      #x86 #x07 #xB7 #xC8 #x07
      #x86 #x15 #xB7 #xC8 #x06
      ;; Sentinel 68h -> 9800h, CLR 9801h, unmask IRQ, idle loop
      #x86 #x68 #xB7 #x98 #x00 #x7F #x98 #x01
      #x1C #xEF
      #x20 #xFE
      ;; D056h..D05Fh padding (10 bytes)
      0 0 0 0 0 0 0 0 0 0
      ;; D060h: IRQ handler: LDA $C806; INC $9801; RTI
      #xB6 #xC8 #x06 #x7C #x98 #x01 #x3B)))

(define-entry main "main" ()
  (setq *audio-on* 0)
  (let ((buf (stage-alloc #x3000)))
    (declare (type u32 buf))
    (dotimes (i #x3000) (mem-write 8 (+ buf i) 0))
    (dotimes (i 103) (mem-write 8 (+ buf i) (aref *wms-code* i)))
    ;; IRQ vector at FFF8h -> D060h; RESET vector at FFFEh -> D000h
    (mem-write 8 (+ buf #x2FF8) #xD0) (mem-write 8 (+ buf #x2FF9) #x60)
    (mem-write 8 (+ buf #x2FFE) #xD0) (mem-write 8 (+ buf #x2FFF) #x00)
    (let ((rc (rom-load-bytes buf #x3000)))
      (declare (type s32 rc))
      (say 0 "rom rc " (udec rc))))
  (wms-power-on 1)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *wms-stop* 0)
    (wms-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mem-read 8 (+ +ram+ #x9800)) 2)
       ", irqs " (udec (mem-read 8 (+ +ram+ #x9801)))
       ", blits " (udec *blit-count*)
       ", wd " (udec *watchdog-kicks*)
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels red " (hex (screen-pixel 0 0) 6)
       " green " (hex (screen-pixel 1 0) 6)
       " blue " (hex (screen-pixel 16 10) 6)
       " bg " (hex (screen-pixel 150 128) 6)))
