;;;; hpet.lisp - tests of the HPET's timers: periodic and one-shot, 32-bit mode as Linux programs it, the wrap.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A timer of the test's own; the sequence is Linux 6.1's
;;;; hpet_clkevt_set_state_periodic (the configuration with ENABLE,
;;;; PERIODIC, SETVAL and 32BIT, the comparator written twice: the first
;;;; match, then the period), as the wattOS kernel ran it at boot.

(in-package :dev.timer.hpet)

(declaim (type hpet *h*) (type u32 *fails*))
(defparameter *h* (make-hpet))
(defparameter *fails* 0)

(defun chk (what got want)
  (declare (type u64 got want))
  (host-write-string (if (= got want) "ok " "FAIL ")) (host-write-string what) (host-write-string ": ")
  (host-write-hex got 8)
  (unless (= got want)
    (host-write-string " want ") (host-write-hex want 8)
    (setq *fails* (+ *fails* 1)))
  (host-newline))

(defun main ()
  ;; periodic in 32-bit mode: the comparator's high half is not the reset's ones
  (hpet-reset *h*)
  (hpet-advance *h* 1000)
  (hpet-write *h* #x10 4 0)
  (hpet-write *h* #x100 4 #x14C)
  (hpet-write *h* #x108 4 1000000)
  (hpet-write *h* #x108 4 1000000)
  (hpet-write *h* #x10 4 3)
  (chk "32-bit configuration" (hpet-read *h* #x100 4) #x13C)
  (chk "32-bit comparator" (hpet-read *h* #x108 4) 1000000)
  (chk "comparator high half" (hpet-read *h* #x10C 4) 0)
  (hpet-advance *h* 900000)
  (chk "not yet" (hpet-take-fired *h*) 0)
  (hpet-advance *h* 1001000)
  (chk "fired" (hpet-take-fired *h*) 1)
  (chk "next period" (hpet-read *h* #x108 4) 2000000)
  (chk "ticks to it" (hpet-next-event *h*) 1000000)
  ;; a 64-bit timer keeps the high half written
  (hpet-reset *h*)
  (hpet-write *h* #x100 4 #x4)
  (hpet-write *h* #x108 4 500)
  (chk "64-bit comparator" (hpet-read *h* #x10C 4) #xFFFFFFFF)
  (hpet-write *h* #x10C 4 0)
  (hpet-write *h* #x10 4 1)
  (hpet-advance *h* 600)
  (chk "one-shot fired" (hpet-take-fired *h*) 1)
  (hpet-advance *h* 5000)
  (chk "one-shot once" (hpet-take-fired *h*) 0)
  ;; a 32-bit comparator below the counter's low half matches after the wrap
  (hpet-reset *h*)
  (hpet-write *h* #x10 4 1)
  (hpet-advance *h* #x1FFFFFF00)
  (hpet-write *h* #x100 4 #x104)
  (hpet-write *h* #x108 4 #x10)
  (chk "ticks to the wrap" (hpet-next-event *h*) #x110)
  (host-write-string "failures: ") (host-write-udec *fails*)
  (host-newline))

#-ctil (main)
