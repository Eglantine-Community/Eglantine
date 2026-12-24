;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project

(defconstructor "ISystemLocalCommunicationService"
  :namespace "Service::LDN"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ISystemLocalCommunicationService\"}")
  (register "nn::ldn::detail::ISystemLocalCommunicationService"
    (403 (c "InitializeSystem2"))))
