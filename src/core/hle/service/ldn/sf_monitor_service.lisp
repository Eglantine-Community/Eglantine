;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project

(defconstructor "ISfMonitorService"
  :namespace "Service::LDN"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ISfMonitorService\"}")
  (register "nn::lp2p::monitor::detail::ISfMonitorService"
    (0 (c "Initialize"))
    (288 (c "GetGroupInfo"))))
