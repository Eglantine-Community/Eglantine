;;;; loop.lisp - BBC Micro power-on reset, cycle-accurate VIA/CRTC/SN76489 tick, and frame loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.bbcmicro)

(defun bbc-tick-cycle ()
  "advance VIAs (1 MHz = every 2 cycles), SN76489 audio, and MC6845/ULA scanlines"
  (setq *cycles* (wrap 64 (+ *cycles* 1))
        *line-cycles* (wrap 16 (+ *line-cycles* 1)))
  (when (= (logand *cycles* 1) 0)
    (via-step *sys-via* 1)
    (via-step *usr-via* 1)
    (bbc-update-irq))
  (bbc-audio-tick)
  (when (>= *line-cycles* +cycles-per-line+)
    (setq *line-cycles* (- *line-cycles* +cycles-per-line+))
    (when (< *scanline* +screen-h+)
      (vula-render-line *scanline*))
    (crtc-step-line)
    (via-ca1-edge *sys-via* (crtc-vsync-p))
    (bbc-update-irq)
    (setq *scanline* (+ *scanline* 1))
    (when (>= *scanline* +lines-per-frame+)
      (setq *scanline* 0
            *frames* (wrap 64 (+ *frames* 1))
            *frame-done* 1)
      (bbc-frame)))
  nil)

(defun bbc-power-on (&optional (clear-ram 1))
  "reset MOS 6502, MC6845 CRTC, Video ULA, SN76489 and dual MOS 6522 VIAs"
  (declare (type u8 clear-ram))
  (setq *cycles* 0 *insns* 0 *frames* 0 *bbc-stop* 0 *frame-done* 0
        *scanline* 0 *line-cycles* 0 *romsel* 15 *ic32* #x2F)
  (when (= clear-ram 1)
    (dotimes (i #x10000) (mem-write 8 (+ +ram+ i) 0)))
  (crtc-reset)
  ;; BBC Micro Mode 1 default CRTC timing: R1=80 bytes/line, R4=38, R6=32 rows (256 lines),
  ;; R7=34 VSync, R9=7 (8 scanlines/row), R12/R13 = 0600h -> screen start 3000h (20K)
  (crtc-write-addr 0) (crtc-write-data 127)
  (crtc-write-addr 1) (crtc-write-data 80)
  (crtc-write-addr 4) (crtc-write-data 38)
  (crtc-write-addr 6) (crtc-write-data 32)
  (crtc-write-addr 7) (crtc-write-data 34)
  (crtc-write-addr 9) (crtc-write-data 7)
  (crtc-write-addr 12) (crtc-write-data #x06)
  (crtc-write-addr 13) (crtc-write-data #x00)
  (setq *crtc-ma* #x0600)
  (vula-reset)
  (via-reset *sys-via*)
  (via-reset *usr-via*)
  (bbc-audio-power-on)
  (let ((cpu *cpu*))
    (declare (type m6502 cpu))
    (setf (aref (m6502-r cpu) +ra+) 0 (aref (m6502-r cpu) +rx+) 0 (aref (m6502-r cpu) +ry+) 0
          (m6502-s cpu) #xFD (m6502-p cpu) #x34
          (m6502-cyc cpu) 0 (m6502-irq cpu) 0 (m6502-nmi cpu) 0
          (m6502-rst cpu) 0 (m6502-rdy cpu) 1 (m6502-held cpu) 0
          (m6502-ipoll cpu) 0 (m6502-halt cpu) +halt-run+ (m6502-exc cpu) 0)
    (if (> *os-size* 0)
        (let ((vec (logior (bbc-peek8 #xFFFC) (ash (bbc-peek8 #xFFFD) 8))))
          (declare (type u16 vec))
          (setf (m6502-pc cpu) vec (m6502-npc cpu) vec))
        (progn
          ;; Default HLE IRQ vector at 0200h (JMP ($0204)) / RTI at FFF0h
          (mem-write 8 (+ +ram+ #xFFF0) #x40) ; RTI
          (mem-write 8 (+ +ram+ #xFFFA) #xF0) (mem-write 8 (+ +ram+ #xFFFB) #xFF)
          (mem-write 8 (+ +ram+ #xFFFC) (logand *bin-entry* #xFF))
          (mem-write 8 (+ +ram+ #xFFFD) (ash *bin-entry* -8))
          (mem-write 8 (+ +ram+ #xFFFE) #xF0) (mem-write 8 (+ +ram+ #xFFFF) #xFF)
          (setf (m6502-pc cpu) *bin-entry* (m6502-npc cpu) *bin-entry*))))
  nil)

(defun bbc-step (cpu)
  (declare (type m6502 cpu))
  (isa.m6502::mos6502-step cpu)
  (setq *insns* (wrap 64 (+ *insns* 1)))
  nil)

(defun bbc-run ()
  (let ((cpu *cpu*))
    (declare (type m6502 cpu))
    (run-until-frame-end (*bbc-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (progn
          (bbc-step cpu)
          (when (/= (m6502-exc cpu) 0)
            (say 0 "run: the 6502 stopped at $" (hex (m6502-pc cpu) 4) ": illegal opcode")
            (setq *bbc-stop* 2)
            (return)))))
  nil)
