;; A64's atomics from four threads lowered to C in the host mode
;; (tests/sched/hostmode.lisp, lsekern.lisp): each guest thread a host
;; thread, the SVCs under the machine lock, the atomics host atomics
;; (the a64-cas switch); 20000 iterations a thread.
(in-package :os.horizon.kernel)

(define-entry main "main" ()
  (host-wmem-reserve +aspace-bits+)
  (lse-run 20000))

#-ctil (main)
