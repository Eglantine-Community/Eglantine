;;;; stubs.lisp - the stand-in interface of the declarations whose objects name no interface.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; An object that a declaration gives or takes, of an interface that the IPC dumps ([SWGHIDRA]) do not name:
;;;; each of its commands is answered as stub_ok answers one (dispatch.lisp).

(in-package :os.horizon.service)

(defipc-interface "xspe::stub::IObject" :fallback "stub_ok")
