;;;; nd.lisp - the IPC declarations of nd's interfaces that have no body here yet.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Imported once from the user's all_ipc.json ([ALLIPC]) and Switch-Ghidra-Guides' IPC dumps
;;;; ([SWGHIDRA]); edited here from then on (README.md in this folder).

(in-package :os.horizon.service)

(defipc-interface "nn::nd::detail::IServiceForSystem" :services ("nd:sys") :fallback "stub_ok")

(defipc-command "nn::nd::detail::IServiceForSystem" 0 "GetReceivableNeighborInfoCountMax"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 10 "IsNeighborDetectionEnabled"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 200 "SetSystemData"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 201 "ClearSystemData"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 203 "GetReceivableNeighborInfoCountForSystem"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 204 "ReceiveNeighborInfoForSystem"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 205 "SetSender"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 206 "GetSender"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 207 "CreateScannerForSystem"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 208 "CreateReceiveEventHolderForSystem"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 223 "EnableNeighborDetection"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 224 "DisableNeighborDetection"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 226 "EnablePowerSave"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 227 "DisablePowerSave"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 228 "IsPowerSaveEnabled"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 232 "ClearBlockedUsers"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 233 "GetBlockedUserCount"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 234 "BlockUserByLocalUserId"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 235 "BlockUserByNetworkUserId"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 236 "UnblockUserByLocalUserId"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 237 "UnblockUserByNetworkUserId"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 240 "DeleteApplication"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 250 "InitializeApplicationInfo"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 260 "CreateAccountSystemSaveDataAccessSuppressor"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 300 "AddReceivedNeighborInfoForSystemForDebug"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 301 "GetSendDataForDebug"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 302 "ClearReceiveCounterForDebug"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 303 "GetNextReceiveCounterForDebug"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 304 "ListBlockedUsersForDebug"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 305 "RefreshSendDataIdForDebug"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 306 "ReloadFwdbgSettingsForDebug"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 307 "EnableApplicationForDebug"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 308 "GetNextReceiveCountersForDebug"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 309 "ListApplicationInfoForDebug"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 310 "SetApplicationDataForDebug"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 400 "GetNetworkUserId"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::nd::detail::IServiceForSystem" 401 "DeleteNetworkUserId"
  :unserved t :nosig t :firmware "0.0.0+")
