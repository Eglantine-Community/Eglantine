;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IBcatService"
  :namespace "Service::BCAT"
  :parameters ("Core::System& system_" "BcatBackend& backend_" "u64 program_id_")
  :initializers ("ServiceFramework{system_, \"IBcatService\"}" "backend{backend_}" "program_id{program_id_}" "progress{{ ProgressServiceBackend{system_, \"Normal\"}, ProgressServiceBackend{system_, \"Directory\"}, }}")
  (register "nn::bcat::ipc::IBcatService"
    (10100 (d "RequestSyncDeliveryCache"))
    (10101 (d "RequestSyncDeliveryCacheWithDirectoryName"))
    (30100 (d "SetPassphrase"))
    (30300 (d "RegisterSystemApplicationDeliveryTasks"))
    (90201 (d "ClearDeliveryCacheStorage"))))
