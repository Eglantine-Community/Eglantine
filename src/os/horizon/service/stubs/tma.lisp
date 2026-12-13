;;;; tma.lisp - the IPC declarations of tma's interfaces that have no body here yet.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Imported once from the user's all_ipc.json ([ALLIPC]) and Switch-Ghidra-Guides' IPC dumps
;;;; ([SWGHIDRA]); edited here from then on (README.md in this folder).

(in-package :os.horizon.service)

(defipc-interface "nn::tma::IDirectoryAccessor" :fallback "stub_ok")
(defipc-interface "nn::tma::IFileAccessor" :fallback "stub_ok")
(defipc-interface "nn::tma::IFileManager" :fallback "stub_ok")
(defipc-interface "nn::tma::IHtcManager" :fallback "stub_ok")
(defipc-interface "nn::tma::IHtcsManager" :fallback "stub_ok")
(defipc-interface "nn::tma::ISocket" :fallback "stub_ok")

(defipc-command "nn::tma::IDirectoryAccessor" 0 "GetEntryCount"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IDirectoryAccessor" 1 "ReadDirectory"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IDirectoryAccessor" 2 "SetPriorityForDirectory"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IDirectoryAccessor" 3 "GetPriorityForDirectory"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileAccessor" 0 "ReadFile"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileAccessor" 1 "WriteFile"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileAccessor" 2 "GetFileSize"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileAccessor" 3 "SetFileSize"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileAccessor" 4 "FlushFile"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileAccessor" 5 "SetPriorityForFile"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileAccessor" 6 "GetPriorityForFile"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileManager" 0 "OpenFile"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileManager" 1 "FileExists"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileManager" 2 "DeleteFile"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileManager" 3 "RenameFile"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileManager" 4 "GetIOType"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileManager" 5 "OpenDirectory"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileManager" 6 "DirectoryExists"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileManager" 7 "CreateDirectory"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileManager" 8 "DeleteDirectory"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileManager" 9 "RenameDirectory"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileManager" 10 "CreateFile"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileManager" 11 "GetFileTimeStamp"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IFileManager" 12 "GetCaseSensitivePath"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcManager" 0 "GetEnvironmentVariable"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcManager" 1 "GetEnvironmentVariableLength"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcManager" 2 "BindHostConnectionEvent"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcManager" 3 "BindHostDisconnectionEvent"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcManager" 4 "BindHostConnectionEventForSystem"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcManager" 5 "BindHostDisconnectionEventForSystem"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcManager" 6 "GetBridgeIpAddress"
  :unserved t :nosig t :firmware "3.0.0+")

(defipc-command "nn::tma::IHtcManager" 7 "GetBridgePort"
  :unserved t :nosig t :firmware "3.0.0+")

(defipc-command "nn::tma::IHtcManager" 8 "SetCradleAttached"
  :unserved t :nosig t :firmware "3.0.0+")

(defipc-command "nn::tma::IHtcManager" 9 "GetBridgeSubnetMask"
  :unserved t :nosig t :firmware "4.0.0+")

(defipc-command "nn::tma::IHtcManager" 10 "GetBridgeMacAddress"
  :unserved t :nosig t :firmware "4.0.0+")

(defipc-command "nn::tma::IHtcManager" 11 "GetWorkingDirectoryPath"
  :unserved t :nosig t :firmware "6.0.0+")

(defipc-command "nn::tma::IHtcManager" 12 "GetWorkingDirectoryPathSize"
  :unserved t :nosig t :firmware "6.0.0+")

(defipc-command "nn::tma::IHtcManager" 13 "RunOnHostStart"
  :unserved t :nosig t :firmware "6.0.0+")

(defipc-command "nn::tma::IHtcManager" 14 "RunOnHostResults"
  :unserved t :nosig t :firmware "9.0.0+")

(defipc-command "nn::tma::IHtcManager" 15 "SetBridgeIpAddress"
  :unserved t :nosig t :firmware "20.0.0+")

(defipc-command "nn::tma::IHtcManager" 16 "SetBridgeSubnetMask"
  :unserved t :nosig t :firmware "20.0.0+")

(defipc-command "nn::tma::IHtcManager" 17 "SetBridgePort"
  :unserved t :nosig t :firmware "20.0.0+")

(defipc-command "nn::tma::IHtcManager" 18 "GetBridgeSerialNumber"
  :unserved t :nosig t :firmware "20.0.0+")

(defipc-command "nn::tma::IHtcManager" 19 "GetBridgeFwVersion"
  :unserved t :nosig t :firmware "20.0.0+")

(defipc-command "nn::tma::IHtcManager" 20 "ResetBridgeSettings"
  :unserved t :nosig t :firmware "20.0.0+")

(defipc-command "nn::tma::IHtcManager" 21 "BeginUpdateBridge"
  :unserved t :nosig t :firmware "19.0.0+")

(defipc-command "nn::tma::IHtcManager" 22 "ContinueUpdateBridge"
  :unserved t :nosig t :firmware "19.0.0+")

(defipc-command "nn::tma::IHtcManager" 23 "EndUpdateBridge"
  :unserved t :nosig t :firmware "19.0.0+")

(defipc-command "nn::tma::IHtcManager" 24 "GetBridgeType"
  :unserved t :nosig t :firmware "19.0.0+")

(defipc-command "nn::tma::IHtcManager" 25 "GetBridgeDefaultGateway"
  :unserved t :nosig t :firmware "20.0.0+")

(defipc-command "nn::tma::IHtcManager" 26 "SetBridgeDefaultGateway"
  :unserved t :nosig t :firmware "20.0.0+")

(defipc-command "nn::tma::IHtcManager" 27 "GetBridgeDhcp"
  :unserved t :nosig t :firmware "20.0.0+")

(defipc-command "nn::tma::IHtcManager" 28 "SetBridgeDhcp"
  :unserved t :nosig t :firmware "20.0.0+")

(defipc-command "nn::tma::IHtcManager" 29 "GetBridgeProgramVersion"
  :unserved t :nosig t :firmware "21.0.0+")

(defipc-command "nn::tma::IHtcsManager" 0 "Socket"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 1 "Close"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 2 "Connect"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 3 "Bind"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 4 "Listen"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 5 "Accept"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 6 "Recv"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 7 "Send"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 8 "Shutdown"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 9 "Fcntl"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 10 "GetPeerNameAny"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 11 "GetDefaultHostName"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 12 "CreateSocketOld"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 13 "CreateSocket"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 100 "RegisterProcessId"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::IHtcsManager" 101 "MonitorManager"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::ISocket" 0 "Close"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::ISocket" 1 "Connect"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::ISocket" 2 "Bind"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::ISocket" 3 "Listen"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::ISocket" 4 "Accept"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::ISocket" 5 "Recv"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::ISocket" 6 "Send"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::ISocket" 7 "Shutdown"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::tma::ISocket" 8 "Fcntl"
  :unserved t :nosig t :firmware "0.0.0+")
