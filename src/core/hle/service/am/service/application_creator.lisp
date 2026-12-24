;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IApplicationCreator"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "WindowSystem& window_system")
  :initializers ("ServiceFramework{system_, \"IApplicationCreator\"}" "m_window_system{window_system}")
  (register "nn::am::service::IApplicationCreator"
    (0 (d "CreateApplication"))
    (10 (d "CreateSystemApplication"))))
