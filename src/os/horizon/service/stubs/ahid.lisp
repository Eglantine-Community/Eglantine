;;;; ahid.lisp - the IPC declarations of ahid's interfaces that have no body here yet.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Imported once from the user's all_ipc.json ([ALLIPC]) and Switch-Ghidra-Guides' IPC dumps
;;;; ([SWGHIDRA]); edited here from then on (README.md in this folder).

(in-package :os.horizon.service)

(defipc-interface "nn::ahid::ICtrlSession" :fallback "stub_ok")
(defipc-interface "nn::ahid::IReadSession" :fallback "stub_ok")
(defipc-interface "nn::ahid::IServerSession" :services ("ahid:cd") :fallback "stub_ok")
(defipc-interface "nn::ahid::IWriteSession" :fallback "stub_ok")
(defipc-interface "nn::ahid::hdr::ISession" :services ("ahid:hdr") :fallback "stub_ok")

(defipc-command "nn::ahid::ICtrlSession" 0 "GetString"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::ICtrlSession" 1 "GetCodeBook"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::ICtrlSession" 2 "GetReport"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::ICtrlSession" 3 "SetReport"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::ICtrlSession" 4 "GetIdle"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::ICtrlSession" 5 "SetIdle"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::ICtrlSession" 6 "GetProtocol"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::ICtrlSession" 7 "SetProtocol"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::ICtrlSession" 8 "GetDescriptor"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::ICtrlSession" 9 "SetDescriptor"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::ICtrlSession" 10 "GetStateChangeEvent"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::ICtrlSession" 11 "SignalStateChangeEvent"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::ICtrlSession" 12 "Write"
  :unserved t :nosig t :firmware "3.0.0+")

(defipc-command "nn::ahid::IReadSession" 0 "Read"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::IServerSession" 0 "AcquireDevice"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::IServerSession" 1 "ReleaseDevice"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::IServerSession" 2 "GetCtrlSession"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::IServerSession" 3 "GetReadSession"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::IServerSession" 4 "GetWriteSession"
  :unserved t :nosig t :firmware "1.0.0-2.3.0")

(defipc-command "nn::ahid::IWriteSession" 0 "Write"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::hdr::ISession" 0 "GetDeviceEntries"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::hdr::ISession" 1 "GetDeviceList"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::hdr::ISession" 2 "GetDeviceParameters"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::hdr::ISession" 3 "AttachDevice"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::hdr::ISession" 4 "DetachDevice"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ahid::hdr::ISession" 5 "SetDeviceFilter"
  :unserved t :nosig t :firmware "6.0.0+")
