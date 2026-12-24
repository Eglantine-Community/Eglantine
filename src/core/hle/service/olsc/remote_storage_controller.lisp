;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IRemoteStorageController"
  :namespace "Service::OLSC"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"IRemoteStorageController\"}")
  (register "nn::olsc::srv::IRemoteStorageController"
    (14 (d "GetDataNewnessByApplicationId"))
    (18 (d "GetDataInfo"))
    (22 (d "GetSecondarySave"))
    (27 (d "GetDataInfo"))))
