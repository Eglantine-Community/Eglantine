;; the OS.ORBIS and SYS.PS4 packages without the Orbis loader, CPU and HLE:
;; what the Orbis display (src/os/orbis/display.lisp, loaded next) and the
;; machine's display and GPU files (src/sys/ps4/display.lisp, gpu.lisp) take
;; from them, for tests that drive them directly.

(defpackage :os.orbis
  (:use :cl :core :lib)
  (:export
    #:+kdata-base+ #:*cpu-insns*
    #:display-register #:display-flip #:display-show #:display-tick #:display-queue-flip #:display-vblank-due
    #:+display-labels+ #:+display-buffers+ #:+dsp-refresh-insns+ #:*dsp-flips* #:*dsp-shown* #:*dsp-current*
    #:*dsp-vblanks* #:*dsp-flip-arg* #:*dsp-next-vblank* #:*dsp-q-count* #:*dsp-rate* #:*dsp-address*
    #:*dsp-format* #:*dsp-tiling* #:*dsp-width* #:*dsp-height* #:*dsp-pitch*))

(in-package :os.orbis)

(defconstant +kdata-base+ #xFFF00000)
(declaim (type u64 *cpu-insns*))
(defparameter *cpu-insns* 0)

(defpackage :sys.ps4
  (:use :cl :core :lib :os.orbis :isa.pm4))
