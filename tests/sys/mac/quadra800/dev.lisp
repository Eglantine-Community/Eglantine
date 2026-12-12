;;;; dev.lisp - Quadra 800 hardware unit tests: ROM overlay, VIA1/VIA2 timers & IPL 1/2, DAFB 1/8/16/32bpp & RAMDAC CLUT.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.mac)

(defun test-mac-dev ()
  ;; 1. ROM overlay at $00000000 controlled by VIA1 PA4
  (let ((rom (stage-alloc #x10000)))
    (dotimes (i #x10000) (mem-write 8 (+ rom i) 0))
    ;; Initial SSP = $007F0000, initial PC = $40800100
    (mem-write 8 (+ rom 1) #x7F)
    (mem-write 8 (+ rom 4) #x40) (mem-write 8 (+ rom 5) #x80) (mem-write 8 (+ rom 6) #x01)
    (mem-write 8 (+ rom 8) #xDE) (mem-write 8 (+ rom 9) #xAD)
    (rom-load-bytes rom #x10000))
  (q8-power-on 1)
  (q8-write32 #x00000008 #x11223344)    ; writes go to underlying DRAM
  (let ((over-on (q8-read32 #x00000008))
        (rom-hi (q8-read32 #x40800008)))
    (declare (type u32 over-on rom-hi))
    ;; Clear VIA1 PA4 -> disables ROM overlay
    (q8-write8 #x50F00200 #x00)
    (say 0 "overlay on " (hex over-on 8) " off " (hex (q8-read32 #x00000008) 8)
         " rom " (hex rom-hi 8) " pc " (hex (m68k-pc *cpu*) 8)))

  ;; 2. VIA1 Timer 1 (IPL 1) and VIA2 CA1 (IPL 2 priority)
  (setq *rom-size* 0)
  (q8-power-on 1)
  (q8-write8 #x50F01600 #x40)           ; VIA1 ACR: Timer 1 free-run
  (q8-write8 #x50F01C00 #xC0)           ; VIA1 IER: enable T1 (bit 6)
  (q8-write8 #x50F00800 #x05)           ; VIA1 T1C-L = 5
  (q8-write8 #x50F00A00 #x00)           ; VIA1 T1C-H = 0 (starts T1)
  (via-tick 252)                        ; 252 / 42 = 6 ticks -> underflow!
  (let ((ipl1 (m68k-irq *cpu*))
        (ifr1 (q8-read8 #x50F01A00)))
    (declare (type u8 ipl1 ifr1))
    ;; Enable VIA2 CA1 and raise it -> IPL 2 overrides IPL 1
    (q8-write8 #x50F03C00 #x82)         ; VIA2 IER: enable CA1
    (via-raise-ifr 1 +via-irq-ca1+)
    (let ((ipl2 (m68k-irq *cpu*)))
      (declare (type u8 ipl2))
      (q8-write8 #x50F03A00 #x02)       ; clear VIA2 CA1 -> drops back to IPL 1
      (let ((ipl-back (m68k-irq *cpu*)))
        (declare (type u8 ipl-back))
        (q8-read8 #x50F00800)           ; reading VIA1 T1C-L clears T1 IFR
        (say 0 "via ifr1 " (hex ifr1 2) " ipl1 " (udec ipl1)
             " ipl2 " (udec ipl2) " back " (udec ipl-back)
             " clr " (udec (m68k-irq *cpu*))))))

  ;; 3. DAFB RAMDAC sequential RGB CLUT + 1bpp / 8bpp / 16bpp / 32bpp rendering
  ;; 8bpp with CLUT[1] = #x123456
  (q8-write32 #xF9800200 1)             ; CLUT_ADDR = 1
  (q8-write32 #xF9800204 #x12)          ; R
  (q8-write32 #xF9800204 #x34)          ; G
  (q8-write32 #xF9800204 #x56)          ; B
  (q8-write32 #xF9800008 1)             ; 8bpp
  (q8-write8 #xF9000000 1)
  (dafb-render-frame)
  (let ((p8 (screen-pixel 0 0)))
    (declare (type u32 p8))
    ;; 1bpp mono (MSB=1 -> black, bit6=0 -> white)
    (q8-write32 #xF9800008 0)
    (q8-write8 #xF9000000 #x80)
    (dafb-render-frame)
    (let ((p1a (screen-pixel 0 0)) (p1b (screen-pixel 1 0)))
      (declare (type u32 p1a p1b))
      ;; 16bpp RGB555 big-endian (#x7C00 = red)
      (q8-write32 #xF9800008 2)
      (q8-write16 #xF9000000 #x7C00)
      (dafb-render-frame)
      (let ((p16 (screen-pixel 0 0)))
        (declare (type u32 p16))
        ;; 32bpp 00RRGGBB big-endian
        (q8-write32 #xF9800008 3)
        (q8-write32 #xF9000000 #x0000FF88)
        (dafb-render-frame)
        (say 0 "dafb 8bpp " (hex p8 6) " 1bpp " (hex p1a 6) "/" (hex p1b 6)
             " 16bpp " (hex p16 6) " 32bpp " (hex (screen-pixel 0 0) 6))))))

#+ctil (test-mac-dev)
