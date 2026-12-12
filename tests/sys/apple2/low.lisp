;;;; low.lisp - Apple II evaluated and lowered to C: 6502 Hi-Res + Mixed Text + C030h speaker.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.apple2)

;; 44-byte Apple II DOS-3.3 binary (4-byte LE header addr=0800h, len=40 + 40-byte 6502 code):
;; - Selects Graphics + Mixed + Page 1 + Hi-Res via BIT $C050/$C053/$C054/$C057
;; - Writes white (#x7F) at $2000 and orange (#x81) at $2001, inverse 'A' (#x01) at $0650 (row 20)
;; - Stores sentinel $A2 at $0300, then toggles speaker ($C030) in a loop
(declaim (type (simple-array u8 (44)) *a2-bin*))
(defparameter *a2-bin*
  (make-array 44 :element-type 'u8 :initial-contents
    '(;; 4-byte LE header: load=0800h, len=0028h (40 bytes)
      #x00 #x08 #x28 #x00
      ;; 0800h: BIT $C050; BIT $C053; BIT $C054; BIT $C057
      #x2C #x50 #xC0 #x2C #x53 #xC0 #x2C #x54 #xC0 #x2C #x57 #xC0
      ;; 080Ch: LDA #$7F; STA $2000; LDA #$81; STA $2001
      #xA9 #x7F #x8D #x00 #x20
      #xA9 #x81 #x8D #x01 #x20
      ;; 0816h: LDA #$01; STA $0650 (Mixed text row 20, col 0)
      #xA9 #x01 #x8D #x50 #x06
      ;; 081Bh: LDA #$A2; STA $0300 (sentinel)
      #xA9 #xA2 #x8D #x00 #x03
      ;; 0820h: BIT $C030; NOP; NOP; JMP $0820
      #x2C #x30 #xC0 #xEA #xEA #x4C #x20 #x08)))

(define-entry main "main" ()
  (setq *rom-size* 0 *audio-on* 0)
  (dotimes (i #x10000) (mem-write 8 (+ +ram+ i) 0))
  (let ((buf (stage-alloc 44)))
    (dotimes (i 44) (mem-write 8 (+ buf i) (aref *a2-bin* i)))
    (let ((rc (bin-load-bytes buf 44)))
      (declare (type s32 rc))
      (say 0 "bin rc " (udec rc) ", entry " (hex *bin-entry* 4))))
  (apple2-power-on 0)
  (setq *hash-every* 1)
  (dotimes (f 2)
    (setq *frame-limit* (+ *frames* 1) *a2-stop* 0)
    (apple2-run))
  (say 0 "frames " (udec *frames*)
       ", sentinel " (hex (mem-read 8 (+ +ram+ #x0300)) 2)
       ", audio-nz " (udec (if (> *audio-nonzero* 0) 1 0)))
  (say 0 "pixels hiw " (hex (screen-pixel 0 0) 6)
       " hio " (hex (screen-pixel 7 0) 6)
       " txt " (hex (screen-pixel 0 160) 6)))
