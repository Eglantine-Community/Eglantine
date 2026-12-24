;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "ISystemAppletProxy"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "std::shared_ptr<Applet> applet" "Kernel::KProcess* process" "WindowSystem& window_system")
  :initializers ("ServiceFramework{system_, \"ISystemAppletProxy\"}" "m_window_system{window_system}" "m_process{process}" "m_applet{std::move(applet)}")
  (register "nn::am::service::ISystemAppletProxy"
    (0 (d "GetCommonStateGetter"))
    (1 (d "GetSelfController"))
    (2 (d "GetWindowController"))
    (3 (d "GetAudioController"))
    (4 (d "GetDisplayController"))
    (10 (d "GetProcessWindingController"))
    (11 (d "GetLibraryAppletCreator"))
    (20 (d "GetHomeMenuFunctions"))
    (21 (d "GetGlobalStateController"))
    (22 (d "GetApplicationCreator"))
    (23 (d "GetAppletCommonFunctions"))
    (1000 (d "GetDebugFunctions"))))
