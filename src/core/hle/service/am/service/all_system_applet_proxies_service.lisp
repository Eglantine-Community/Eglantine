;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IAllSystemAppletProxiesService"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "WindowSystem& window_system")
  :initializers ("ServiceFramework{system_, \"appletAE\"}" "m_window_system{window_system}")
  (register "nn::am::service::IAllSystemAppletProxiesService"
    (100 (d "OpenSystemAppletProxy"))
    (110 (d "OpenSystemAppletProxy"))
    (200 (d "OpenLibraryAppletProxyOld"))
    (201 (d "OpenLibraryAppletProxy"))
    (300 (d "OpenOverlayAppletProxy"))
    (350 (d "OpenSystemApplicationProxy"))
    (450 (d "GetSystemProcessCommonFunctions"))
    (460 (d "GetAppletAlternativeFunctions"))))
