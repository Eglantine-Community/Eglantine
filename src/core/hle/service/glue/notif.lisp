;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2021 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "INotificationServicesForApplication"
  :namespace "Service::Glue"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"notif:a\"}")
  (register "nn::notification::server::INotificationServicesForApplication"
    (500 (d "RegisterAlarmSetting"))
    (510 (d "UpdateAlarmSetting"))
    (520 (d "ListAlarmSettings"))
    (530 (d "LoadApplicationParameter"))
    (540 (d "DeleteAlarmSetting"))
    (1000 (d "Initialize"))))

(defconstructor "INotificationServices"
  :namespace "Service::Glue"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"notif:s\"}")
  (register "nn::notification::server::INotificationServices"
    (500 (d "RegisterAlarmSetting"))
    (510 (d "UpdateAlarmSetting"))
    (520 (d "ListAlarmSettings"))
    (530 (d "LoadApplicationParameter"))
    (540 (d "DeleteAlarmSetting"))
    (1000 (d "Initialize"))
    (1040 (d "OpenNotificationSystemEventAccessor"))
    (1510 (d "GetNotificationPresentationSetting"))))
