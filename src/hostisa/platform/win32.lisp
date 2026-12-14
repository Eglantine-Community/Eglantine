;;;; win32.lisp - the win32 resolute's threads and waits as commands (XSPE_PLATFORM=win32): a helper's hand-off, the wait.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; docs/hostisa.md. A helper is a Win32 thread woken by an auto-reset event (SetEvent, WaitForSingleObject); the
;;;; run loop's wait is Sleep, in whole milliseconds, with the timer at 1 ms (timeBeginPeriod(1)). Measured by
;;;; tests/hostisa/w32cal.c on a Dell Latitude D600 (Pentium M 1.4 GHz, one core), Windows 98 SE 4.10.2222,
;;;; 2026-12-14, 1000 samples, ns. Windows 9x keeps no thread times (GetThreadTimes is NT's), so the wait's own CPU
;;;; is not measured and stays the declared 0.

(in-package :isel)

(defhostisa win32 :row ("XSPE_PLATFORM" "win32"))

(defhostcmd win32 helper-handoff
  :kind :issue :cost (:cpu 11737 :p99 14248))  ; SetEvent to the other thread's return from WaitForSingleObject

(defhostcmd win32 mux-wait
  :kind :wait :on :kernel
  :late 754 :p99 419736)                        ; Sleep(1) at timeBeginPeriod(1): its lateness

(defhostcmd win32 kernel-wait
  :kind :wait :on :kernel
  :cost (:cpu 0))                               ; not measured on Windows 9x (no thread times)
