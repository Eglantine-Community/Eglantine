;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IDynamicRightsInterface"
  :namespace "Service::NS"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"DynamicRightsInterface\"}")
  (register "nn::ns::detail::IDynamicRightsInterface"
    (5 (d "VerifyActivatedRightsOwners"))
    (13 (d "GetRunningApplicationStatus"))
    (18 (d "NotifyApplicationRightsCheckStart"))
    (26 (d "HasAccountRestrictedRightsInRunningApplications"))))
