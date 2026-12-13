;; The Switch 2's camera context (src/os/horizon/service/gsv.lisp) through
;; am's GetGraphicsSupervisor and gsv, as the SDK's nn::camera sends it: a
;; console with no camera plugged in. Each "ok" line checks an answer
;; against ScarletNX's gsv.c and gsv.swipc (at 6954af42): 601 and 602 give
;; the session; Initialize (3) of "Default" gives a device and Finalize (4)
;; succeeds; GetEvent (21) gives an event never signaled; every other
;; command, QueryDeviceConnection (29) among them, answers the camera's
;; DeviceNotDetected (452-3, 0x7C4), said once for each.
(in-package :os.horizon.ipc)

(defun tipc-reply ()
  (let* ((special (logbitp 31 (wr32 (+ +msg+ 4))))
         (sh (if special (wr32 (+ +msg+ 8)) 0))
         (n (+ (ldb (byte 4 1) sh) (ldb (byte 4 5) sh)))
         (off (+ 8 (if special 4 0) (* 4 n))))
    (setq *handles* (loop for i below n collect (wr32 (+ +msg+ 12 (* 4 i)))))
    (values (wr32 (+ +msg+ off)) (+ off 4))))

;; TIPC command CMD with the raw words RAW on H: print WHAT, the result, N output words and the handles -> the result
(defun tipc (h cmd raw what n)
  (tipc-request cmd raw)
  (ipc-request h +msg+ +msg-size+)
  (multiple-value-bind (rc out) (tipc-reply)
    (format t "~A: ~X~@[ ~{~8,'0X~^ ~}~]~@[ handles ~{~X~^ ~}~]~%" what rc
            (when (and (= rc 0) (> n 0)) (loop for i below n collect (wr32 (+ +msg+ out (* 4 i)))))
            *handles*)
    rc))

(boot)
(defparameter *oe* (open-service "appletOE"))
(request 4 0 '(0 0) :pid t :copy (list #xFFFF8001))
(ask *oe* "OpenApplicationProxy" 0)
(defparameter *proxy* (first (last *handles*)))
(defparameter *self* (ask-h *proxy* 1 '() "GetSelfController"))
(defparameter *gsv* (ask-h *self* 2000 '() "GetGraphicsSupervisor"))

(check "CreateCameraContext" (tipc *gsv* 601 '() "CreateCameraContext" 0) 0)
(tipc *gsv* 602 '(1 0) "InitializeCameraContext 1" 0)
(defparameter *cam* (or (first *handles*) 0))
(check "a camera session" (/= *cam* 0) t)
;; "Default" in 16 bytes
(check "Initialize \"Default\"" (tipc *cam* 3 (list #x61666544 #x00746C75 0 0) "Initialize" 2) 0)
(check "GetEvent" (tipc *cam* 21 '(0) "GetEvent 0" 0) 0)
(format t "   never signaled: WaitSynchronization ~A~%" (poll *handles*))
(check "QueryDeviceConnection: DeviceNotDetected" (tipc *cam* 29 '(0 0) "QueryDeviceConnection" 0) #x7C4)
(check "another command: DeviceNotDetected" (tipc *cam* 10 '() "command 10" 0) #x7C4)
(check "the same again, said once" (tipc *cam* 29 '(0 0) "QueryDeviceConnection" 0) #x7C4)
(check "Finalize" (tipc *cam* 4 '() "Finalize" 0) 0)
(check "DestroyCameraContext" (tipc *gsv* 603 '() "DestroyCameraContext" 0) 0)
(format t "commands with no body: ~D, undeclared: ~D~%" *ipc-todo* *ipc-unknown*)
