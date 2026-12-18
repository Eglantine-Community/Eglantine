;;;; dev.lisp - unit tests for PC Engine HuC6280 instructions, MPR MMU, HuC6270 VDC, HuC6260 VCE and Timer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.pce)

(defparameter *fail* 0)
(defun chk (name got want)
  (when (/= got want)
    (setq *fail* (+ *fail* 1))
    (format t "FAIL ~A: got ~8,'0X want ~8,'0X~%" name got want)))

(defun run-dev-tests ()
  (setq *rom-size* #x2000)
  (dotimes (i #x2000) (mem-write 8 (+ +rom-base+ i) 0))
  ;; Reset vector FFFEh -> E000h
  (mem-write 8 (+ +rom-base+ #x1FFE) #x00)
  (mem-write 8 (+ +rom-base+ #x1FFF) #xE0)
  ;; Small HuC6280 test sequence at E000h:
  ;;   D4 (CSH), A9 F8 (LDA #$F8), 53 02 (TAM #$02), A9 12 (LDA #$12), A2 34 (LDX #$34), A0 56 (LDY #$56),
  ;;   02 (SXY -> X=56, Y=34), 22 (SAX -> A=56, X=12), 42 (SAY -> A=34, Y=56),
  ;;   03 00 (ST0 #0), 13 00 (ST1 #0), 23 00 (ST2 #0), 03 02 (ST0 #2), 13 AA (ST1 #$AA), 23 55 (ST2 #$55),
  ;;   73 00 E0 10 20 04 00 (TII $E000 -> $2010, 4 bytes)
  (let ((prog '(#xD4 #xA9 #xF8 #x53 #x02
                #xA9 #x12 #xA2 #x34 #xA0 #x56
                #x02 #x22 #x42
                #x03 #x00 #x13 #x00 #x23 #x00
                #x03 #x02 #x13 #xAA #x23 #x55
                #x73 #x00 #xE0 #x10 #x20 #x04 #x00)))
    (let ((i 0))
      (dolist (b prog)
        (mem-write 8 (+ +rom-base+ i) b)
        (setq i (+ i 1)))))
  (pce-power-on)
  (setq *insn-limit* 16)
  (pce-run)
  (chk "insn-limit" *pce-stop* 1)
  (chk "insns" *insns* 16)
  (chk "csh-spd" (m6502-spd *cpu*) 1)
  (chk "tam-mpr1" (aref (m6502-mpr *cpu*) 1) #xF8)
  (chk "say-a" (aref (m6502-r *cpu*) +ra+) #x34)
  (chk "sax-x" (aref (m6502-r *cpu*) +rx+) #x12)
  (chk "say-y" (aref (m6502-r *cpu*) +ry+) #x56)
  (chk "st-vram0" (vram-r16 0) #x55AA)
  (chk "tii-b0" (pce-peek8 #x1F0010) #xD4)
  (chk "tii-b1" (pce-peek8 #x1F0011) #xA9)
  (chk "tii-b2" (pce-peek8 #x1F0012) #xF8)
  (chk "tii-b3" (pce-peek8 #x1F0013) #x53)

  ;; VCE GRB333 palette & VDC VRAM-to-VRAM DMA
  (pce-write8 #x1FE402 #x00) (pce-write8 #x1FE403 #x00) ; CTA = 0
  (pce-write8 #x1FE404 #x07) (pce-write8 #x1FE405 #x00) ; pal[0] = 007h (pure blue)
  (pce-write8 #x1FE404 #x38) (pce-write8 #x1FE405 #x00) ; pal[1] = 038h (pure red)
  (chk "vce-blue" (grb333-to-rgb888 (aref *vce-pal* 0)) #x0000FF)
  (chk "vce-red"  (grb333-to-rgb888 (aref *vce-pal* 1)) #xFF0000)

  ;; VRAM-to-VRAM DMA: copy word 0 (55AAh) to word 100h
  (vdc-write8 0 #x10) (vdc-write8 2 #x00) (vdc-write8 3 #x00) ; SOUR = 0
  (vdc-write8 0 #x11) (vdc-write8 2 #x00) (vdc-write8 3 #x01) ; DESR = 100h
  (vdc-write8 0 #x12) (vdc-write8 2 #x00) (vdc-write8 3 #x00) ; LENR = 0 (1 word)
  (chk "vram-dma" (vram-r16 #x100) #x55AA)

  ;; Render line 0 with BG disabled (backdrop = VCE[256])
  (setf (aref *vce-pal* #x100) #x1C0)   ; pure green
  (vdc-render-line 0)
  (chk "vdc-overscan" (screen-pixel 0 0) #x00FF00)
  (chk "unmapped-zero" (wrap 32 *pce-unmapped*) 0)

  (format t "pce_dev: ~D failures~%" *fail*))

(run-dev-tests)
