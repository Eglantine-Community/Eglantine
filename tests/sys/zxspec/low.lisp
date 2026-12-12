;;;; low.lisp - ZX Spectrum 48K evaluated and lowered to C: 48K .sna snapshot with ULA border/bitmap + 50 Hz IRQ + EAR beeper.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.zxspec)

;; IM 1 handler at 5C00h (12 bytes):
;; PUSH AF; LD HL,8101h; INC (HL); LD A,12h (border=red, EAR=1); OUT (FEh),A; POP AF; EI; RET
(declaim (type (simple-array u8 (12)) *zx-irq*)
         (type (simple-array u8 (29)) *zx-main*))
(defparameter *zx-irq*
  (make-array 12 :element-type 'u8 :initial-contents
    '(#xF5 #x21 #x01 #x81 #x34 #x3E #x12 #xD3 #xFE #xF1 #xFB #xC9)))

;; Main Z80 program at 8000h (29 bytes):
;; - Draw solid byte FFh at 4000h with bright yellow-on-blue attr 4Eh at 5800h
;; - Set blue border (01h, EAR=0) on port FEh
;; - Store sentinel 77h at 8100h, IRQ counter 0 at 8101h, IM 1, EI, HALT loop
(defparameter *zx-main*
  (make-array 29 :element-type 'u8 :initial-contents
    '(#x3E #xFF #x32 #x00 #x40
      #x3E #x4E #x32 #x00 #x58
      #x3E #x01 #xD3 #xFE
      #x3E #x77 #x32 #x00 #x81
      #xAF #x32 #x01 #x81
      #xED #x56 #xFB #x76 #x18 #xFD)))

(define-entry main "main" ()
  (setq *rom-size* 0 *sna-loaded* 0 *audio-on* 0)
  ;; Stage synthetic 49,179-byte 48K .sna snapshot
  (let ((buf (stage-alloc +sna-size+)))
    (dotimes (i +sna-size+) (mem-write 8 (+ buf i) 0))
    ;; 27-byte .sna header: IFF2=4 (enabled), SP=FF00h, IM=1, border=1 (blue)
    (mem-write 8 (+ buf 19) #x04)
    (mem-write 8 (+ buf 23) #x00)
    (mem-write 8 (+ buf 24) #xFF)
    (mem-write 8 (+ buf 25) #x01)
    (mem-write 8 (+ buf 26) #x01)
    ;; RAM payload starts at buf+27 (corresponds to Z80 4000h)
    ;; Push return PC = 8000h at SP = FF00h (RAM offset BF00h)
    (mem-write 8 (+ buf 27 #xBF00) #x00)
    (mem-write 8 (+ buf 27 #xBF01) #x80)
    ;; Place IRQ handler at 5C00h (RAM offset 1C00h)
    (dotimes (i 12) (mem-write 8 (+ buf 27 #x1C00 i) (aref *zx-irq* i)))
    ;; Place main program at 8000h (RAM offset 4000h)
    (dotimes (i 29) (mem-write 8 (+ buf 27 #x4000 i) (aref *zx-main* i)))
    (let ((rc (zx-load-sna-bytes buf +sna-size+)))
      (declare (type s32 rc))
      (say 0 "sna rc " (udec rc))))
  (zx-power-on 0)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *zx-stop* 0)
    (zx-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (zx-peek8 #x8100) 2)
       ", irqs " (udec (zx-peek8 #x8101))
       ", border " (udec *ula-border*)
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels border " (hex (screen-pixel 4 4) 6)
       " ink " (hex (screen-pixel 32 24) 6)
       " bg " (hex (screen-pixel 100 100) 6)))
