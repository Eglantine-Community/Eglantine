;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "ISystemUpdateInterface"
  :namespace "Service::NS"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ns:su\"}" "service_context{system_, \"ns:su\"}" "update_notification_event{service_context}")
  (register "nn::ns::detail::ISystemUpdateInterface"
    (0 (d "GetBackgroundNetworkUpdateState"))
    (1 (d "OpenSystemUpdateControl"))
    (9 (d "GetSystemUpdateNotificationEventForContentDelivery"))))
