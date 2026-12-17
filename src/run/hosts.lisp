;;;; hosts.lisp - the host interfaces of an emulator binary: arguments, settings, real time.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A binary reads its command line byte by byte (the options are compared
;;;; with literals by macros, cli.lisp) and hands the options that are platform
;;;; settings to the platform, which keeps them for its resolutes
;;;; (tools/ctil/resolute/common/setting.h: PRESENT_DUMP, --dump-frames's,
;;;; say), through the command line's host interfaces every binary has
;;;; (src/core/setting.lisp); it paces the machine's virtual clock to the
;;;; host's real one (pace.lisp).
;;;;
;;;; The references keep everything in memory: *REF-HOST-ARGS* (src/core) is
;;;; the command line, the clock is simulated and sleeping advances it.

(in-package :run)

(defvar *ref-real-usec* 0 "Reference only: the simulated real clock")

;; the command line's bytes, the settings it gives, the console's error text and the exit status are every
;; binary's (src/core/setting.lisp)

;; monotonic real time: microseconds since the first call
(defhost host-real-usec () u64
  *ref-real-usec*)

;; sleep about US microseconds of real time
(defhost host-sleep-usec ((us u64)) nil
  (setq *ref-real-usec* (+ *ref-real-usec* us))
  nil)

;; the frame's one deadline wait (docs/hostisa.md, "The run time"): 1 when the build's command-ISA table drives
;; the run loop (asked once, after the presenter opened); the reference has none
(defhost host-frame-on () u32
  0)

;; a guest frame ended: sleep to the next one's start by the table (the vblank it aims at less the lead, the
;; window's events pumped meanwhile), DUE-US the real time at which the virtual clock's next frame is due ->
;; the microseconds slept
(defhost host-frame-wait ((due-us u64)) u64
  (when (> due-us *ref-real-usec*)
    (setq *ref-real-usec* due-us))
  0)

(define-host-setting "FRAME_TABLE" "0"
  "0 disables the build's frame deadline wait table and keeps the 2 ms pace (default 1: enabled)"
  :when (:os :unix :win32))
(define-host-setting "FRAME_CRTC" "MODE"
  "frame deadline phase source: real (display vblank) or fake (synthetic) (default: automatic)"
  :when (:os :unix :win32))
(define-host-setting "FRAME_STATS" "1"
  "print frame pacing latency statistics at exit; 2 also logs GPU submission stats on Vulkan (default 0: off)"
  :when (:os :unix :win32))

;; the signal that asked the binary to stop (SIGTERM, SIGINT), 0 for none
(defvar *ref-stop-signal* 0 "Reference only: the signal a test pretends was sent")
(defhost host-stop-requested () s32
  *ref-stop-signal*)

;; host-fresh-line is core's (src/core/console.lisp): ~& and FRESH-LINE need it

;;; ---- scripted input and the control mode (docs/run.md, "Scripted input")

;; apply the pad script's lines (the setting PAD_SCRIPT) due once FRAME flips
;; have happened. Reference: no script.
(defhost host-pad-script-step ((frame u64)) nil
  nil)

;; the control mode's next command, read from the platform's input (unix:
;; stdin) at FRAME; pad commands are applied by the platform and logged
;; (the setting CONTROL_LOG) -> 0 quit, 1 run (HOST-CONTROL-ARG frames),
;; 2 a pad command done, 3 shot, 4 status, 5 not a command, 6 save and 7
;; load a state (below), 8 trace the draws of HOST-CONTROL-ARG frames.
;; Reference: quit.
(defhost host-control-read ((frame u64)) u32
  0)

;; the control mode waits for its next command: 1 once it can be read without waiting (or the input ended), 0
;; after USEC microseconds with none, so that the caller tends the window in between; the tests' hand's lines due
;; by FRAME (the setting PAD_LIVE) apply meanwhile. Reference: ready.
(defhost host-control-wait ((frame u64) (usec u32)) u32
  1)

;; 1 once the tests' hand (the setting PAD_LIVE) closed the window, its line "close". Reference: never.
(defhost host-hand-close () u8
  0)

;; the argument of the last command (run: frames)
(defhost host-control-arg () u64
  0)

;;; ---- save states (docs/run.md, "Save states")
;;;
;;; The file is the last save or load command's (codes 6 and 7 of
;;; host-control-read), else the setting LOAD_STATE. A state holds the globals
;;; of the description's DEFINE-STATE, the platform's share of the machine
;;; (pad 0, the guest's open host files) and guest memory, the wide space's too. The references
;;; have no files: nothing to save or load.

;; save the machine's state -> 0, or negative: no file or state (-1), the file
;; cannot be written (-2), guest memory cannot be read (-3), the wide space has aliases or is the host's own
;; (-4, said)
(defhost host-state-save () s32
  -1)

;; 1 when a load has a file to read (the last save or load command's, or
;; LOAD_STATE), 0 when it has none
(defhost host-state-given () u8
  (if (gethash "LOAD_STATE" *ref-host-settings*) 1 0))

;; load the machine's state -> 0, 1 when there is no file to load, or
;; negative: no state in this build (-1), no such file (-2), not a state of
;; this machine (-3; nothing changed but the guest's open host files)
(defhost host-state-load () s32
  1)
