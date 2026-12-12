;;;; loop.lisp - ZX Spectrum 48K power-on reset and 50 Hz PAL frame/IRQ loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.zxspec)

(defun zx-install-stub-rom ()
  "install minimal stub ROM (0038h IM1 -> JP 5C00h; 0000h -> JP *bin-entry*) when no external ROM is loaded"
  (dotimes (i #x4000) (mem-write 8 (+ +rom+ i) #xC9))
  ;; 0000h: JP *bin-entry*
  (mem-write 8 (+ +rom+ #x0000) #xC3)
  (mem-write 8 (+ +rom+ #x0001) (logand *bin-entry* #xFF))
  (mem-write 8 (+ +rom+ #x0002) (ash *bin-entry* -8))
  ;; 0038h: standard IM1 trampoline -> JP 5C00h (or EI; RET if 5C00h is 0)
  ;; Keep 0038h as JP 5C00h so standalone snapshots/binaries can install an IM1 handler in RAM at 5C00h,
  ;; and seed 5C00h with EI; RET when empty.
  (mem-write 8 (+ +rom+ #x0038) #xC3)
  (mem-write 8 (+ +rom+ #x0039) #x00)
  (mem-write 8 (+ +rom+ #x003A) #x5C)
  (when (= (mem-read 8 (+ +ram+ #x5C00)) 0)
    (mem-write 8 (+ +ram+ #x5C00) #xFB)  ; EI
    (mem-write 8 (+ +ram+ #x5C01) #xC9)) ; RET
  nil)

(defun zx-power-on (&optional (clear-ram 1))
  "reset Z80, ULA, keyboard/Kempston and apply .sna state if loaded"
  (declare (type u8 clear-ram))
  (setq *cycles* 0 *insns* 0 *frames* 0 *zx-stop* 0 *frame-done* 0
        *scanline* 0 *line-cycles* 0 *int-rem* 0)
  (when (and (= clear-ram 1) (= *sna-loaded* 0))
    (dotimes (i #xC000) (mem-write 8 (+ +ram+ #x4000 i) 0)))
  (when (= *rom-size* 0)
    (zx-install-stub-rom))
  (ula-power-on)
  (zx-io-power-on)
  (z80-reset *cpu*)
  (if (= *sna-loaded* 1)
      (zx-apply-sna *cpu*)
      (setf (z80-pc *cpu*) *bin-entry*
            (z80-sp *cpu*) #xFF00
            (z80-im *cpu*) 1))
  nil)

(defun zx-advance-line ()
  "render PAL scanline, wrap frame at line 312 and fire 32 T-state ULA 50 Hz IRQ pulse"
  (ula-render-line *scanline*)
  (setq *scanline* (+ *scanline* 1))
  (when (>= *scanline* +lines-per-frame+)
    (setq *scanline* 0
          *frames* (wrap 64 (+ *frames* 1))
          *frame-done* 1
          *int-rem* +int-pulse-tstates+)
    (setf (z80-irq *cpu*) 1)
    (zx-frame))
  nil)

(defun zx-step (cpu)
  "execute one Z80 instruction and advance ULA audio, IRQ pulse and PAL scanlines"
  (declare (type z80 cpu))
  (let ((before (z80-cycles cpu)))
    (declare (type u64 before))
    (z80-step cpu)
    (let ((dt (wrap 32 (- (z80-cycles cpu) before))))
      (declare (type u32 dt))
      (setq *insns* (wrap 64 (+ *insns* 1))
            *cycles* (wrap 64 (+ *cycles* dt))
            *line-cycles* (wrap 16 (+ *line-cycles* dt)))
      (when (> *int-rem* 0)
        (if (>= dt *int-rem*)
            (progn (setq *int-rem* 0) (setf (z80-irq cpu) 0))
            (setq *int-rem* (- *int-rem* dt))))
      (ula-audio-advance dt)
      (loop while (>= *line-cycles* +cycles-per-line+) do
        (setq *line-cycles* (- *line-cycles* +cycles-per-line+))
        (zx-advance-line))))
  nil)

(defun zx-run ()
  "run until a PAL frame completes or a limit is reached"
  (let ((cpu *cpu*))
    (declare (type z80 cpu))
    (zx-kempston-set (logand (host-pad-state 0) #xFFFF))
    (run-until-frame-end (*zx-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
        (zx-step cpu)))
  nil)
