;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "ITransferTaskListController"
  :namespace "Service::OLSC"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ITransferTaskListController\"}")
  (register "nn::olsc::srv::ITransferTaskListController"
    (5 (d "GetTransferTaskEndEventNativeHandleHolder"))
    (8 (d "StopNextTransferTaskExecution"))
    (9 (d "GetTransferTaskStartEventNativeHandleHolder"))
    (16 (d "GetTransferTaskCount"))
    (21 (d "GetTransferTaskProgress"))
    (24 (d "GetCurrentTransferTaskInfo"))
    (25 (d "FindTransferTaskInfo"))))
