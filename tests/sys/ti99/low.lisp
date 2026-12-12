;;;; low.lisp - TI-99/4A TMS9900 + TMS9918A + SN76489 + TMS5220 evaluated & lowered to C99.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.ti99)

(declaim (type (simple-array u16 (56)) *ti99-prog*))
(defparameter *ti99-prog*
  (make-array 56 :element-type 'u16 :initial-contents
    '(;; 0100h: VDP R0=00h, R1=E0h, R2=00h, R3=80h, R4=01h, R7=04h (Dark Blue)
      #x0201 #x0080 #xD801 #x8C02 #x06C1 #xD801 #x8C02
      #x0201 #xE081 #xD801 #x8C02 #x06C1 #xD801 #x8C02
      #x0201 #x0082 #xD801 #x8C02 #x06C1 #xD801 #x8C02
      #x0201 #x8083 #xD801 #x8C02 #x06C1 #xD801 #x8C02
      #x0201 #x0184 #xD801 #x8C02 #x06C1 #xD801 #x8C02
      #x0201 #x0487 #xD801 #x8C02 #x06C1 #xD801 #x8C02
      ;; Color table @ 2000h (write cmd 00h, 60h): entry 0 = F4h (White on Dark Blue)
      #x0201 #x0060 #xD801 #x8C02 #x06C1 #xD801 #x8C02
      #x0201 #xF400 #xD801 #x8C00
      ;; Jump to continuation at 0180h
      #x0460 #x0180
      0 0 0)))

(declaim (type (simple-array u16 (52)) *ti99-prog2*))
(defparameter *ti99-prog2*
  (make-array 52 :element-type 'u16 :initial-contents
    '(;; 0180h: Pattern #1 @ 0808h (write cmd 08h, 48h): 8 bytes of FFh
      #x0201 #x0848 #xD801 #x8C02 #x06C1 #xD801 #x8C02
      #x0201 #xFF00 #x0202 #x0008
      #xD801 #x8C00 #x0602 #x16FC
      ;; Name table @ 0000h (write cmd 00h, 40h): tile 1 at (0,0)
      #x0201 #x0040 #xD801 #x8C02 #x06C1 #xD801 #x8C02
      #x0201 #x0100 #xD801 #x8C00
      ;; SN76489 Ch0 tone (80h, 04h, 90h) + TMS5220 SPEAK EXTERNAL (60h)
      #x0201 #x8004 #xD801 #x8400 #x06C1 #xD801 #x8400
      #x0201 #x9060 #xD801 #x8400 #x06C1 #xD801 #x9400
      ;; Sentinel 994Ah -> 8380h, IRQ counter 0 -> 8382h, LIMI 1, IDLE loop
      #x0201 #x994A #xC801 #x8380 #x04E0 #x8382
      #x0300 #x0001 #x0340 #x10FE
      0 0 0 0)))

(define-entry main "main" ()
  (setq *audio-on* 0)
  (let ((buf (stage-alloc #x0400)))
    (declare (type u32 buf))
    (dotimes (i #x0400) (mem-write 8 (+ buf i) 0))
    ;; Reset vector: WP=8300h, PC=0100h
    (mem-write 8 (+ buf 0) #x83) (mem-write 8 (+ buf 1) #x00)
    (mem-write 8 (+ buf 2) #x01) (mem-write 8 (+ buf 3) #x00)
    ;; Level-1 IRQ vector: WP=8320h, PC=0200h
    (mem-write 8 (+ buf 4) #x83) (mem-write 8 (+ buf 5) #x20)
    (mem-write 8 (+ buf 6) #x02) (mem-write 8 (+ buf 7) #x00)
    ;; Main part 1 at 0100h
    (dotimes (i 56)
      (let ((w (aref *ti99-prog* i)))
        (mem-write 8 (+ buf #x100 (* i 2)) (ash w -8))
        (mem-write 8 (+ buf #x100 (* i 2) 1) (logand w #xFF))))
    ;; Main part 2 at 0180h
    (dotimes (i 52)
      (let ((w (aref *ti99-prog2* i)))
        (mem-write 8 (+ buf #x180 (* i 2)) (ash w -8))
        (mem-write 8 (+ buf #x180 (* i 2) 1) (logand w #xFF))))
    ;; Level-1 ISR at 0200h: MOVB @8802h, R0; INC @8382h; RTWP
    (mem-write 8 (+ buf #x200) #xD0) (mem-write 8 (+ buf #x201) #x20)
    (mem-write 8 (+ buf #x202) #x88) (mem-write 8 (+ buf #x203) #x02)
    (mem-write 8 (+ buf #x204) #x05) (mem-write 8 (+ buf #x205) #xA0)
    (mem-write 8 (+ buf #x206) #x83) (mem-write 8 (+ buf #x207) #x82)
    (mem-write 8 (+ buf #x208) #x03) (mem-write 8 (+ buf #x209) #x80)
    (let ((rc (rom-load-bytes buf #x0400)))
      (declare (type s32 rc))
      (say 0 "rom rc " (udec rc))))
  (ti99-power-on 1)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *ti99-stop* 0)
    (ti99-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (ti99-peek16 #x8380) 4)
       ", irqs " (udec (ti99-peek16 #x8382))
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels tile " (hex (tms-pixel 2 2) 6)
       " bg " (hex (tms-pixel 100 100) 6)))
