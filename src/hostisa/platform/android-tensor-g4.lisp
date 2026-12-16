;;;; android-tensor-g4.lisp - the Pixel 9's Tensor G4 rows for Android's threads and waits, over android.lisp's.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; docs/hostisa.md. XSPE_HOSTISA_DEVICE=tensor-g4 loads this after platform/android.lisp, whose calls it
;;;; declares again with the device's measured prices (a later DEFHOSTCMD replaces the call's props).
;;;;
;;;; tests/hostisa/platprobe.c on the attached Pixel 9 (Tensor G4, Android 17, GrapheneOS, kernel 6.1.194),
;;;; 2026-12-14, ns. Five runs; the row is their median, its :p99 the median of the runs' p99s:
;;;;
;;;;   command          the five runs                                median    p99 (max)
;;;;   helper-handoff   38574 37883 33569 38086 36987                37883     889526 (1460205)
;;;;   mux-wait         130778 128662 133097 128418 129354           129354    1498657 (2338378)
;;;;   kernel-wait      3752 4911 3404 4344 2835                     3752      -
;;;;
;;;; The runs before these (the issue's) measured 34912/45166/41504, 142985/149821/148112 and
;;;; 7457/10470/19669: the same order, and the p99 of a handoff is the tail of the phone's scheduler, not of the
;;;; call (the runs' MAD is 3 to 19 us).

(in-package :isel)

(defhostcmd android helper-handoff
  :kind :issue :cost (:cpu 37883 :p99 889526))   ; pthread_cond_signal to the other thread's wake

(defhostcmd android mux-wait
  :kind :wait :on :kernel
  :late 129354 :p99 1498657)                     ; ppoll on the fds with a deadline: its lateness

(defhostcmd android kernel-wait
  :kind :wait :on :kernel
  :cost (:cpu 3752))                            ; a sleep's and its wake's CPU on the waiting thread
