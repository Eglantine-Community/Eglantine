;;;; guest-spu.lisp - the SPU as a guest of any host: generic front, seeds, search and proofs.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(spu-host-search spu-host-tilings spu-host-tilings-of
            verify-spu-host prove-spu-host-variant print-spu-host))

  (defvar *spu-host-tilings* nil
    "((host . plans) ...): SPU plans cached per host key in this process.")

  (defun spu-host-search (host &optional names (strategy :cover) &key (part 0) (parts 1))
    "SPU -> HOST variants via GUEST-SEARCH under (GUEST-SEEDS 'isa.spu::spu)."
    (guest-search 'isa.spu::spu (isel-host host) :names names :strategy strategy
                  :seeds (guest-seeds 'isa.spu::spu) :part part :parts parts))

  (defun spu-host-tilings (host &key (strategy :cover))
    "Proved SPU -> HOST tilings via GUEST-PLANS and the search cache."
    (or (cdr (assoc host *spu-host-tilings*))
        (let ((plans (car (auto-pair-plans (format nil "spu -> ~(~A~)" host)
                                           'isa.spu::spu (isel-host host)
                                           :strategy strategy
                                           :seeds (guest-seeds 'isa.spu::spu)))))
          (push (cons host plans) *spu-host-tilings*)
          plans)))

  (defun spu-host-tilings-of (host &optional names (strategy :cover))
    "SPU-HOST-TILINGS, or with NAMES the proved plans of those instructions alone."
    (if names
        (car (auto-pair-plans (format nil "spu -> ~(~A~):~{ ~(~A~)~}" host names)
                              'isa.spu::spu (isel-host host)
                              :names names :strategy strategy
                              :seeds (guest-seeds 'isa.spu::spu)))
        (spu-host-tilings host :strategy strategy)))

  (defun verify-spu-host (host name variant samples)
    (verify-guest-variant 'isa.spu::spu (isel-host host) name variant samples))

  (defun prove-spu-host-variant (host name variant)
    (prove-guest-variant 'isa.spu::spu (isel-host host) name variant))

  (defun print-spu-host (host &optional (samples 0) names)
    "Print SPU -> HOST tilings (with optional SAMPLES checks) and SAT proofs."
    (let ((plans (spu-host-tilings-of host names)))
      (print-guest-tilings 'isa.spu::spu (isel-host host)
                           (if names
                               plans
                               (loop for i in (isa-insn-list 'isa.spu::spu)
                                     collect (or (assoc (insn-name i) plans) (list (insn-name i)))))
                           :samples samples)
      (print-guest-proofs (format nil "spu -> ~(~A~)" host)
                          'isa.spu::spu (isel-host host) plans))))
