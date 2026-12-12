;;;; loop.lisp - Apple II power-on reset, cycle-accurate scanline tick, and frame loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.apple2)

(defun apple2-tick-cycle ()
  "advance Apple II clocks, speaker audio and NTSC scanline renderer by one 6502 cycle"
  (setq *cycles* (wrap 64 (+ *cycles* 1))
        *line-cycles* (wrap 16 (+ *line-cycles* 1)))
  (apple2-audio-tick)
  (when (>= *line-cycles* +cycles-per-line+)
    (setq *line-cycles* (- *line-cycles* +cycles-per-line+))
    (when (< *scanline* +screen-h+)
      (a2-render-line *scanline*))
    (setq *scanline* (+ *scanline* 1))
    (when (>= *scanline* +lines-per-frame+)
      (setq *scanline* 0
            *frames* (wrap 64 (+ *frames* 1))
            *frame-done* 1)
      (apple2-frame)))
  nil)

(defun apple2-power-on (&optional (clear-ram 1))
  "reset MOS 6502, video soft-switches, speaker and install HLE vectors when no ROM is loaded"
  (declare (type u8 clear-ram))
  (setq *cycles* 0 *insns* 0 *frames* 0 *a2-stop* 0 *frame-done* 0
        *scanline* 0 *line-cycles* 0)
  (when (= clear-ram 1)
    (dotimes (i #x10000) (mem-write 8 (+ +ram+ i) 0)))
  (a2-video-reset)
  (apple2-audio-power-on)
  (apple2-io-power-on)
  (let ((cpu *cpu*))
    (declare (type m6502 cpu))
    (setf (aref (m6502-r cpu) +ra+) 0 (aref (m6502-r cpu) +rx+) 0 (aref (m6502-r cpu) +ry+) 0
          (m6502-s cpu) #xFD (m6502-p cpu) #x34
          (m6502-cyc cpu) 0 (m6502-irq cpu) 0 (m6502-nmi cpu) 0
          (m6502-rst cpu) 0 (m6502-rdy cpu) 1 (m6502-held cpu) 0
          (m6502-ipoll cpu) 0 (m6502-halt cpu) +halt-run+ (m6502-exc cpu) 0)
    (if (> *rom-size* 0)
        (let ((vec (logior (apple2-peek8 #xFFFC) (ash (apple2-peek8 #xFFFD) 8))))
          (declare (type u16 vec))
          (setf (m6502-pc cpu) vec (m6502-npc cpu) vec))
        (progn
          (mem-write 8 (+ +ram+ #xFFF0) #x40) ; RTI
          (mem-write 8 (+ +ram+ #xFFFA) #xF0) (mem-write 8 (+ +ram+ #xFFFB) #xFF)
          (mem-write 8 (+ +ram+ #xFFFC) (logand *bin-entry* #xFF))
          (mem-write 8 (+ +ram+ #xFFFD) (ash *bin-entry* -8))
          (mem-write 8 (+ +ram+ #xFFFE) #xF0) (mem-write 8 (+ +ram+ #xFFFF) #xFF)
          (setf (m6502-pc cpu) *bin-entry* (m6502-npc cpu) *bin-entry*))))
  nil)

(defun apple2-step (cpu)
  (declare (type m6502 cpu))
  (isa.m6502::mos6502-step cpu)
  (setq *insns* (wrap 64 (+ *insns* 1)))
  nil)

(defun apple2-run ()
  (let ((cpu *cpu*))
    (declare (type m6502 cpu))
    (apple2-pad-set 0 (logand (host-pad-state 0) #xFFFF))
    (run-until-frame-end (*a2-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (progn
          (apple2-step cpu)
          (when (/= (m6502-exc cpu) 0)
            (say 0 "run: the 6502 stopped at $" (hex (m6502-pc cpu) 4) ": illegal opcode")
            (setq *a2-stop* 2)
            (return)))))
  nil)
