;;;; package.lisp - the DEV.TIMER.RTC package: an MC146818 real-time clock and its CMOS RAM.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.timer.rtc
  (:use :cl :core :lib :dev)
  (:export
    #:rtc #:make-rtc #:+rtc-hz+ #:rtc-reset #:rtc-read #:rtc-write #:rtc-cmos #:rtc-set-cmos #:rtc-advance
    #:rtc-line #:rtc-next-event #:rtc-set-epoch))
