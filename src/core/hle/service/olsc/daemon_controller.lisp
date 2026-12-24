;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IDaemonController"
  :namespace "Service::OLSC"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"IDaemonController\"}")
  (register "nn::olsc::srv::IDaemonController"
    (0 (d "GetApplicationAutoTransferSetting"))
    (1 (d "SetApplicationAutoTransferSetting"))
    (2 (d "GetGlobalAutoUploadSetting"))
    (3 (d "SetGlobalAutoUploadSetting"))
    (4 (d "RunTransferTaskAutonomyRegistration"))
    (5 (d "GetGlobalAutoDownloadSetting"))
    (6 (d "SetGlobalAutoDownloadSetting"))
    (11 (d "StopAutonomyTaskExecution"))
    (12 (d "GetAutonomyTaskStatus"))))
