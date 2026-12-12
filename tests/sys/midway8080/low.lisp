;;;; low.lisp - Midway 8080 evaluated and lowered to C: 8080-subset ROM with barrel shifter, RST 1/RST 2 IRQs, rotated VRAM & sound.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.midway8080)

;; Synthetic 81-byte 8080-subset Program ROM (mapped at 0000h):
;;   0000h: JP 0020h
;;   0008h: RST 1 (mid-screen) handler: INC (2001h); EI; RET
;;   0010h: RST 2 (VBlank) handler: INC (2002h); OUT (6),A (watchdog); EI; RET
;;   0020h: Use barrel shifter (shift A5F0h by 4 -> 5Fh), store at 2003h & VRAM 2400h,
;;          write FFh to VRAM 2550h (col 10, y=120..127), trigger sound port 3,
;;          store sentinel 80h at 2000h, EI, HALT loop
(declaim (type (simple-array u8 (81)) *mw-rom*))
(defparameter *mw-rom*
  (make-array 81 :element-type 'u8 :initial-contents
    '(;; 0000h..0007h: JP 0020h
      #xC3 #x20 #x00 #x00 #x00 #x00 #x00 #x00
      ;; 0008h..000Fh: RST 1 handler (8 bytes)
      #xF5 #x21 #x01 #x20 #x34 #xF1 #xFB #xC9
      ;; 0010h..001Fh: RST 2 handler (10 bytes + 6 pad)
      #xF5 #x21 #x02 #x20 #x34 #xD3 #x06 #xF1 #xFB #xC9 #x00 #x00 #x00 #x00 #x00 #x00
      ;; 0020h..0050h: main 8080 program (49 bytes)
      #x31 #x00 #x24                    ; LD SP, 2400h
      #x3E #x04 #xD3 #x02               ; LD A, 4; OUT (2), A (shift offset = 4)
      #x3E #xF0 #xD3 #x04               ; LD A, F0h; OUT (4), A
      #x3E #xA5 #xD3 #x04               ; LD A, A5h; OUT (4), A (reg = A5F0h)
      #xDB #x03 #x32 #x03 #x20 #x32 #x00 #x24 ; IN A,(3) -> 5Fh; LD (2003h),A; LD (2400h),A
      #x3E #xFF #x32 #x50 #x25          ; LD A, FFh; LD (2550h), A (col 10, y=120..127)
      #x3E #x03 #xD3 #x03               ; LD A, 03h; OUT (3), A (discrete sound bank 1)
      #x3E #x80 #x32 #x00 #x20          ; LD A, 80h; LD (2000h), A (sentinel)
      #xAF #x32 #x01 #x20 #x32 #x02 #x20 ; XOR A; LD (2001h),A; LD (2002h),A
      #xFB #x76 #xC3 #x4D #x00)))       ; EI; HALT; JP 004Dh

(define-entry main "main" ()
  (setq *audio-on* 0 *overlay* 0)
  (let ((buf (stage-alloc 81)))
    (dotimes (i 81) (mem-write 8 (+ buf i) (aref *mw-rom* i)))
    (let ((rc (mw-rom-load-bytes buf 81)))
      (declare (type s32 rc))
      (say 0 "rom rc " (udec rc))))
  (mw-power-on 1)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *mw-stop* 0)
    (mw-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mw-peek8 #x2000) 2)
       ", rst1 " (udec (mw-peek8 #x2001))
       ", rst2 " (udec (mw-peek8 #x2002))
       ", shift " (hex (mw-peek8 #x2003) 2)
       ", wdt " (udec *watchdog-kicks*)
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels v0 " (hex (screen-pixel 0 255) 6)
       " v10 " (hex (screen-pixel 10 124) 6)
       " bg " (hex (screen-pixel 100 100) 6)))
