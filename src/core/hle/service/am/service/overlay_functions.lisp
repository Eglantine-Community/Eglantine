;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project

(defconstructor "IOverlayFunctions"
  :namespace "Service::AM"
  :parameters ("Core::System &system_" "std::shared_ptr<Applet> applet")
  :initializers ("ServiceFramework{system_, \"IOverlayFunctions\"}" "m_applet{std::move(applet)}")
  (register "nn::am::service::IOverlayFunctions"
    (0 (d "BeginToWatchShortHomeButtonMessage"))
    (1 (d "EndToWatchShortHomeButtonMessage"))
    (2 (d "GetApplicationIdForLogo"))
    (4 (d "SetAutoSleepTimeAndDimmingTimeEnabled"))
    (20 (d "SetHandlingHomeButtonShortPressedEnabled"))
    (21 (d "SetHandlingTouchScreenInputEnabled"))
    (31 (d "IsHealthWarningRequired"))
    (70 (d "Unknown70"))))
