;;;; winmm.lisp - the input host XSPE_INPUT_HOST=winmm (tools/ctil/resolute/win32/hidmsg.c): the win_gdi or win_raw
;;;; window's keystroke and mouse button messages on its pump thread, winmm's joysticks polled by the run's pump.
;;;; Forced: the messages come on the thread that owns the window, as rawinput's.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; docs/hostisa.md, "Input back ends". The pump's calls as commands; :delivers what reaches the guest side
;;;; (hidsolve, src/lib/hidpath.lisp: (device :form :stream|:events|:sample :encoding :by CALL :cost (:ops N)));
;;;; :thread (:forced WAY) where the platform runs it. Costs marked estimate are not measured.
;;;; joy-get-pos: tests/hostisa/w32cal.c on the D600 (Windows 98 SE), 2026-12-14, 1000 samples, with no joystick
;;;; (its error path: a joystick's own read is not measured; an absent one is asked once a second, not each pump).

(in-package :isel)

(defhostisa input-winmm :row ("XSPE_INPUT_HOST" "winmm") :pump hidb-pump :events 2
  :thread (:forced :helper)
  :delivers ((keyboard :form :events :encoding :pc-set1 :by key-message :cost (:ops 8))   ; lParam's make code
             (pointer :form :events :encoding :abstract :by key-message :cost (:ops 6))
             (pad :form :sample :encoding :abstract :by joy-get-pos :cost (:ops 24))))

(defhostcmd input-winmm key-message :kind :issue :cost (:cpu 1000 :p99 4000))   ; estimate: the window procedure's note
(defhostcmd input-winmm joy-get-pos :kind :poll :cost (:cpu 4051 :p99 4191))   ; measured, no joystick (above)
(defhostcmd input-winmm hidb-pump :kind :poll :cost (:cpu 8102 :p99 8382)
  :splits ((joy-get-pos) (joy-get-pos)))                                        ; JOYSTICKID1 and JOYSTICKID2
