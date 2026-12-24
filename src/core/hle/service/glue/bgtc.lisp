;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2019 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "BGTC_T"
  :namespace "Service::Glue"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"bgtc:t\"}")
  (register "nn::bgtc::ITaskService"
    (100 "OpenTaskService")))

(defconstructor "ITaskService"
  :namespace "Service::Glue"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ITaskService\"}")
  (register "nn::bgtc::ITaskService"))

(defconstructor "BGTC_SC"
  :namespace "Service::Glue"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"bgtc:sc\"}")
  (register "nn::bgtc::IStateControlService"))
