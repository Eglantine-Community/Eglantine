;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IWindowController"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "std::shared_ptr<Applet> applet" "WindowSystem& window_system")
  :initializers ("ServiceFramework{system_, \"IWindowController\"}" "m_window_system{window_system}" "m_applet{std::move(applet)}")
  (register "nn::am::service::IWindowController"
    (0 "StubReplyInterface")
    (1 (d "GetAppletResourceUserId"))
    (2 (d "GetAppletResourceUserIdOfCallerApplet"))
    (10 (d "AcquireForegroundRights"))
    (11 (d "ReleaseForegroundRights"))
    (12 (d "RejectToChangeIntoBackground"))
    (20 (d "SetAppletWindowVisibility"))
    (21 (d "SetAppletGpuTimeSlice"))))
