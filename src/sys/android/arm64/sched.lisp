;;;; sched.lisp - AArch64 EL0 CPU state, the Pixel 9's clocks, 19.2 MHz generic timer and 60 Hz VSync.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.android)

;; The reference device's three clusters (Pixel 9, Tensor G4; /sys cpufreq and cpu_capacity, 2026-12-14). The virtual
;; core is not pinned to one, so its clock is the fastest cluster's: a top clock, an upper bound on the time a
;; frame takes. The counter converts from +cntfrq+ by the reduced exact ratio (+cnt-num+/+cnt-den+).
(defconstant +cpu-hz-x4+ 3105000000)   ; Cortex-X4 prime core, 3.105 GHz
(defconstant +cpu-hz-a720+ 2600000000) ; Cortex-A720, 2.6 GHz
(defconstant +cpu-hz-a520+ 1950000000) ; Cortex-A520, 1.95 GHz
(defconstant +cpu-hz+ +cpu-hz-x4+)     ; the virtual core: the fastest cluster
(defconstant +cntfrq+ 19200000)        ; 19.2 MHz ARM Generic Timer (CNTPCT_EL0)
;; +cntfrq+ / +cpu-hz+ reduced (192/31050): the counter in the core's cycles, without a product that overflows
;; a 64-bit integer on a long run
(defconstant +cnt-num+ 32)
(defconstant +cnt-den+ 5175)
(defconstant +frame-cycles+ 51750000)  ; 60 Hz display frame (3.105 GHz / 60)

(declaim (type a64 *cpu*)
         (type u8 *last-exc*)
         (type u32 *cpi*)
         (type u64 *insns* *frame-limit* *insn-limit* *last-exc-pc*))
(defvar *cpu* (make-a64))
(defparameter *cpi* 1)
(defparameter *insns* 0)
(defparameter *frame-limit* 0)          ; 0: unlimited
(defparameter *insn-limit* 0)           ; 0: unlimited
(defparameter *last-exc* 0)
(defparameter *last-exc-pc* 0)

(defun cur-cpu ()
  "Return the active AArch64 CPU struct."
  *cpu*)

(defun android-clock-usec ()
  "Virtual elapsed microseconds from AArch64 core cycles."
  (floor (* *now* 1000000) +cpu-hz+))

(defun android-sleep-cycles (cycles)
  "Advance the AArch64 virtual cycle clock on nanosleep."
  (declare (type u64 cycles))
  (setq *now* (+ *now* cycles))
  nil)

;;; ---- events --------------------------------------------------------------------------------

(defconstant ev-vsync 0)
(define-event-slots ev-count 1 run-event)

;; Machine generic timer hook (redefines ISA.A64:A64-COUNTER)
(defun a64-counter (cpu)
  (declare (type a64 cpu) (ignore cpu))
  (floor (* *now* +cnt-num+) +cnt-den+))
