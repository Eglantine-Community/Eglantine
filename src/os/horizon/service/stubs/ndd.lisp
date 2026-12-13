;;;; ndd.lisp - the IPC declarations of ndd's interfaces that have no body here yet.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Imported once from the user's all_ipc.json ([ALLIPC]) and Switch-Ghidra-Guides' IPC dumps
;;;; ([SWGHIDRA]); edited here from then on (README.md in this folder).

(in-package :os.horizon.service)

(defipc-interface "nn::ndd::IService" :fallback "stub_ok")

(defipc-command "nn::ndd::IService" 0 "EnableAutoCommunication"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 1 "DisableAutoCommunication"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 2 "IsAutoCommunicationEnabled"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 3 "EnablePowerSave"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 4 "DisablePowerSave"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 5 "IsPowerSaveEnabled"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 6 "IsNetworkActive"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 7 "AcquireSendDataUpdateEvent"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 8 "AddSendData"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 9 "ClearSendData"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 10 "GetSendData"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 11 "AcquireReceiveDataEvent"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 12 "GetCurrentReceiveDataCounter"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 13 "GetOldestReceiveDataCounter"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 14 "GetNextReceiveDataCounter"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 15 "GetAvailableReceiveDataCount"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 16 "GetRecentReceiveDataCounter"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 17 "GetReceiveData"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 18 "AddReceiveData"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 19 "ClearReceiveData"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 20 "ClearDataIdFilter"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 21 "AcquireDeviceScanEvent"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 22 "StartDeviceScan"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 23 "CancelDeviceScan"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::ndd::IService" 24 "GetDeviceScanResult"
  :unserved t :nosig t :firmware "0.0.0+")
