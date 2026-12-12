;;;; loop.lisp - Macintosh Quadra 800 power-on reset and deterministic frame run loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.mac)

(defun q8-install-default-vectors ()
  "install default MC68040 vectors in low RAM when booting a flat binary without ROM"
  ;; Default RTE stub at $000600
  (mem-write 8 (+ +ram+ #x0600) #x4E)
  (mem-write 8 (+ +ram+ #x0601) #x73)
  (let ((ssp (- *ram-size* #x10000)))
    (declare (type u32 ssp))
    (q8-ram-write32 #x0000 ssp)
    (q8-ram-write32 #x0004 *entry*)
    (loop for vec from 2 below 256 do
      (q8-ram-write32 (* vec 4) #x00000600)))
  nil)

(defun q8-power-on (&optional (clear-ram 1))
  "reset MC68040, DAFB and VIA1/VIA2; boot from ROM ($40800000 overlay) or loaded flat binary"
  (declare (type u8 clear-ram))
  (setq *cycles* 0 *insns* 0 *frames* 0 *q8-stop* 0 *frame-done* 0
        *scanline* 0 *line-cycle* 0 *unmapped* 0
        *rom-overlay* (if (> *rom-size* 0) 1 0))
  (when (= clear-ram 1)
    (dotimes (i (ash *ram-size* -3)) (mem-write 64 (+ +ram+ (* i 8)) 0 :le))
    (dotimes (i (ash +vram-size+ -3)) (mem-write 64 (+ +vram+ (* i 8)) 0 :le)))
  (dafb-power-on)
  (via-power-on)
  (when (= *rom-overlay* 0)
    (q8-install-default-vectors))
  (setf (m68k-irq *cpu*) 0
        (m68k-irqlast *cpu*) 0
        (m68k-ivec *cpu*) +ivec-autovector+
        (m68k-exc *cpu*) 0
        (m68k-stop *cpu*) 0)
  (isa.m68k::m68040-reset *cpu*)
  (when (= *rom-overlay* 0)
    (setf (m68k-sr *cpu*) #x2000))
  nil)

(defun q8-step (cpu)
  (declare (type m68k cpu))
  (isa.m68k::m68040-step cpu)
  (setq *insns* (wrap 64 (+ *insns* 1)))
  ;; While STOP waits for an interrupt, advance to the end of the current scanline
  (when (= (m68k-stop cpu) 1)
    (let ((rem (if (< *line-cycle* +cycles-per-line+)
                   (- +cycles-per-line+ *line-cycle*)
                   +bus-clocks+)))
      (declare (type u32 rem))
      (q8-cycles rem)))
  nil)

(defun q8-run ()
  "run until a frame ends, a limit is reached, or the MC68040 halts/refuses"
  (let ((cpu *cpu*))
    (declare (type m68k cpu))
    (run-until-frame-end (*q8-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
      (progn
        (q8-step cpu)
        (when (>= (m68k-stop cpu) 2)
          (if (= (m68k-stop cpu) 3)
              (say 0 "run: the 68040 stopped at $" (hex (m68k-pc cpu) 8)
                   ": refused (opcode $" (hex (q8-peek16 (m68k-pc cpu)) 4)
                   ", refusal " (udec (m68k-refused cpu)) ")")
              (say 0 "run: the 68040 halted at $" (hex (m68k-pc cpu) 8) ": double bus fault"))
          (setq *q8-stop* 2)
          (return)))))
  nil)
