;; Part 6 of kern.s lowered in the host mode (tests/sched/hostmode.lisp), each guest thread a host thread, run in
;; short runs through horizon-run as the kit runs the kernel. Between two runs the binary's thread does the
;; machine's work alone (a frame shown, the presenter closed at the end): a thread back from its code at a call
;; waits for the next run (src/core/sched/host.lisp), so no QueryMemory writes a record while the run is stopped. The
;; services' tick at a run's start has the machine lock, as a call has it.
(in-package :os.horizon.kernel)

(declaim (type u64 *tick-locked* *tick-unlocked*))
(defparameter *tick-locked* 0)     ; the services' ticks that had the machine lock
(defparameter *tick-unlocked* 0)   ; those that had not

;; the services' tick (the service area is not loaded here): whether it has the machine lock
(defun os.horizon.ipc:services-tick (now)
  (declare (type u64 now) (ignorable now))
  (if (= (host-sched-held) 1)
      (setq *tick-locked* (+ *tick-locked* 1))
      (setq *tick-unlocked* (+ *tick-unlocked* 1)))
  nil)

(defconstant +stop-runs+ 40)       ; the short runs
(defconstant +stop-run-max+ 20000) ; the instructions of a short run
(defconstant +stop-wait-us+ 2000)  ; how long the binary's thread waits between two runs

(defun stop-record (i) (declare (type u32 i)) (+ *res* #x10 (* i #x30)))

(defun stop-wait (us)
  "US microseconds of the host's clock, the run stopped"
  (declare (type u64 us))
  (let ((t0 (host-sched-usec)))
    (declare (type u64 t0))
    (loop (when (>= (wrap 64 (- (host-sched-usec) t0)) us) (return))))
  nil)

(defun stop-written ()
  "the records a QueryMemory wrote since they were cleared"
  (let ((n 0))
    (declare (type u32 n))
    (dotimes (i 4) (unless (= (wr64 (stop-record i)) 0) (setq n (+ n 1))))
    n))

(define-entry main "main" ()
  (host-wmem-reserve +aspace-bits+)
  (host-write-string "part 6")
  (host-newline)
  (when (= (kern-load) 1)
    (kernel-reset)
    (vm-boot +code-base+)
    (kernel-boot *program-entry* 6 +code-base+ 44 0)
    (let ((runs 0) (written 0))
      (declare (type u64 runs written))
      (dotimes (r +stop-runs+)
        (declare (ignorable r))
        (horizon-run #xFFFFFFFFFFFFFFFF +stop-run-max+)
        (when (= *sched-stop* sched-stop-max-steps) (setq runs (+ runs 1)))
        (dotimes (i 4) (ww64 (stop-record i) 0))
        (stop-wait +stop-wait-us+)
        (setq written (+ written (stop-written))))
      ;; the threads end, the main thread joins the workers and the process exits
      (ww32 *res* 1)
      (horizon-run #xFFFFFFFFFFFFFFFF 100000000)
      (show "stop" *sched-stop*)
      (show "short runs that stopped at their limit" runs)
      (show "records written while the run was stopped" written)
      (show "services' ticks without the machine lock" *tick-unlocked*)
      (show "services' ticks with it, one a run" (if (= *tick-locked* (+ +stop-runs+ 1)) 1 0)))))

#-ctil (main)
