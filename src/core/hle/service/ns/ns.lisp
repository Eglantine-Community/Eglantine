;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "INotifyService"
  :namespace "Service::NS"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"pdm:ntfy\"}")
  (register "nn::pdm::detail::INotifyService"))

(defconstructor "IVulnerabilityManagerInterface"
  :namespace "Service::NS"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ns:vm\"}")
  (register "nn::ns::detail::IVulnerabilityManagerInterface"
    (1200 (d "NeedsUpdateVulnerability"))
    (3100 (d "GetSafeSystemVersionCheckInfo"))
    (3102 (d "ResetSafeSystemVersionCheckInfo"))))
