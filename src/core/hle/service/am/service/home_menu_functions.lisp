;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IHomeMenuFunctions"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "std::shared_ptr<Applet> applet" "WindowSystem& window_system")
  :initializers ("ServiceFramework{system_, \"IHomeMenuFunctions\"}" "m_window_system{window_system}" "m_applet{std::move(applet)}" "m_context{system, \"IHomeMenuFunctions\"}")
  (register "nn::am::service::IHomeMenuFunctions"
    (10 (d "RequestToGetForeground"))
    (11 (d "LockForeground"))
    (12 (d "UnlockForeground"))
    (20 (d "PopFromGeneralChannel"))
    (21 (d "GetPopFromGeneralChannelEvent"))
    (40 (d "IsSleepEnabled"))
    (41 (d "IsRebootEnabled"))
    (110 (d "IsForceTerminateApplicationDisabledForDebug"))))
