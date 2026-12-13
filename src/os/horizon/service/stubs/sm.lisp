;;;; sm.lisp - the IPC declarations of sm's interfaces that have no body here yet.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Imported once from the user's all_ipc.json ([ALLIPC]) and Switch-Ghidra-Guides' IPC dumps
;;;; ([SWGHIDRA]); edited here from then on (README.md in this folder).

(in-package :os.horizon.service)

(defipc-interface "nn::sm::detail::IManagerInterface" :services ("sm:m") :fallback "stub_ok")

(defipc-command "nn::sm::detail::IManagerInterface" 0 "RegisterProcess"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::sm::detail::IManagerInterface" 1 "UnregisterProcess"
  :unserved t :nosig t :firmware "0.0.0+")
