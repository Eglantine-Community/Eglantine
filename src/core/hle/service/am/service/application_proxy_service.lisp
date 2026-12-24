;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IApplicationProxyService"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "WindowSystem& window_system")
  :initializers ("ServiceFramework{system_, \"appletOE\"}" "m_window_system{window_system}")
  (register "nn::am::service::IApplicationProxyService"
    (0 (d "OpenApplicationProxy"))
    (10 (d "OpenApplicationProxy"))
    (2000 "StubReplyInterface")))
