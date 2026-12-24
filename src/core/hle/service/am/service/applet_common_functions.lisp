;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IAppletCommonFunctions"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "std::shared_ptr<Applet> applet_")
  :initializers ("ServiceFramework{system_, \"IAppletCommonFunctions\"}" "applet{std::move(applet_)}")
  (register "nn::am::service::IAppletCommonFunctions"
    (42 (d "SetDisplayMagnification"))
    (50 (d "SetHomeButtonDoubleClickEnabled"))
    (51 (d "GetHomeButtonDoubleClickEnabled"))
    (70 (d "SetCpuBoostRequestPriority"))
    (300 (d "GetCurrentApplicationId"))
    (320 (d "SetGpuTimeSliceBoost"))
    (350 (d "Unknown350"))))
