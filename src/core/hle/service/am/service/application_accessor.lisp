;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IApplicationAccessor"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "std::shared_ptr<Applet> applet" "WindowSystem& window_system")
  :initializers ("ServiceFramework{system_, \"IApplicationAccessor\"}" "m_window_system(window_system)" "m_applet(std::move(applet))")
  (register "nn::am::service::IApplicationAccessor"
    (0 (d "GetAppletStateChangedEvent"))
    (10 (d "Start"))
    (20 (d "RequestExit"))
    (25 (d "Terminate"))
    (30 (d "GetResult"))
    (101 (d "RequestForApplicationToGetForeground"))
    (112 (d "GetCurrentLibraryApplet"))
    (121 (d "PushLaunchParameter"))
    (122 (d "GetApplicationControlProperty"))
    (130 (d "SetUsers"))
    (131 (d "CheckRightsEnvironmentAvailable"))
    (132 (d "GetNsRightsEnvironmentHandle"))
    (150 (d "ReportApplicationExitTimeout"))))
