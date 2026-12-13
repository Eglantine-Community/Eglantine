;; time:u (src/os/horizon/service/time.lisp) in host mode (tests/sched/hostmode.lisp):
;; on host threads CNTPCT_EL0 reads host-a64-counter (the host's monotonic clock, non-zero
;; at boot) rather than clock-now (0 at boot). Shared memory carries steady base 0, so
;; libnx computes context.offset + floor(armTicksToNs(CNTPCT_EL0), 1e9): IPC and shared
;; memory must agree with each other and with host file timestamps.
(in-package :os.horizon.ipc)

(defconstant +shm-va+ #x20000000)

(defparameter *uptime-sec* 55650)      ; host monotonic uptime at launch (non-zero)
(defparameter *uptime-half* 1)         ; +0.5 s in sub-second ticks
(defparameter *wall-sec* 1797014566)   ; host POSIX time at launch

(defun os.horizon.service::time-counter-ticks ()
  (+ (* *uptime-sec* isa.a64:+a64-cntfrq+)
     (if (= *uptime-half* 1) (floor isa.a64:+a64-cntfrq+ 2) 0)))

(defun os.horizon.service::time-host-usec ()
  (* *wall-sec* 1000000))

(defun counter-ns ()
  (let* ((ticks (os.horizon.service::time-counter-ticks))
         (secs (floor ticks isa.a64:+a64-cntfrq+))
         (rem (mod ticks isa.a64:+a64-cntfrq+)))
    (+ (* secs 1000000000) (floor (* rem 1000000000) isa.a64:+a64-cntfrq+))))

(boot)
(defparameter *tu* (open-service "time:u"))
(defparameter *user* (ask-h *tu* 0 '() "time:u GetStandardUserSystemClock"))
(defparameter *steady* (ask-h *tu* 2 '() "time:u GetStandardSteadyClock"))

(format t "~%---- host mode clocks at launch~%")
(request 4 0 '())
(ask *steady* "ISteadyClock GetCurrentTimePoint" 6)
(check "steady clock matches CNTPCT_EL0 seconds" (reply64 0) *uptime-sec*)

(request 4 0 '())
(ask *user* "ISystemClock GetCurrentTime" 2)
(check "user clock matches host wall time" (reply64 0) *wall-sec*)

(request 4 2 '())
(ask *user* "ISystemClock GetSystemClockContext" 8)
(defparameter *context* (loop for i below 8 collect (reply32 i)))
(defparameter *offset* (logior (first *context*) (ash (second *context*) 32)))
(check "context offset is wall minus steady" *offset* (- *wall-sec* *uptime-sec*))

(request 4 300 *context*)
(ask *tu* "CalculateMonotonicSystemClockBaseTimePoint" 2)
(check "monotonic base time point matches context offset" (reply64 0) *offset*)

(format t "~%---- shared memory agrees with CNTPCT_EL0 and file dates~%")
(request 4 20 '())
(ask *tu* "GetSharedMemoryNativeHandle" 0)
(defparameter *shm* (first *handles*))
(format t "MapSharedMemory: ~X~%" (map-shm *shm* +shm-va+ #x1000 1))
(defparameter *shm-base* (wr64 (+ +shm-va+ 8 #x18)))
(defparameter *shm-off* (wr64 (+ +shm-va+ #x40 #x20)))
(defparameter *shm-adj-tp* (wr64 (+ +shm-va+ #xD8 #x38)))
(check "shared memory steady base is 0 ns" *shm-base* 0)
(check "shared memory user context offset matches IPC" *shm-off* *offset*)
(check "continuous adjustment time point matches CNTPCT_EL0 ns" *shm-adj-tp* (+ (* *uptime-sec* 1000000000) 500000000))
(check "libnx shm GetCurrentTime matches host wall time"
       (+ *shm-off* (floor (+ *shm-base* (counter-ns)) 1000000000))
       *wall-sec*)
(check "file timestamp matches libnx shm GetCurrentTime"
       (os.horizon.service::time-guest-date *wall-sec*)
       (+ *shm-off* (floor (+ *shm-base* (counter-ns)) 1000000000)))

(format t "~%---- 15 s later~%")
(incf *uptime-sec* 15)
(incf *wall-sec* 15)
(request 4 0 '())
(ask *steady* "ISteadyClock GetCurrentTimePoint, 15 s on" 6)
(check "steady clock advances by 15 s" (reply64 0) *uptime-sec*)
(request 4 0 '())
(ask *user* "ISystemClock GetCurrentTime, 15 s on" 2)
(check "IPC user clock advances by 15 s" (reply64 0) *wall-sec*)
(check "libnx shm GetCurrentTime advances by 15 s"
       (+ *shm-off* (floor (+ *shm-base* (counter-ns)) 1000000000))
       *wall-sec*)
(format t "requests with no body here: ~D, to undeclared commands: ~D~%" *ipc-todo* *ipc-unknown*)
