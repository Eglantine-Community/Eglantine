;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IOlscServiceForSystemService"
  :namespace "Service::OLSC"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"olsc:s\"}")
  (register "nn::olsc::srv::IOlscServiceForSystemService"
    (0 (d "GetTransferTaskListController"))
    (1 (d "GetRemoteStorageController"))
    (2 (d "GetDaemonController"))
    (105 (d "GetTransferTaskErrorInfo"))
    (200 (d "GetDataTransferPolicy"))
    (10000 (d "GetOlscServiceForSystemService"))))
