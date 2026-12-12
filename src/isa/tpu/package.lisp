;;;; package.lisp - the ISA.TPU package: Google's first Tensor Processing Unit, its five key instructions as semantics.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.tpu
  (:use :cl :core)
  (:export
    #:tpu #:make-tpu #:tpu-exc #:tpu-fault #:tpu-halted #:tpu-fifo-count
    #:+exc-none+ #:+exc-ub-range+ #:+exc-acc-range+ #:+exc-wm-range+ #:+exc-fifo-full+ #:+exc-no-weights+
    #:+exc-refused+
    #:+wm-base+ #:+ub-base+ #:+acc-base+ #:+host-base+
    #:tpu-read-host-memory #:tpu-write-host-memory #:tpu-read-weights #:tpu-matrix-multiply #:tpu-convolve
    #:tpu-activate #:tpu-sync #:tpu-nop #:tpu-halt #:tpu-refused-insn
    #:tpu-byte #:tpu-set-byte #:tpu-acc #:tpu-set-acc))
