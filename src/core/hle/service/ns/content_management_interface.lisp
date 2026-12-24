;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IContentManagementInterface"
  :namespace "Service::NS"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"IContentManagementInterface\"}")
  (register "nn::ns::detail::IContentManagementInterface"
    (11 (d "CalculateApplicationOccupiedSize"))
    (43 (d "CheckSdCardMountStatus"))
    (47 (d "GetTotalSpaceSize"))
    (48 (d "GetFreeSpaceSize"))
    (71 (d "GetUnknown71"))))
