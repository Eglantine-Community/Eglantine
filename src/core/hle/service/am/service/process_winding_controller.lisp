;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IProcessWindingController"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "std::shared_ptr<Applet> applet")
  :initializers ("ServiceFramework{system_, \"IProcessWindingController\"}" "m_applet{std::move(applet)}")
  (register "nn::am::service::IProcessWindingController"
    (0 (d "GetLaunchReason"))
    (11 (d "OpenCallingLibraryApplet"))
    (21 (d "PushContext"))
    (22 (d "PopContext"))
    (23 (d "CancelWindingReservation"))
    (30 (d "WindAndDoReserved"))
    (40 (d "ReserveToStartAndWaitAndUnwindThis"))
    (41 (d "ReserveToStartAndWait"))))
