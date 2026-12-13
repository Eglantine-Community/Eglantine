;; am's ISelfController GetGraphicsSupervisor (2000) on the Switch
;; (src/os/horizon/service/gsv.lisp, with src/os/horizon/params.lisp): a
;; command that the Switch does not have. No source shows a Switch firmware
;; with command 2000 (ScarletNX answers it on each machine, with no gate),
;; so the nx machine refuses it by name: UnknownMethodId (10-221, 0x1BA0A),
;; no session, the refusal said once and counted. The ounce machine's
;; answer, a session of gsv, is horizon_gsv's (gsvsvc.lisp).
(in-package :os.horizon.ipc)

(boot)
(defparameter *oe* (open-service "appletOE"))
(request 4 0 '(0 0) :pid t :copy (list #xFFFF8001))
(ask *oe* "OpenApplicationProxy" 0)
(defparameter *proxy* (first (last *handles*)))
(defparameter *self* (ask-h *proxy* 1 '() "GetSelfController"))
(request 4 2000 '())
(check "GetGraphicsSupervisor: UnknownMethodId" (ask *self* "GetGraphicsSupervisor" 0) #x1BA0A)
(check "no session" *handles* nil)
(request 4 2000 '())
(check "the same again, said once" (ask *self* "GetGraphicsSupervisor" 0) #x1BA0A)
(format t "commands with no body: ~D, undeclared: ~D~%" *ipc-todo* *ipc-unknown*)
